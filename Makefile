DERIVED_DATA := build/DerivedData
# ビルドしたアプリ（ビルドのフォルダの中。開発のビルドとして起動・登録するのは、下の DEV_APP に写したもの）
APP := $(DERIVED_DATA)/Build/Products/Debug/Pinshelf.app
RELEASE_APP := $(DERIVED_DATA)/Build/Products/Release/Pinshelf.app
INSTALL_BUILT_APP := $(DERIVED_DATA)/Build/Products/Install/Pinshelf.app
# 開発のビルド（make build・run・install）の ID。make stop が、配る版を止めないよう、この ID のアプリだけを終了する。
# ID と画面の名前は project.yml の Debug・Install で決めている（変えるときは、ここも合わせる。決まりは共通のノート「Pinシリーズの決まり」の 3 の節）
DEV_BUNDLE_ID := app.nexy.Pinshelf.dev
# Pinshelf Dev が動いているか（シェルの条件に使う。動いていれば成功）
DEV_RUNNING = lsappinfo find bundleid=$(DEV_BUNDLE_ID) 2>/dev/null | grep -q .
# 開発のビルドを置く場所（make run・make install のどちらも、ビルドしたものをここの「Pinshelf Dev.app」に写して置き換える）。
# 開発版のアプリをいつも 1 つにし、許可の一覧（ファイルの名前が出る）や Spotlight で、配る版の Pinshelf.app と見分けられるようにする。
# 同じ ID のアプリが 2 か所にあると、どちらが開くか・どちらに許可を与えたかが分かりにくいので、Launch Services にはここだけを登録する。
# ファイルの名前を決める PRODUCT_NAME は変えない（Pinshelf.app を前提にした手順が動かなくなるため。決まりは共通のノート「Pinシリーズの決まり」の 3 の節）
INSTALL_DIR ?= /Applications
DEV_APP := $(INSTALL_DIR)/Pinshelf Dev.app
# アプリの版（project.yml の CFBundleShortVersionString）。1.0.0 より前は β 版
VERSION := $(shell sed -n 's/.*CFBundleShortVersionString: *"\(.*\)"/\1/p' project.yml)
# β 版として出すときは BETA=1 のように番号を渡す（タグは v0.1.0-beta.1、GitHub ではプレリリースにする）
BETA ?=
RELEASE_NAME := $(VERSION)$(if $(BETA),-beta.$(BETA))
DIST_BASE := dist/Pinshelf-$(RELEASE_NAME)
DIST_ZIP := $(DIST_BASE).zip
DIST_DMG := $(DIST_BASE).dmg

# 署名（決まりは、共通のノート「Pinシリーズの決まり」の 4・5 の節と docs/ARCHITECTURE.md の「署名」）。
# 開発のビルド・更新の試験・補助の道具は、開発用の証明書で署名する（make cert で一度だけ作る）。
# 証明書がなければ止めて案内を出す（黙ってアドホック署名にしない）。ADHOC=1 を付けたときだけ、注意を出してアドホック署名にする。
# 作者以外がソースからビルドするときは、DEV_CERT="〇〇 Dev Signing" のように自分の証明書の名前を渡せる
DEV_CERT ?= nexy Dev Signing
ADHOC ?=
# BETA=1 とそろえて、1 だけを受け付ける（true・yes などは、気づかずに証明書のビルドになるので止める）
ifneq ($(filter-out 1,$(ADHOC)),)
$(error ADHOC には 1 だけを渡せます（いまの値: $(ADHOC)）。アドホック署名にするときは ADHOC=1、しないときは付けない)
endif
DEV_SIGN := $(if $(filter 1,$(ADHOC)),-,$(DEV_CERT))
# ビルドしたアプリが、想定の署名（開発用の証明書。ADHOC=1 のときはアドホック署名）になったかを確かめる。
# 開発用の証明書は人ごとに違い、指紋を決めておけないので、名前で見る（配る版は signing-check.sh で指紋を見る）
DEV_SIGN_WANT := $(if $(filter 1,$(ADHOC)),Signature=adhoc,Authority=$(DEV_CERT))
check_dev_signed = codesign -dvv "$(1)" 2>&1 | grep -qxF "$(DEV_SIGN_WANT)" || { \
	echo "$(1) が、想定の署名（$(DEV_SIGN_WANT)）になっていません。いまの署名:" >&2; \
	codesign -dvv "$(1)" 2>&1 | grep -E '^(Authority|Signature)=' >&2; exit 1; }
