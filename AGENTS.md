# Pinshelf 開発の決まり

## 企画・基本方針
- 画面端・シェイク・両方から棚の出し方を選べる macOS 向け棚アプリ。画面端はカーソルに近い側へ出し、中身があれば件数付きの細い表示を残す。複数棚とピン留めを中心に使い心地を優先する。
- 画像変換やクラウド共有など「置いた後の処理」では正面から競わない。
- 前提環境: macOS 26 以降・App Sandbox（App Store 配布可能な構成）・SwiftUI（必要箇所のみ AppKit）・XcodeGen（`project.yml`）。

## 禁止事項（他アプリ・作業環境アプリ名）
- コード・コメント・README・`docs/`・テストの見本値・コミットメッセージ・PR・GitHub 説明文・リリースノートに、ほかのアプリ・競合アプリ・AI の作業環境アプリの名前や環境変数名を書かない。
- 例外: macOS とその標準アプリ/機能（Finder・Safari・Quick Look 等）、機能・開発で使う外部ライブラリやツール（Sparkle・Xcode・GitHub 等）、同じ作者の Pin シリーズ（Pinshot・Pinstage）、コミットの `Co-Authored-By`。
- AI の作業環境は「AI の作業環境（砂場）」と表現する。手本にした仕組みは名前を出さず、やり方・理由・手順そのものを書く。テストの見本バンドル ID は `com.example.…` を使う。金庫（`scripts/vault.sh`）は特定の環境変数ではなく標準入力が端末（`[ -t 0 ]`）かで判定する。迷う名前は書く前・消す前に利用者に確認する。

## ID・署名・配布・共通ルール
- 詳細は共通ノート「Pinシリーズの決まり.html」「不具合・改善の依頼の窓口.html」を参照。
- アプリ ID: `app.nexy.Pinshelf`（開発 `.dev`・更新試験 `.updatetest`・テスト `.tests`）。画面表示名は `Pinshelf` / `Pinshelf Dev` / `Pinshelf UpdateTest`（`CFBundleDisplayName` のみ変え `PRODUCT_NAME` は変えない）。
- 証明書は 2 本で運用: 開発用 `nexy Dev Signing`（ログインキーチェーン）、配る版用 `nexy Release Signing` と Sparkle 更新鍵は鍵付きキーチェーン（金庫。詳細は共通ノート「Pinシリーズの決まり.html」参照）で管理する。**AI は金庫に触れない（読むだけの `security` コマンドも実行しない）**。
- アドホック署名は `ADHOC=1` を明示したときのみ（`make dist`・`make publish` では使用不可）。`make dist`・`make publish` は利用者のターミナルで実行する。
- 共通部品（`feedback-kit-swift` 等）のタグは一度付けたら動かさず、修正時は新しいバージョンを付けて Swift Package Manager の `exactVersion` を上げる。
- リリース案内を出す前に `gh release list --repo nexy-apps/pinshelf` で公開済みバージョンを確かめる。`release-changes.md` は更新画面にも出るため「アプリの中から更新できます」は書かず、覚え書きのコメントは 1 行で閉じる。

## 多言語対応
- 日本語と英語に対応。設定「一般 → 言語」の初期値は「自動」（macOS の最上位言語が日本語なら日本語、それ以外は英語）。
- 不具合・改善フォームから届く報告の中身（設定一覧等）は画面言語にかかわらず常に日本語にする。
- 名前のないお気に入り棚の仮名は言語非依存の `#1` とし、既存の「棚 N」と `#N` の両方を使用済み番号として数える。
- 文言を追加したら `make l10n-check` で訳漏れを確認する。翻訳表を持つ外部部品を含むビルドでは `CODE_SIGN_STYLE=Manual` を渡す。

## アプリ内更新（Sparkle）と検証
- Sparkle を読み込むのは `Pinshelf/App/SparkleUpdater.swift` に限定し、UI 側は `PinshelfCore` の `AppUpdates` を通す（`make readme-images` では Sparkle を外してビルドするため同ファイルを除外）。
- 更新試験は `make update-test` と `make update-test-log`（`SINCE="..."` 指定可）で行う。ログの確認点: `tccd` の `AUTHREQ_PROMPTING`、`secinitd` の `initializing owners for container`、`SMAppService … status:`（0 未登録・1 有効・2 許可待ち・3 未検出）、アプリ自身の起動・更新ログ。
- `xattr -w` で手動の quarantine 属性を付けさせない（App Translocation になり Sparkle が入れ替えられない）。
- 砂場内では `log show`・`ps` が使えないが `lsappinfo find bundleid=…` で試験アプリの起動状態を確認できる。試験用作業場所（`build/update-test`）は利用者と競合しない別フォルダを使う。

## AI の作業環境（砂場）でのビルド・テスト
- 共通: `export CLANG_MODULE_CACHE_PATH="$TMPDIR/pinshelf-clang-cache"`
- ビルド: `/usr/bin/make build XCODEBUILD_FLAGS="OTHER_SWIFT_FLAGS='\$\$(inherited) -disable-sandbox'"`（ファイル追加時は `make build`、直接 `xcodebuild` するなら先に `xcodegen generate`）
- テスト: `/usr/bin/make test SWIFT_TEST_FLAGS=--disable-sandbox`（`PinshelfCore` は静的ライブラリターゲット。`xcodebuild test` は不可）
- アプリの起動（`open`・`make run`）は砂場で効かないため起動確認は利用者へ依頼する。起動クラッシュの有無だけは `$TMPDIR` にコピーして `codesign --force --deep --sign -` で entitlement を外し、`perl -e 'alarm 3; exec @ARGV' <実行ファイル>` で確認できる（終了コード 142 なら起動処理は通過）。

## Git・PR・ノート更新
- 本家は `nexy-apps/pinshelf`。PR 作成・マージ・Release では常に `--repo nexy-apps/pinshelf` を渡す。
- PR マージ時は必ず `--delete-branch` を付ける。取り込み方（`--rebase`・`--squash`・`--merge`）は PR ごとに判断し、迷うときは理由を添えて聞く。コミット作者が非公開用（noreply）になっているか確認する。
- 機能の実装・README 更新・ビルドとテストが終わったら、報告の前にノートフォルダの `追加機能の候補.html` の該当行・済み件数・進捗バー・おすすめ順・HTML タグ対応を更新し、報告で触れる。