# 配る版（make dist・make publish）は、作者の金庫の中の「nexy Release Signing」で署名する。証明書は project.yml の
# Release の CODE_SIGN_IDENTITY（SHA-1）で決めていて、ここではビルドの前後の確かめのために読む。ADHOC=1 は効かない。
# 金庫は scripts/vault.sh が開けて、必ず閉める
RELEASE_SIGN_IDENTITY = $(or $(shell sed -n 's/^ *CODE_SIGN_IDENTITY: *\([0-9A-F]\{40\}\) *$$/\1/p' project.yml),\
	$(error project.yml の Release に、CODE_SIGN_IDENTITY（証明書の SHA-1）がありません))
# 金庫の中の、更新ファイルに署名する鍵のアカウント名（Sparkle の道具に渡す）
SPARKLE_ACCOUNT := nexy-release
# Launch Services（アプリの場所とアイコンを覚えている macOS の仕組み）に、アプリを登録し直す道具。
# make run・make install はアプリを DEV_APP にファイルごとに写すので、写している途中（署名のファイルがまだない）のアプリを macOS が先に見つけて、
# 「開けないアプリ」（アイコンに 🚫 の印）と覚えることがある。写し終えてから登録し直して、正しい状態に替える。
# アイコンを変えたあとも、Finder・Dock が前のアイコン（アイコンを入れる前の仮のもの）を出し続けないようにする役目もある
LSREGISTER := /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
# $(call register_app,アプリの場所): アプリを Launch Services に登録し直す（失敗しても止めない）
register_app = touch "$(1)"; $(LSREGISTER) -f "$(1)" >/dev/null 2>&1 || true
# $(call unregister_app,アプリの場所): アプリの Launch Services の登録を外す（登録されていなくても止めない）
unregister_app = $(LSREGISTER) -u "$(1)" >/dev/null 2>&1 || true
# $(call place_dev_app,ビルドしたアプリ): DEV_APP に写して置き換え、Launch Services には DEV_APP だけを登録する（ビルドのフォルダのものは外す）
place_dev_app = mkdir -p "$(DEV_APP)" && rsync -a --delete "$(1)/" "$(DEV_APP)/" && \
	{ $(call unregister_app,$(APP)); $(call unregister_app,$(INSTALL_BUILT_APP)); $(call register_app,$(DEV_APP)); }
# xcodebuild に足す引数（ふだんは空）
XCODEBUILD_FLAGS ?=

XCODEBUILD := xcodebuild -project Pinshelf.xcodeproj -scheme Pinshelf -sdk macosx \
	-derivedDataPath $(DERIVED_DATA) $(XCODEBUILD_FLAGS)
# 開発用の証明書で署名するときに、xcodebuild に渡す引数。
# 外の部品の中にも署名するもの（FeedbackKit の翻訳表の入れ物 FeedbackKit_FeedbackKit.bundle）があり、部品の設定は「自動で署名」のため、
# 証明書だけを渡すと開発チームを求めて止まる。手動の署名も一緒に渡し、アプリと同じ証明書で署名させる（Pinshelf のターゲットはもともと手動）。
# 更新の試験（update-test.sh）にも、引数で CODE_SIGN_STYLE=Manual を渡す
DEV_SIGN_FLAGS = CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$(DEV_SIGN)"

# 更新の仕組み（Sparkle）。公式の配布物を取り寄せて Vendor/Sparkle に置く（リポジトリには入れない）。
# 版を上げるときは、SPARKLE_VERSION と SPARKLE_SHA256（配布物 Sparkle-版.tar.xz の SHA-256）を一緒に変える
SPARKLE_VERSION := 2.10.1
SPARKLE_SHA256 := 1a856d2a9edb8e628de88121d7be04cf0e2167f8641650b78fca00b14244cf27
SPARKLE_DIR := Vendor/Sparkle
SPARKLE_BIN := $(SPARKLE_DIR)/bin
# 取り寄せた版の印（版を上げると名前が変わり、取り寄せ直す）
SPARKLE_STAMP := $(SPARKLE_DIR)/.version-$(SPARKLE_VERSION)
# 更新ファイルの署名を確かめる公開鍵（project.yml の PINSHELF_UPDATE_PUBLIC_KEY）
# （最初の 1 行だけ読む。Debug・Install の空の値は読まない。make publish でだけ使うので、使うときに読む）
UPDATE_PUBLIC_KEY = $(shell sed -n '/^ *PINSHELF_UPDATE_PUBLIC_KEY: *"\(.*\)"/{s//\1/p;q;}' project.yml)
# 配る更新ファイル（zip）を置く場所。版の一覧（appcast.xml）の中のダウンロード元になる
# Release を作るリポジトリ（手元には写しの yzanbo などほかの送り先もあるので、gh にはいつもこれを渡す）
GITHUB_REPO := nexy-apps/pinshelf
RELEASE_DOWNLOAD_URL := https://github.com/$(GITHUB_REPO)/releases/download/v$(RELEASE_NAME)/
# 版の一覧（appcast.xml）を置く場所。組織 nexy-apps の GitHub Pages（https://nexy-apps.github.io/pinshelf/appcast.xml）。
# アプリのリポジトリには置かない（make publish が、置き場所のリポジトリに書き込んで送る）
APPCAST_REPO := https://github.com/nexy-apps/nexy-apps.github.io.git
APPCAST_SITE := build/appcast-site
APPCAST_FILE := pinshelf/appcast.xml
# 更新の試験で、新しい版を配る手元のサーバーのポート（Pin シリーズの試験どうしでぶつからないよう、Pinshot は 8766、Pinstage は 8767）。
# ほかで使っているときは make update-test UPDATE_TEST_PORT=8800 のように替える
UPDATE_TEST_PORT ?= 8765

.PHONY: generate build release dist dist-in-vault publish publish-in-vault appcast-site run stop install install-build uninstall \
	test l10n-check clean cert setup icon readme-images sparkle update-test update-test-log dev-signing

# アイコンを描くスクリプトをビルドする場所
ICON_TOOL_DIR := $(DERIVED_DATA)/icon-tool

# project.yml から Pinshelf.xcodeproj を作る（ファイルを足したときも、これで入る）
generate: $(SPARKLE_STAMP)
	xcodegen generate

# Sparkle（更新の仕組み）を取り寄せる。ビルドの前に自動で行うので、ふだんは自分で呼ばなくてよい。
# 取り寄せたファイルは、決めてある SHA-256 と合うことを確かめてから使う（合わなければ止まる）
sparkle: $(SPARKLE_STAMP)

$(SPARKLE_STAMP):
	rm -rf "$(SPARKLE_DIR)"
	mkdir -p "$(SPARKLE_DIR)"
	curl -fsSL -o "$(SPARKLE_DIR)/Sparkle.tar.xz" \
		"https://github.com/sparkle-project/Sparkle/releases/download/$(SPARKLE_VERSION)/Sparkle-$(SPARKLE_VERSION).tar.xz"
	echo "$(SPARKLE_SHA256)  $(SPARKLE_DIR)/Sparkle.tar.xz" | shasum -a 256 -c -
	@# 使うものだけ取り出す: アプリに入れるフレームワーク・署名と版の一覧の道具・ライセンス
	tar -xJf "$(SPARKLE_DIR)/Sparkle.tar.xz" -C "$(SPARKLE_DIR)" ./Sparkle.framework ./bin ./LICENSE
	rm "$(SPARKLE_DIR)/Sparkle.tar.xz"
	@# Sparkle のライセンスは、配るものに全文を含める決まりなので、アプリに同梱するファイルへ写す（リポジトリに入れる）
	mkdir -p Pinshelf/Licenses
	cp "$(SPARKLE_DIR)/LICENSE" Pinshelf/Licenses/Sparkle.txt
	touch "$@"

# 開発用の証明書があるかを確かめる（なければ止めて案内を出す）。ADHOC=1 のときは、注意を出してアドホック署名にする
dev-signing:
ifeq ($(ADHOC),1)
	@echo "注意: 証明書なし（アドホック署名）でビルドします。ビルドのたびに、許可を取り直すことになります。"
else
	@security find-identity -v -p codesigning 2>/dev/null | grep -qF '"$(DEV_CERT)"' || { \
		echo "開発用の証明書「$(DEV_CERT)」が、この Mac にありません。" >&2; \
		echo "最初に 1 回だけ make cert を流してください（証明書なしでビルドするときは ADHOC=1 を付ける）。" >&2; \
		exit 1; }
	@echo "署名: $(DEV_SIGN)"
endif

# 開発用（Debug）にビルドする（ID は app.nexy.Pinshelf.dev・画面の名前は Pinshelf Dev・開発用の証明書）
build: generate dev-signing
	$(XCODEBUILD) -configuration Debug $(DEV_SIGN_FLAGS) build
	@$(call check_dev_signed,$(APP))

# 配る版の設定（Release）でビルドする。Intel と Apple Silicon の両方で動く形にする。
# 配る版用の証明書で署名するので、金庫が開いている必要がある（make dist から使う。ひとりで流すと、署名で止まる）
release: generate
	$(XCODEBUILD) -configuration Release ONLY_ACTIVE_ARCH=NO build

# GitHub の Releases に置く DMG と zip を作る（dist/Pinshelf-版.dmg・.zip・.sha256）。
# DMG は、開くと Pinshelf.app とアプリケーションフォルダが並び、ドラッグで入れられる形にする。
# 配る版は、作者の金庫の中の「nexy Release Signing」で署名する。金庫は scripts/vault.sh が開け（パスワードをその場で聞く）、
# 終わったら（失敗しても）必ず閉める。ビルドの前に証明書があるかを、ビルドのあとに正しい証明書で署名されたかを確かめる
dist:
	./scripts/vault.sh $(MAKE) dist-in-vault

# 金庫を開けたあとの、make dist の中身（make dist と make publish から使う。ひとりでは流さない）
dist-in-vault:
	./scripts/signing-check.sh keychain "$(RELEASE_SIGN_IDENTITY)"
	$(MAKE) release
	./scripts/signing-check.sh app "$(RELEASE_APP)" "$(RELEASE_SIGN_IDENTITY)"
	mkdir -p dist
	ditto -c -k --sequesterRsrc --keepParent "$(RELEASE_APP)" "$(DIST_ZIP)"
	rm -rf dist/dmg-root
	mkdir -p dist/dmg-root
	ditto "$(RELEASE_APP)" dist/dmg-root/Pinshelf.app
	ln -s /Applications dist/dmg-root/Applications
	@# macOS 26 以降は diskutil image で作る（hdiutil create は「使わなくなる」と警告が出るため）。ない版では hdiutil で作る
	rm -f "$(DIST_DMG)"
	if diskutil image create from -h >/dev/null 2>&1; then \
		diskutil image create from --format UDZO --volumeName "Pinshelf" dist/dmg-root "$(DIST_DMG)"; \
	else \
		hdiutil create -volname "Pinshelf" -srcfolder dist/dmg-root -ov -format UDZO "$(DIST_DMG)"; \
	fi
	rm -rf dist/dmg-root
	cd dist && shasum -a 256 "Pinshelf-$(RELEASE_NAME).dmg" "Pinshelf-$(RELEASE_NAME).zip" > "Pinshelf-$(RELEASE_NAME).sha256"
	@echo ""
	@echo "$(DIST_DMG) と $(DIST_ZIP) を作りました（版: $(RELEASE_NAME)）"

# DMG と zip を作り、GitHub に Release（タグ v版）を作ってアップロードする（GitHub CLI を使う）。
# 説明は「この版の変更」（scripts/release-changes.md。出すたびに書き直す）と「ダウンロードと開き方」をつなげる。
# β 版のときは、説明の先頭に β 版の注意を付け、プレリリースにする。
#
# 入れてもらったアプリに更新を届けるため、zip に金庫の中の鍵で署名して、版の一覧（appcast.xml）を作り、
# 置き場所のリポジトリ（nexy-apps/nexy-apps.github.io）の pinshelf/appcast.xml に書き込んで送る（アプリの main には何も送らない）。
# 金庫は最初に 1 回だけ開ける（パスワードを聞く）。先に、main が GitHub と同じか・この版をまだ出していないか・この版の変更に日本語と英語がそろっているかを確かめ、
# 版の一覧の置き場所を取ってくる（通信で失敗したときに、金庫を開けてビルドしたあとで止まらないように）
publish: $(SPARKLE_STAMP)
	./scripts/publish-check.sh git "$(RELEASE_NAME)"
	./scripts/publish-check.sh notes scripts/release-changes.md "$(VERSION)"
	$(MAKE) appcast-site
	./scripts/vault.sh $(MAKE) publish-in-vault

# 版の一覧の置き場所のリポジトリを、手元に取ってくる（前に取ってあれば、GitHub の最新に合わせる。歴史は要らないので最新だけ）。
# main のブランチごと合わせる（ブランチから外れた状態のままだと、あとで main を送っても版の一覧が入らないため）
appcast-site:
	if [ -d "$(APPCAST_SITE)/.git" ]; then git -C "$(APPCAST_SITE)" fetch -q --depth 1 origin main && git -C "$(APPCAST_SITE)" checkout -q -f --no-track -B main origin/main; \
	else rm -rf "$(APPCAST_SITE)" && git clone -q --depth 1 "$(APPCAST_REPO)" "$(APPCAST_SITE)"; fi

# 金庫を開けたあとの、make publish の中身（make publish から使う。ひとりでは流さない）
publish-in-vault:
	./scripts/publish-check.sh key "$(UPDATE_PUBLIC_KEY)" "$(SPARKLE_ACCOUNT)"
	$(MAKE) dist-in-vault
	( $(if $(BETA),cat scripts/release-notes-beta.md; echo;) cat scripts/release-changes.md; echo; cat scripts/release-notes.md ) > dist/release-notes.md
	mkdir -p "$(dir $(APPCAST_SITE)/$(APPCAST_FILE))"
	SPARKLE_ACCOUNT="$(SPARKLE_ACCOUNT)" ./scripts/make-appcast.sh "$(DIST_ZIP)" scripts/release-changes.md "$(RELEASE_DOWNLOAD_URL)" "$(APPCAST_SITE)/$(APPCAST_FILE)"
	gh release create "v$(RELEASE_NAME)" "$(DIST_DMG)" "$(DIST_ZIP)" "$(DIST_BASE).sha256" --repo "$(GITHUB_REPO)" \
		--target main --title "Pinshelf $(RELEASE_NAME)$(if $(BETA), (β 版))" $(if $(BETA),--prerelease) \
		--notes-file dist/release-notes.md
	@# 置き場所は Pin シリーズで共有するので、送る直前に最新を取り直して置き直す（ほかのアプリと同時に出してもぶつからない）
	./scripts/push-appcast.sh "$(APPCAST_SITE)" "$(APPCAST_FILE)" "chore: Pinshelf の版の一覧を $(RELEASE_NAME) にする"
	@echo ""
	@echo "$(RELEASE_NAME) を公開しました。版の一覧は数分で https://nexy-apps.github.io/$(APPCAST_FILE) に出て、入れてもらったアプリに新しい版が届きます。"

# 更新を、手元で通しで試す（docs/TESTING.md の「更新を通しで試す」）。
# ふだんの Pinshelf とは別の ID の試験用アプリを 2 つの版で作り、新しい版を手元のサーバーから配る（止めるときは control + C）
update-test: generate dev-signing
	SIGN_IDENTITY="$(DEV_SIGN)" UPDATE_TEST_PORT="$(UPDATE_TEST_PORT)" ./scripts/update-test.sh CODE_SIGN_STYLE=Manual $(XCODEBUILD_FLAGS)

# 更新の試験のあいだの macOS の記録を、build/update-test/system.log に書き出す
# （確認の画面が出たかの裏取りと、うまくいかないときの手がかりに使う）。
# いつからの記録かは SINCE="2026-11-26 19:50:00" のように渡す（なければ、直近 30 分）
update-test-log:
	./scripts/update-test-log.sh

# 開発用（Debug。速くビルドできる）にビルドし、動いている Pinshelf Dev を終了してから、DEV_APP に置き換えて起動する
# （make install と同じ場所なので、中身は最後に流した make run か make install のもの）。
# 終了した直後は、Launch Services がまだ「動いている」と思っていて、open が
# 「_LSOpenURLsWithCompletionHandler() failed with error -600」で失敗することがあるので、少し待ってやり直す
# （何度やっても起動できないときだけ、最後の open のエラーをそのまま出す）
run: build stop
	@$(call place_dev_app,$(APP))
	@opened=""; for i in 1 2 3 4 5; do open "$(DEV_APP)" 2>/dev/null && { opened=1; break; }; sleep 0.5; done; \
	[ -n "$$opened" ] || open "$(DEV_APP)"
	@echo "$(DEV_APP) を起動しました（版 $(VERSION)）"

# 動いている開発のビルド（Pinshelf Dev）を終了する（配る版の Pinshelf は止めない）。
# 棚を保存してから終わるので、終わり切るまで待つ。何を止めたかを出し、8 秒たっても終わらなければ強制終了する
# （終わらないまま make run の open に進むと、古い Pinshelf Dev が前に出るだけで、新しいビルドに入れ替わらないため）。
# pid は、lsappinfo の「"pid"=123」（前の macOS）と「pid = 123 …」（いまの macOS。同じ行に Arch=… などが続く）の
# どちらの形からも、数字だけを取る（前は「最後の = のあと」を取っていて、いまの macOS では pid が読めず、止まっていなかった）。
# 日本語のすぐ前の変数は $${pids} のように波かっこで囲む（macOS の /bin/sh の bash 3.2 は、UTF-8 では後ろの「。」の頭のバイトまで
# 変数の名前として読み、pid が消えて文字化けする）
stop:
	-@pids=""; \
	for asn in $$(lsappinfo find bundleid=$(DEV_BUNDLE_ID) 2>/dev/null); do \
		pid=$$(lsappinfo info -only pid "$$asn" 2>/dev/null | sed -n 's/.*pid"* *= *\([0-9][0-9]*\).*/\1/p' | head -1); \
		[ -n "$$pid" ] && pids="$$pids $$pid"; \
	done; \
	if [ -z "$$pids" ]; then echo "動いている Pinshelf Dev はありません（配る版の Pinshelf は止めません）"; exit 0; fi; \
	echo "Pinshelf Dev を終了します（pid$${pids}。配る版の Pinshelf は止めません）"; \
	kill $$pids 2>/dev/null; \
	for i in $$(seq 1 80); do $(DEV_RUNNING) || exit 0; sleep 0.1; done; \
	echo "8 秒たっても終了しないので、強制終了します（pid$${pids}）"; \
	kill -9 $$pids 2>/dev/null; \
	for i in $$(seq 1 30); do $(DEV_RUNNING) || exit 0; sleep 0.1; done; \
	echo "Pinshelf Dev を終了できませんでした。アクティビティモニタで終了してから、もう一度流してください" >&2

# 配る版と同じ作り（project.yml の Install）でビルドし、make run と同じ DEV_APP に置き換える（起動はしない）。
# ID は app.nexy.Pinshelf.dev・開発用の証明書なので、配る版の Pinshelf とは別のアプリとして並ぶ。
# make run で入れたものと ID・証明書が同じなので、どちらで入れ直しても許可は引き継がれる。
# 動いている Pinshelf Dev は、ビルドが終わってから止める
install: install-build stop
	@$(call place_dev_app,$(INSTALL_BUILT_APP))
	@echo ""
	@echo "$(DEV_APP) に入れました。アプリケーションフォルダから Pinshelf Dev を開いてください。"

install-build: generate dev-signing
	$(XCODEBUILD) -configuration Install ONLY_ACTIVE_ARCH=NO $(DEV_SIGN_FLAGS) build
	@$(call check_dev_signed,$(INSTALL_BUILT_APP))

# アプリケーションフォルダから Pinshelf Dev を消す（make run・make install のどちらで入れたものも。設定と棚の中身は残る）
uninstall: stop
	@$(call unregister_app,$(DEV_APP))
	rm -rf "$(DEV_APP)"

# テストを動かす（アプリは起動しない。PinshelfCore の swift test で流すので、署名は要らない）。
# AI の作業環境（砂場）では swift test がそのままでは動かないので、どこで流すときも、砂場の中で動く形
# （--disable-sandbox・モジュールのキャッシュの場所）で流す（git hooks から流れるときも同じ）。
# PinshelfCore はほかのパッケージに頼らないので、ふだんのターミナルで付けても結果は変わらない
SWIFT_TEST_FLAGS ?= --disable-sandbox
export CLANG_MODULE_CACHE_PATH ?= $(or $(TMPDIR),/tmp)/clang-module-cache
test:
	cd PinshelfCore && swift test $(SWIFT_TEST_FLAGS)

# 画面の言葉の訳の抜けを確かめる（開発用にビルドしてから、翻訳表 Pinshelf/Localizable.xcstrings と比べる）。
# 言葉を足したり変えたりしたら流す。make build（xcodebuild）では翻訳表に言葉が自動で足されないので、出てきた言葉を英語の訳と一緒に書き足す
L10N_TOOL := $(DERIVED_DATA)/l10n-tool/check-localizations
l10n-check: build $(L10N_TOOL)
	$(L10N_TOOL) $(DERIVED_DATA)/Build/Intermediates.noindex/Pinshelf.build/Debug/Pinshelf.build/Objects-normal/* Pinshelf/Localizable.xcstrings

# 訳の抜けを確かめる道具（スクリプトが変わったときだけ、ビルドし直す）
$(L10N_TOOL): scripts/check-localizations.swift
	mkdir -p $(@D)
	swiftc -module-cache-path $(@D)/cache $< -o $@

# 最初に 1 回だけ流す: GitHub に送る前（push の前）に自動テストを流す git hooks（.githooks/pre-push）を有効にする
setup:
	git config core.hooksPath .githooks
	@echo "git hooks を有効にしました。git push の前に make test が流れます。"

clean:
	rm -rf $(DERIVED_DATA) PinshelfCore/.build build/update-test $(APPCAST_SITE)

# アプリのアイコンを描き直す（scripts/make-app-icon.swift を変えたとき。Pinshelf/Assets.xcassets に書き出す）
icon: dev-signing
	mkdir -p $(ICON_TOOL_DIR)
	swiftc -O -module-cache-path $(ICON_TOOL_DIR)/cache scripts/make-app-icon.swift -o $(ICON_TOOL_DIR)/make-app-icon
	codesign -f -s "$(DEV_SIGN)" $(ICON_TOOL_DIR)/make-app-icon
	$(ICON_TOOL_DIR)/make-app-icon

# README の見本の画像を作り直す（棚の見た目を変えたとき。docs/images に書き出す。Pinshot と同じ考え方）。
# 棚・帯・お気に入り一覧はアプリと同じ部品で実際に出して写すので、作っている間、画面に棚やウィンドウが少しのあいだ出る
README_TOOL_DIR := $(DERIVED_DATA)/readme-images
README_TOOL_APP := $(README_TOOL_DIR)/ReadmeImages.app
SWIFT_TARGET := $(shell uname -m)-apple-macos26.0
SWIFT_PLUGINS := $(shell xcode-select -p)/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins
# swiftc に足す引数（ふだんは空）
SWIFTC_FLAGS ?=
readme-images: dev-signing
	mkdir -p "$(README_TOOL_APP)/Contents/MacOS" "$(README_TOOL_APP)/Contents/Resources"
	cp scripts/readme-images/Info.plist "$(README_TOOL_APP)/Contents/Info.plist"
	xcrun actool Pinshelf/Assets.xcassets --compile "$(README_TOOL_APP)/Contents/Resources" --platform macosx \
		--minimum-deployment-target 26.0 --app-icon AppIcon --output-partial-info-plist "$(README_TOOL_DIR)/assets-info.plist" >/dev/null
	@# 画面に依存しないロジック（PinshelfCore）を、静的ライブラリにする
	xcrun swiftc -parse-as-library -emit-library -static -emit-module -module-name PinshelfCore -swift-version 6 \
		-target $(SWIFT_TARGET) -module-cache-path "$(README_TOOL_DIR)/module-cache" $(SWIFTC_FLAGS) \
		-emit-module-path "$(README_TOOL_DIR)/PinshelfCore.swiftmodule" -o "$(README_TOOL_DIR)/libPinshelfCore.a" \
		PinshelfCore/Sources/PinshelfCore/*.swift
	@# アプリのコード（入口の AppDelegate と、外の部品を読み込む SparkleUpdater・FeedbackReporter を除く）と、画像を作るプログラムを一緒にビルドする（アプリと同じ設定で）
	find Pinshelf -name '*.swift' ! -name AppDelegate.swift ! -name SparkleUpdater.swift ! -name FeedbackReporter.swift > "$(README_TOOL_DIR)/sources.txt"
	echo scripts/readme-images/main.swift >> "$(README_TOOL_DIR)/sources.txt"
	xcrun swiftc -swift-version 6 -target $(SWIFT_TARGET) -default-isolation MainActor \
		-enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances \
		-plugin-path "$(SWIFT_PLUGINS)" -module-cache-path "$(README_TOOL_DIR)/module-cache" $(SWIFTC_FLAGS) \
		-I "$(README_TOOL_DIR)" -L "$(README_TOOL_DIR)" -lPinshelfCore @"$(README_TOOL_DIR)/sources.txt" \
		-o "$(README_TOOL_APP)/Contents/MacOS/ReadmeImages"
	codesign -f -s "$(DEV_SIGN)" "$(README_TOOL_APP)"
	"$(README_TOOL_APP)/Contents/MacOS/ReadmeImages" docs/images

# 開発用の証明書（DEV_CERT。作者は「nexy Dev Signing」）を作る（最初に一度だけ。あれば作らず、その SHA-1 を出す。
# 途中で、Mac のログインパスワードを聞かれる）。配る版用の証明書と金庫は別のもので、作者だけが持つ（scripts/create-nexy-keys.sh）
cert:
	./scripts/create-signing-cert.sh "$(DEV_CERT)"
