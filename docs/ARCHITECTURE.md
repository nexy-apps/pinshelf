# コードの構成

```
Pinshelf/
├── App/            起動と、アプリ全体に関わるもの
│   ├── AppDelegate           起動・メニューバーのアイコンとメニューのつなぎ・終了の合図（make stop の kill。SIGTERM）を受けて保存してから終わる
│   ├── AppCoordinator(+◯◯)  ドラッグの検出と棚をつなぐ本体。+Drag はドラッグに合わせて棚を出す（画面の端・振る・キー）、
│   │                         +Persistence は保存と復元、+Inbox はメニューバー・クリップボード・サービスから入れる、+ShelfLists はお気に入り・最近閉じた棚、
│   │                         +Expiry は自動で片付ける（コードでは期限。決めた棚があるときだけ、1 分ごとに確かめる）
│   ├── ServiceProvider       サービスのメニュー（右クリック →「サービス」）の受け口。項目は project.yml の NSServices、英語の名前は en.lproj/ServicesMenu.strings
│   ├── ShelfPickerMenu       サービスのメニューの「棚に入れる…」で、ポインタの位置に出す棚の一覧のメニュー
│   ├── StatusItemController  メニューバーのアイコン（落とすと棚に入れる）とメニュー。新しい版があるときの印も出す
│   ├── SparkleUpdater        更新（Sparkle）。新しい版を確かめる・知らせる・入れ替える。Sparkle を読み込むのは、このファイルだけ
│   ├── FeedbackReporter      不具合の報告・改善の依頼のフォームを開く（FeedbackKit を読み込むのは、このファイルだけ）
│   ├── HotKey                どこからでも使えるショートカット（Carbon の RegisterEventHotKey。アクセシビリティの権限は要らない）
│   ├── DockIcon・MainMenu    設定・お気に入り一覧・更新の画面を開いている間だけ Dock と上のメニューバーに出す、そのときのアプリのメニュー
│   ├── AppIcon               アプリのアイコンと 1 色の印。アイコンを出すところは、すべてここから使う
│   ├── AppRelaunch           開き直す（言語を変えたとき）。新しい Pinshelf は、前の Pinshelf が棚を保存して終わるのを待ってから動き始める
│   ├── InterfaceLanguage     画面の言語を起動したときに決める（自動なら、Mac のいちばん上の言語が日本語なら日本語、ほかは英語）
│   └── AppInfo               記録（Logger の subsystem）と、版・ビルド番号の読み出し
├── Monitoring/
│   └── DragMonitor           ほかのアプリで始まったドラッグも含めて、ドラッグの始まり・動き・終わりを見つける（権限なし）
├── Shelf/          棚
│   ├── Model/
│   │   ├── ShelfModel                画面に出す 1 つの棚の中身（選び方・ロック・スタック・元に戻す・ブックマーク）
│   │   ├── ShelfContentReaders       ドラッグのペーストボードから、棚に入れる中身を読む
│   │   ├── ClipboardImporter         クリップボードの中身を、棚に入れる形にする（画像は PNG のファイルにする）
│   │   └── ShelfItemContent+App      中身の名前・アイコン・開き方
│   ├── Windows/
│   │   ├── ShelfController(+◯◯)     棚 1 つ（浮いた棚も画面の端の棚も同じ）。+Docking は画面の端にしまう・たたむ・開く、
│   │   │                             +Resizing は縁で大きさを変える・標準の大きさ、+Identity は名前・色・お気に入りと保存の形式、
│   │   │                             +EmptyShelf は空になった棚を閉じる（設定の「空になった棚」）
│   │   ├── ShelfState                棚の見え方（置き方・名前・色・大きさなど。ShelfView が描く）
│   │   ├── ShelfPanel・ShelfHostingView  棚のウインドウ（前面のアプリからフォーカスを奪わない）と、ポインタの動きを受ける中身のビュー
│   │   ├── EdgeShelfDriver           画面の端の棚を、ドラッグに合わせて出す
│   │   ├── PointerLeaveWatcher       開いた棚からポインタが離れたら、すぐに知らせる（帯にたたむため）
│   │   ├── WindowMoveTracker         棚のウインドウをアニメーションで動かす・利用者が運び終えたのを見分ける
│   │   └── NSScreen+Containing       点のある画面を探す
│   ├── Views/
│   │   ├── ShelfView・ShelfHeader・ShelfMenu  棚・見出し（閉じる・しまう・お気に入りの ★・名前・元に戻す・…・ピン・たたむ）・見出しのメニュー
│   │   ├── ShelfItemsView・ShelfUnitTile      中身の一覧（空なら案内）と、1 つ分（またはスタック）
│   │   ├── EdgeTab                   画面の端の棚をたたんだときの、細い帯（件数を出す）
│   │   ├── ShelfInfoBar              見出しの下の欄（棚のメモ・片付けまでの残り。並びきらなければ 2 行）
│   │   ├── InlineEditField           棚の中で直接入力する 1 行の欄（見出しの名前・メモ。return で決める・esc でやめる）
│   │   ├── ResizeHandles             大きさを変える縁と、光る縁
│   │   ├── ClickablePointer          押せるところにリンク用のポインタを出す
│   │   ├── ShelfMotion               ウインドウの枠のアニメーションと、SwiftUI の中身のアニメーションをそろえる決まり
│   │   └── ShelfColor+UI             棚の色の表示名・色・メニューの丸
│   └── Interaction/
│       ├── ShelfInteraction          棚のウインドウでの操作（Quick Look・キー操作・取り出し）をまとめてつなぐ
│       ├── ShelfKeyboard             棚のキー操作（⌘A・⌘V・⌘Z・⌘L・矢印・delete など）
│       ├── ShelfQuickLook            Quick Look のパネルに、棚で選んでいるものを見せる
│       ├── ShelfDragSource           棚から外へドラッグで取り出す（Finder と同じ移動・コピーの決まり）
│       └── ShelfDropDelegate         棚に落とされたものを受け取る（棚から棚へ移すときは、移す元と中身を伝える）
├── Favorites/      お気に入り一覧
│   ├── FavoritesWindowController・FavoritesListView  お気に入り一覧のウインドウと、その中身（出す・お気に入りから外す）
│   └── FavoriteShelvesList   一覧に出すお気に入りの棚（棚が変わるたびに読み直す）
├── Settings/       設定画面
│   ├── SettingsWindowController  設定のウインドウ（ツールバーのタブ）
│   ├── GeneralSettingsView・TriggerSettingsView・ShelfSettingsView・ContentsSettingsView・IgnoredAppsSettingsView
│   │                             タブごとの中身（一般・出し方・棚・中身・除外するアプリ）
│   └── SettingsComponents・SettingsLabels  設定の共通の部品（ⓘ の説明など）と、選択肢の表示名
├── Persistence/
│   └── ShelfPersistence      棚の中身をファイルに保存する（少し待ってまとめて保存）・起動時に読み込む
├── Localizable.xcstrings   画面の言葉の翻訳表（日本語が元で、英語の訳を書く。make l10n-check で抜けを確かめる）
├── en.lproj/ServicesMenu.strings  サービスのメニューの英語名
├── Licenses/Sparkle.txt    Sparkle のライセンス全文（アプリに同梱）
└── Assets.xcassets         アプリのアイコンと 1 色の印（make icon で書き出す。手で直さない）

PinshelfCore/       画面に依存しないロジック（Swift パッケージ。アプリには静的ライブラリとして組み込む。テストはここ）
├── ShakeDetector・ModifierTrigger・TriggerSettings  シェイクの判定・ドラッグ中に押すキー・棚の出し方の設定
├── EdgeGeometry・DockLayout   画面の端の帯と棚の位置・浮いた棚をしまうときの位置
├── Shelf・ShelfSelection      棚の中身（追加・重複・ロック・スタック・取り出したあとの扱い・元に戻す）と選び方
├── ShelfIdentity              棚の名前・色・お気に入りの仮の名前
├── ShelfExpiry                自動で片付ける時刻（画面では「自動で片付ける」。今日の終わり・3 日後・1 週間後）と残りの時間
├── ShelfSizing・ShelfGridLayout  棚の大きさ（縁でつかむところ・最小と最大・標準の大きさ）と、中身の列の数
├── ShelfSnapshot・ShelfSnapshotStore・BookmarkCoding  保存の形式（前の形式からの移し替えも）・JSON の読み書き・ブックマーク
├── ShelfBehavior・Clipboard   入れる棚・取り出したあとの扱いなどの設定、クリップボードのショートカット
├── LaunchAtLogin              ログイン時に起動（SMAppService）
├── AppUpdates                 更新の状態（使えるか・自動で確認するか・知らせる新しい版）。更新そのものは AppUpdateService（アプリでは SparkleUpdater）が受け持つ
├── AppLanguage                画面の言語の設定（自動・日本語・English。アプリの設定の AppleLanguages に書く）と、画面に出す言語の決め方
├── FeedbackContext            不具合の報告・改善の依頼に自動で付ける情報（設定と使っている様子）
└── AppVersion                 版の見分け方（1.0.0 より前は β 版。「（β 版）」の言葉はアプリの側で付ける）

scripts/
├── make-app-icon.swift      アプリのアイコンと 1 色の印をコードで描いて、Assets.xcassets に書き出す（make icon）
├── create-signing-cert.sh   開発用の証明書（nexy Dev Signing）をログインキーチェーンに作る（make cert）
├── create-nexy-keys.sh      配る版用の証明書・更新の鍵・それを入れる金庫を作る（作者が 1 回だけ。Pin シリーズで共通）
├── vault.sh                 金庫を開けてコマンドを流し、必ず閉める（make dist・make publish）
├── signing-check.sh         配る版用の証明書が使えるか・アプリがその証明書で署名されたかを、指紋（SHA-1）で確かめる（make dist）
├── make-appcast.sh          更新ファイル（zip）に署名して、版の一覧（appcast.xml）を作る。更新の説明は日本語と英語を出し分ける（make publish・make update-test）
├── check-localizations.swift  画面の言葉の訳の抜けを、ビルドが書き出す一覧と翻訳表を比べて確かめる（make l10n-check）
├── publish-check.sh         公開の前に、Git の状態・この版の変更（日本語と英語がそろっているか）・更新の鍵を確かめる（make publish）
├── push-appcast.sh          版の一覧を、Pin シリーズで共有する置き場所に、最新を取り直してから送る（make publish）
├── update-test.sh           更新を手元で通しで試す準備をする（make update-test。update-test-key.swift は、その試験用の鍵を作る）
├── update-test-log.sh       更新の試験の間の macOS の記録を書き出す（make update-test-log）
├── readme-images/           README の見本の画像を作る（make readme-images。棚・帯はアプリと同じ部品で実際に出して写し、架空のデスクトップに並べる）
└── release-*.md             リリースの説明（β 版の注意・この版の変更・ダウンロードと開き方。make publish がつなげる）

Vendor/Sparkle/     更新の仕組み（Sparkle）の配布物。make が取り寄せるので、リポジトリには入れない
project.yml         XcodeGen の設定（Pinshelf.xcodeproj はここから作るので、リポジトリには入れない）
Makefile            ビルド・起動・テスト・インストール・配布（README の「開発するとき」）
```

## 設計のメモ

### 棚はどれも同じ

- 浮いた棚も、画面の端の棚も、画面の端にしまった棚も、同じ `ShelfController` 1 つで扱う。違うのは置き方（`ShelfState.placement`）だけ
- 画面の端の棚は、`EdgeShelfDriver` がドラッグを始めたときに作って画面の端にしまうだけで、出たあとは、真ん中で作って画面の端にしまった棚とまったく同じに動く（運んだ場所にとどまる・帯の近くに来たら開く）
- 画面の端にしまった棚がすでにあれば、新しい画面の端の棚は作らない。振る・キーで出す棚は、いつも新しく開く

### ドラッグの見つけ方（権限なし）

アクセシビリティの権限を使わずに、ほかのアプリで始まったドラッグを見つける（`DragMonitor`）。

- マウスのボタンが押されたら（グローバルのイベント監視）、ドラッグ用のペーストボードの `changeCount` を覚え、ボタンが離されるまで位置を調べ続ける（60 回/秒）
- 押している間に `changeCount` が変わったら、何かがドラッグされ始めたと見なす
- 修飾キーで出すときは、押しているキーを調べるだけで、キーの入力は監視しない

### 画面の端の帯にたたむ

- ポインタが離れたらすぐにたたむ（`PointerLeaveWatcher`）。「ポインタが外へ出た」の知らせでその場で確かめ、知らせが届かないときのために 0.08 秒おきにも位置を調べる。棚の縁から 2pt までは棚の上とみなす
- メニュー・Quick Look・名前の入力・大きさの変更の間と、マウスのボタンを押している間（見出しをつかんで運んでいる・中身を取り出している）は、たたまない。ボタンを放したときに離れていれば、そこでたたむ

### 縁で大きさを変える

- つかめる範囲・大きさ・変えられる向きの計算は `PinshelfCore` の `ShelfSizing`。辺は 7pt、角は 12pt。角丸の外の透明なところもクリックを素通りさせない（角をつかめるように）
- macOS は、前面にないアプリがポインタの形を変えるのを許さない。そのため、ポインタの形が変わるのは棚がキーウインドウのときだけで、ふだんは縁を光らせて見分ける（棚をキーにすると、キーボードの入力が棚に移ってしまうので、しない）
- 棚が開くアニメーションの途中でつかんでも、アニメーションに上書きされない（枠を変えるときは、長さ 0 のアニメーションで前のアニメーションを止める）
- 中身の列の数は、棚の横幅で決める（`ShelfGridLayout`）。中身が増えてスクロールバーが出ても、列は減らない

### 動き

- ウインドウの枠の動き（`WindowMoveTracker`）と中身の動き（SwiftUI）は、同じ長さ・同じ速さの変わり方にそろえる（`ShelfMotion`）
- 帯にたたむときは、たたむとき用の速さの変わり方にする（`ShelfMotion.foldTimingFunction`。すぐに動き出し、少しだけ勢いをつけてから、画面の端に向かってなめらかに止まる）。開くときと同じ変わり方だと、はじめの 2 コマほどで半分以上縮み、棚が一瞬で消えたように見える。開くときを逆に再生すると、長く動かないあと最後の一瞬で一気にしまわれる。どちらも試して不自然だったので、分けた
- たたむときの棚と帯の入れ替わり（透明度）は、枠より遅らせる（`ShelfMotion.foldFadeAnimation`）。棚が端へ滑り込んでいる間は見えたままにし、端に近づくにつれて帯に入れ替える（枠と同じ速さで消すと、滑り込む動きが見える前に棚が消えてしまう）
- 帯と棚の切り替えは、どちらも出来上がりの大きさのまま置き、縮む・広がるウインドウの枠で切り抜く。棚は画面の端と反対の側に寄せる（枠の内側の辺と一緒に動き、引き出しのように端へ滑り込む・端から滑り出る）。帯は画面の端の側に寄せる（枠が縮み切る前から画面の端に付いている）
- 帯と棚は、出す・消す（transition）ではなく、いつも置いたまま透明度で入れ替える（`ShelfView`）。SwiftUI は消えていく途中の部品の置き場所を消え始めたときのまま固定するので、transition だと枠が動いても寄せる位置についてこず、ウインドウの左上に貼り付いたまま画面の端から離れて見えるため。見えていない側は、クリックを受けず（`allowsHitTesting`）、帯にたたんでいる間は棚の中身もつかまない（`ShelfInteraction.canGrabItems`）
- 消している途中で出し直したら、消すのをやめてその場から出し直す。「視差効果を減らす」がオンなら、短いフェードだけにする

### 保存

- 棚の中身は `~/Library/Containers/app.nexy.Pinshelf/Data/Library/Application Support/Pinshelf/shelves.json` に保存する（サンドボックスのコンテナの中）
- ファイルは security-scoped bookmark で覚えるので、再起動後も開け、移動・名前の変更にも追従する。ドロップで受け取ったファイルには今だけアクセスできるので、受け取ったらすぐブックマークにする
- 中身が変わったら 0.5 秒後にまとめて保存し、終了するときにも保存する。`make run`・`make stop` の `kill`（SIGTERM）も受けて、ふつうに終了する（8 秒たっても終わらなければ、`make stop` は強制終了する）
- 保存ファイルが壊れていたら `shelves.broken-<時刻>.json` に移して、空の状態で始める
- 前の形式（画面の端の棚を別に保存していた・ピン留めと呼んでいた・大きさを配列で保存していた）で保存したものは、起動したときに今の形式に移す。保存のキーの名前は、前のまま残している
- 使い続けても容量が増え続けないよう、Pinshelf が自分で作るファイルは、どれも決まった基準で消す（棚に置いた元のファイルは消さない）
  - 最近閉じた棚: 10 個まで。古いものから一覧と保存ファイルから外す
  - クリップボードから入れた画像（`Pinshelf/Clipboard/` の PNG）: どの棚でも（最近閉じた棚・⌘Z で戻せる分でも）使われなくなったら、完全に消す（ゴミ箱には入れない）。棚が変わるたびに 2 秒待ってまとめて片付け、起動したときにも片付ける。書き出してから棚に置くまでの間に消さないよう、入れたばかりの画像は 1 分残し、そのあとでもう一度片付ける（`ClipboardFiles.cleanUpPlan`）
  - Quick Look でテキストを見るための一時ファイル（一時フォルダの `Pinshelf-QuickLook`）: 棚から外したテキストの分は次に選ぶ・見るときに、閉じた棚の分は閉じたときに消す。起動したとき・終了するときに、フォルダごと消す
  - 読めなかった保存ファイルの控え（`shelves.broken-<時刻>.json`）: 新しいものから 3 つだけ残す（`ShelfSnapshotStore.removeOldUnreadableFiles`）
  - 元に戻す（⌘Z）は、メモリの中だけ（棚ごとに 20 回分）。設定（UserDefaults）は決まった項目だけで、増え続けない

### メニューバー

- SwiftUI の `MenuBarExtra` はドロップを受けられないので、アイコンは AppKit の `NSStatusItem` で作る。あわせて、設定画面も自前のウインドウで開く（メニューバー常駐のアプリで、設定画面が後ろに隠れないように）
- メニューの項目には右クリックのメニューを付けられないので、お気に入りから外す操作は「お気に入りから外す ▸」の中から棚を選ぶ形にしている（右クリックで選ばれたことを見分けて小さなメニューを出す形も試したが、メニューが一度閉じてから出し直すため使いにくく、やめた）
- お気に入りから外した棚は、出していればふつうの棚として残し、閉じて隠していれば閉じる（「最近閉じた棚」に入る）

### Dock と上のメニューバー

- ふだんはメニューバーだけに常駐し（`LSUIElement`）、設定・お気に入り一覧のウインドウを開いている間だけ Dock に出す（`DockIcon`。Pinshot と同じ作り）。棚は重ねて出す部品なので、開いていても Dock には出さない
- 更新の画面は Sparkle のウインドウで、開け閉めを自分では検知できないので、確かめ始めてから確かめ終えるまで、名前付きの印で Dock に出しておく（`DockIcon.hold`・`release`）
- Dock に出ている間は、上のメニューバーに Pinshelf のメニュー（設定…・終了・編集・ウインドウを閉じる）が出る（`MainMenu`）。編集メニューがあるので、文字の欄でも ⌘C・⌘V・⌘A・⌘Z が効く
- 棚の ⌘A・⌘V・⌘Z などは、棚がメニューより先に受け取る（`ShelfPanel.performKeyEquivalent`。macOS は ⌘ の付いたキーを、キーウインドウ → メニューの順に渡すため）
- 棚をクリックした直後の ⌘Q では終了しない（上のメニューバーには前のアプリが出ていて、そのアプリを終了するつもりで押すことが多いため。Pinshot と同じ）

### アイコン

- アプリのアイコンは、トレーに入れたカードを赤いピンで留めた絵（Pin + Shelf）。作りは Pinshot のアイコンにそろえ（白いものを赤いピンで留める）、背景の色（Pinshot は青、Pinshelf はオレンジ）で見分ける
- `scripts/make-app-icon.swift` がコードで描き、`make icon` で書き出す。色付きのアイコン（`AppIcon`。16〜1024 px の PNG）と、同じ絵を 1 色にした印（`AppSymbol`。PDF のテンプレート画像。メニューバー・画面の端の帯・空の棚）の 2 つ
- 1 色の印は、重なるところにすき間を空ける。カードは色付きのアイコンよりトレーから大きく出し（出ている分が少ないと、ただの箱に見える）、ピンはカードの内側に置く（上の辺からはみ出すと、人の頭に見える）
- メニューバーだけのときに設定したアイコンは、Dock に出たときに使われず、macOS が覚えている仮のアイコンで出ることがあるので、Dock に出すたびに設定し直す（`AppIcon.applyToApp`）。`make run`・`make install` は、`/Applications/Pinshelf Dev.app` に置いたあと、Launch Services に登録し直す（`lsregister -f`）

### ショートカットとログイン時に起動

- 「クリップボードから棚へ」のショートカットは、Carbon の `RegisterEventHotKey` で登録する（アクセシビリティの権限は要らない。Pinshot と同じ作り）。⌘⇧V は多くのアプリで「スタイルを合わせて貼り付け」なので、選べるものから外した
- ログイン時に起動は、`SMAppService` でアプリ自身をログイン項目に登録する（サンドボックスのままで使える）。利用者が選ぶまで登録しない（App Store の決まりに合わせる）
- システム設定の「ログイン項目と機能拡張」でも変えられるので、状態は保存せず、設定画面を開くたびに macOS に問い合わせる
- アプリの場所で登録するので、`/Applications/Pinshelf Dev.app`（`make run`・`make install` のどちらも、ここに置く）か、Releases から入れた `/Applications/Pinshelf.app` で入れる

### 署名

- 決まりの全体は、共通のノート「Pinシリーズの決まり」（アプリの ID・証明書・金庫・アドホック署名の扱い）。ここには Pinshelf での形だけを書く
- macOS は、アプリが同じものかを「アプリの ID ＋ 署名の証明書」で見分ける（許可・サンドボックスの保存場所・キーチェーンの読み書きの許し）。アドホック署名は、ビルドし直すたびに別のアプリと見なされるので、決まった自己署名の証明書で署名する
- ID と証明書は、使い道で分ける

  | 使い道 | ID | 画面の名前 | 証明書 |
  |---|---|---|---|
  | 配る版（`make dist`・`make publish`） | `app.nexy.Pinshelf` | Pinshelf | `nexy Release Signing`（作者の金庫の中） |
  | 開発のビルド（`make run`・`make install`） | `app.nexy.Pinshelf.dev` | Pinshelf Dev | `nexy Dev Signing`（各自のログインキーチェーン。`make cert`） |
  | 更新の試験（`make update-test`） | `app.nexy.Pinshelf.updatetest` | Pinshelf UpdateTest | `nexy Dev Signing` |
  | テスト（Xcode から。`make test` は `swift test` で署名なし） | `app.nexy.Pinshelf.tests` | — | `nexy Dev Signing` |

- 開発のビルドを置く場所は 1 つ: `make run`（Debug）も `make install`（Install）も、ビルドしたものを `/Applications/Pinshelf Dev.app` に写して置き換える（中身は最後に流したほう）。
  ファイルの名前（PRODUCT_NAME）は `Pinshelf` のまま変えず、写すときに名前を付ける（フォルダの名前を変えても署名は崩れない）。
  同じ ID のアプリが 2 か所にあると、どちらが開くか・システム設定の許可の一覧（ファイルの名前が出る）でどれが開発版かが分かりにくいので、
  Launch Services には `Pinshelf Dev.app` だけを登録し、ビルドのフォルダの `Pinshelf.app` は登録を外す（`place_dev_app`）。
  `make build`・`make readme-images` は、ビルドのフォルダのまま使う（起動しない・画面に出さないため）
- ビルドの設定は `project.yml` の 3 つ。Debug（`make build`・`make run`）、Install（`make install`。Release と同じ最適化・Hardened Runtime で、ID・名前・証明書・空の公開鍵は Debug と同じ。YAML のアンカーで Debug と共有する）、Release（`make dist`）
- 開発のビルド・アイコンや README の画像を作る道具も、開発用の証明書で署名する。証明書がなければ止まって `make cert` を案内し、`ADHOC=1` を付けたときだけアドホック署名にする（`1` だけを受け付ける。配る版には効かない）。`make build`・`make install` は、ビルドのあとに想定の署名になったかを `codesign -dvv` で確かめる（開発用の証明書は人ごとに違うので、名前で見る）
- 配る版用の証明書と、更新ファイルの署名の鍵（Sparkle・アカウント名 `nexy-release`）は、作者の Mac の鍵付きのキーチェーン（金庫。`~/Library/Keychains/nexy-release.keychain-db`）に入れる。金庫はふだん閉まっていて、検索リストにも入れない（閉まった金庫をほかのプログラムが探すと、パスワードの画面が出るため）。`make dist`・`make publish` は `scripts/vault.sh` を通して、その場でパスワードを聞いて開け、開けている間だけ検索リストに入れ（Xcode は、検索リストにない箱の証明書を `--keychain` を渡しても見つけられない。2026-11-27 に確かめた）、終わったら（失敗や control + C でも）閉めて検索リストを戻す。パスワードを打てるターミナルから流したときだけ開け、AI の作業環境のようにターミナルのないところ（標準入力が端末でないとき）からは開けない
- 証明書は名前ではなく指紋（SHA-1）で確かめる。`make dist` は、署名の前に金庫の証明書の指紋が `project.yml` の Release の `CODE_SIGN_IDENTITY`（Xcode もこの指紋で証明書を選ぶ）と合うか、署名のあとにアプリがその証明書で署名されたかを確かめる（`scripts/signing-check.sh`）
- Debug ではアプリのコードを `Pinshelf.debug.dylib` に分けて読み込むので、自前の証明書でも読み込めるよう、Debug だけ Hardened Runtime を切っている
- PinshelfCore は、埋め込むフレームワークにすると自前の証明書で署名したときに読み込みを断られることがあるので、静的ライブラリにしている
- Apple の Developer ID は使わず、公証も受けていない（初めて開くときに「このまま開く」が要る）
- 配る版（Release）には、デバッガをつなぐための許可（`get-task-allow`）を入れない（`CODE_SIGN_INJECT_BASE_ENTITLEMENTS = NO`。何もしないと、Xcode がビルドのときに足す）

### 更新

Developer ID に登録しない前提で、[Sparkle](https://sparkle-project.org) 2 を使う。検討の経緯と根拠は、ノート「更新の仕組みの方針」にまとめてある。

- **取り込み方**: 公式の配布物（`Sparkle.framework` と道具）を `make` が取り寄せ、決めてある SHA-256 と合うことを確かめて `Vendor/Sparkle` に置く。Swift パッケージにしないのは、取り寄せる版と中身を固定し、道具（`generate_appcast` など）も同じ配布物から使うため。Sparkle の版を上げるときは、`Makefile` の `SPARKLE_VERSION` と `SPARKLE_SHA256` を一緒に変える
- **本物かの確かめ**: 更新ファイル（zip）は、作者の EdDSA の鍵で署名する。アプリには公開鍵（`SUPublicEDKey`。`project.yml` の `PINSHELF_UPDATE_PUBLIC_KEY`）を入れ、Sparkle が署名を確かめてから入れ替える。秘密鍵は作者の金庫の中にあり、`generate_appcast` が版の一覧を作るときに zip に署名する（`sign_update` は使わない）。公開鍵の入っていないビルド（開発のビルド。`project.yml` の Debug と Install は空にする）では、更新の機能を出さない（`SparkleUpdater.start` が nil を返す）
- **「このまま開く」が要らない理由**: Sparkle が自分でダウンロードして確かめた版からは、ダウンロードのしるし（quarantine）を外す。だから、更新で入れた版は Gatekeeper に止められない（初めて入れるときは、ブラウザで落とした DMG にしるしが付くので、1 回要る）
- **サンドボックス**: サンドボックスの中からは自分を入れ替えられないので、Sparkle の入れ替え役（XPC サービス。`SUEnableInstallerLauncherService`）に任せ、それと通信する許可（`mach-lookup` の例外）を足している。ネット接続の許可（`network.client`）は、確認とダウンロードのため
- **ライブラリの検証**: Team ID のない署名（アドホック・自己署名）では、Hardened Runtime のままだと、埋め込んだ Sparkle の読み込みを断られる。`cs.disable-library-validation` で検証を切っている（切らないと、起動で落ちる）
- **確かめる間隔**: 1 時間に 1 回（`SUScheduledCheckInterval` 3600。Sparkle が受け付けるいちばん短い間隔）。起動したときは、前に確かめてから 1 時間以上たっていれば、すぐ確かめる。版の一覧は小さな XML 1 つなので、1 時間ごとでも GitHub への負担は小さい
- **知らせ方**: メニューバーに常駐するアプリなので、自動で見つけた新しい版は画面に割り込ませず、アイコンの印とメニューで知らせる（Sparkle の「控えめな知らせ」の作法。`standardUserDriverShouldHandleShowingScheduledUpdate` で、いつも自分で受け持つ）。メニューから選ぶと、Sparkle の更新の画面が前面に出る
- **印の形**: 1 色の印の右下を丸く切り抜き、下向きの矢印を抜いた丸を置いたアイコンに替える（`AppIcon.symbolWithUpdateBadge`）。テンプレート画像のままにして、色は付けない。ソースで確かめたメニューバーのアプリ 14 個のうち、印を付ける 5 個はどれも 1 色（点か、アイコンの差し替え）で、色付きの印は 1 つもなかった。色付きの点は、マイク・カメラの使用中の印とも紛れやすい。前は右上に 6pt のアクセントカラーの丸を重ねていたが、目立たなかった
- **印を消すとき**: 印は「まだ入れていない新しい版がある」の意味で、入れるか飛ばすまで出しておく。Sparkle の説明書は「画面を見てもらったら印を消す」作り（`standardUserDriverDidReceiveUserAttention`）を勧めるが、それだと更新の画面を開いて「あとで通知」で閉じただけで消え、次に自動で確かめるまで戻らないので使わない。見つけた版とビルド番号を `UserDefaults` に保存し（`AppUpdates`）、起動したときに今の版より新しければ印を戻す（終了しても消えないように）。消すのは、利用者が「このバージョンはスキップ」を選んだとき（`updater(_:userDidMake:forUpdate:state:)` の `.skip`）・確かめ直して新しい版がなかったとき（`updaterDidNotFindUpdate`。通信の失敗では呼ばれない）・入れて今の版が同じか新しくなったとき
- **確認中の小窓の長さ**: 問い合わせはすぐ終わり、「アップデートを確認しています…」の小窓が一瞬で閉じてちらついて見えるので、Sparkle の標準の画面（`SPUStandardUserDriver`）を `PacedUserDriver` で包み、小窓を少なくとも 0.5 秒は出してから結果の画面に渡す（そのため `SPUStandardUpdaterController` ではなく、`SPUUpdater` を自分で作る）
- **画面の側との分け方**: Sparkle を読み込むのは `SparkleUpdater` だけ。メニューと設定は、`PinshelfCore` の `AppUpdates`（状態）を通して使う。Sparkle なしでアプリのコードをビルドする `make readme-images` と、テストのため
- **版の一覧**: `appcast.xml` は、組織 nexy-apps の GitHub Pages のリポジトリ（[nexy-apps.github.io](https://github.com/nexy-apps/nexy-apps.github.io)）の `pinshelf/appcast.xml` に置き、アプリは `https://nexy-apps.github.io/pinshelf/appcast.xml` から読む（`SUFeedURL`。配ったあとは変えない。のちに独自のドメインを付けても、GitHub Pages が同じ道筋のまま転送し、Sparkle は転送をたどる）。アプリのリポジトリには置かない。β 版は GitHub の「最新の版」に出ないので、Releases の latest は使えない。載せるのは、いちばん新しい版だけ。この版の変更（`scripts/release-changes.md`）を、Markdown のまま埋め込む
- **版の比べ方**: Sparkle は `CFBundleVersion`（ビルド番号）で新旧を比べる。出すたびに必ず上げる
- **配る版の署名**: 配る版は、どの版も同じ証明書（`nexy Release Signing`）で署名する。macOS 14 以降は、サンドボックスの保存場所もアプリの署名にひも付き、署名の違う版が開くと macOS が利用者に確認するため、証明書を替えると、更新のあとに確認が出たり、引き継げなかったりする。証明書は 9999 年まで使えるように作ってあり、替えない（替えるときは、ID を変えて出し直すのと同じ扱い）。0.3.2 までは ID `app.pinshelf.Pinshelf`・アドホック署名で配っていたが、2026-11 に ID と署名を改め、0.1.0 から出し直した（前の版からは更新しない）
- **記録**: 起動のたびに、版・「ログイン時に起動」の状態（`AppDelegate`）と、棚のファイルをどう戻せたか（ブックマークで・パスで・見つからず。`ShelfPersistence`）を、macOS の記録に 1 行ずつ残す。入れ替えのあとに引き継がれたかを、あとから確かめられる
- **ライセンス**: Sparkle のライセンス（MIT など）は、配るものに全文を含める決まり。`Pinshelf/Licenses/Sparkle.txt` として同梱する（`make` が、取り寄せた配布物から写す）

### 版とリリース

Pinshot と同じ決まりにしている。

- 版は `project.yml` の `CFBundleShortVersionString` と、ビルド番号 `CFBundleVersion` で決める。`make dist`・`make publish` も、ここから版を読む
- 1.0.0 より前は β 版。設定画面の版にも「（β 版）」（英語の画面では「(beta)」）と出る。正式版は 1.0.0 にする
- 出すたびに、版とビルド番号を上げ、`scripts/release-changes.md`（この版の変更）を書き直す（書き方は Pin シリーズで共通。ファイルの頭の覚え書きと、共通のノート「Pinシリーズの決まり」の 7 の節の「リリースの説明の書き方」）
- `make publish BETA=1` で β 版としてプレリリースにする（タグは `v<版>-beta.1`。説明の先頭に `scripts/release-notes-beta.md` の注意が付く）。正式版は `BETA` を付けずに `make publish`
- リリースの説明は「この版の変更」＋「ダウンロードと開き方」（`scripts/release-notes.md`）をつなげたもの。`make publish` は GitHub CLI（`gh`）で Release を作る
- `make publish` は、先にコミット済みで GitHub の main と同じか・タグがまだないかを確かめ（`scripts/publish-check.sh git`）、この版の変更に、版の合う見出し・日本語の変更点・英語の説明がそろっているかを確かめて（`publish-check.sh notes`）、金庫を開けてから、金庫の更新の鍵が `project.yml` の公開鍵と合うかを確かめる（`publish-check.sh key`）。そろっていなければ何も作らずに止まる。そのあと、DMG と zip を作り、`build/appcast-site`（金庫を開ける前に取り寄せておいた版の一覧の置き場所）の `pinshelf/appcast.xml` を作り直し、Release を作ってから、版の一覧をコミットしてプッシュする。置き場所は Pin シリーズの 3 つで共有するので、プッシュは `scripts/push-appcast.sh` が、送る直前に置き場所の最新を取り直し（main のブランチごと合わせる）、その上に `pinshelf/appcast.xml` だけを置き直してから行い、断られたら 3 回までやり直す（取り寄せてからビルドと署名の数分の間に、ほかのアプリが先に送ると、そのままでは断られて「Release は出たのに版の一覧が古い」になるため。2026-11 に Pinshot で 2 回起きた）。止まったときは、出てくるコマンドをもう一度流せば送り直せる。版の一覧に署名するとき、Mac が画面で金庫のパスワードをもう一度聞く（金庫は開いているが、更新の鍵を確認なしに使ってよい道具に `generate_appcast` が入っていないため。「許可」で進める）。Release は `gh` に `--repo nexy-apps/pinshelf` を渡して作る（手元には写しの `yzanbo` など、送り先がほかにもあるため）
- 更新ファイルの署名の鍵（EdDSA）は Pin シリーズで共通の 1 本で、作者が `scripts/create-nexy-keys.sh` で一度だけ作った（金庫の中）。失くすと更新を届けられなくなるので、控えを Mac の外に保管してある（決まりは共通のノート「Pinシリーズの決まり」）
- テストは手元だけで流す（GitHub Actions では流さない）。`make setup` で git hooks（`.githooks/pre-push`）を有効にすると、push の前に `make test` が流れ、失敗したら push を止める
- DMG は、使える macOS では `diskutil image create` で作る（`hdiutil create` は macOS 26 で「使わなくなる」と警告が出るため）

### 言葉と見せ方の決まり

- 「お気に入り」（★）は、前は「ピン留め」と呼んでいたが、見出しのピン（画面の端で開いたままにする）と紛らわしいので改めた
- 見出しの ★ は、お気に入りかどうかがすぐ分かるよう、いつも出して、押すと切り替わるボタンにしている。名前の横ではなく左のボタンの並びに置くのは、いちばん狭い画面の端の棚（幅 150。元に戻すボタンも出ているとき）でも、ほかのボタンに重ならないようにするため。名前を置く場所が 16pt より狭いときは、名前（件数）を出さない
- 棚のメニューは、この棚のこと → 大きさ → すべての棚に効く設定 → 窓の操作、の順に並べ、まとまりごとに区切り線を入れる。サブメニューにするのは、選ぶものが多い「色」と「自動で片付ける」。お気に入り・開いたままは、文言を変えずに ✓ の付く項目にする
- 「画面の端にしまう」（今この棚をしまう）と紛らわしくならないよう、すべての棚の設定は「画面の端までドラッグしたら自動でしまう」とし、「すべての棚」の見出しの下にまとめる
- 設定画面では、スイッチの下に今の状態を言い直すだけの説明は置かない（説明は ⓘ の中）。選択肢の意味が分かりにくい項目にだけ、選んだものの説明を出す
- 設定画面のタブの絵は、項目の種類を表すものなので SF Symbol のまま。アプリを表すところ（メニューバー・帯・空の棚）は、アプリの印を使う

### 画面の言葉（日本語と英語）

決まりは Pin シリーズで共通（共通のノート「Pinシリーズの決まり」の 16 の節）。

- 日本語が元の言語で、英語の訳を String Catalog（`Pinshelf/Localizable.xcstrings`）に書く。キーは日本語の文そのもの
- 画面の言語は、起動したときに Pinshelf が決める（`InterfaceLanguage`。`main` の最初）。初めは「自動」で、Mac のいちばん上の言語が日本語なら日本語、ほかは英語。macOS に任せると、「ドイツ語、日本語」のように対応していない言語の次に日本語を置いた人も日本語になるので、決めた言語を、起動したときだけ効く設定（引数のドメイン。`UserDefaults.setVolatileDomain`。保存はしない）に入れる。手元の Mac の設定や起動の引数より優先されることを、試しのアプリで確かめた。起動の引数で `-AppleLanguages` を渡したとき（英語の画面を確かめるときなど）は、それを使う
- 設定の「一般」→「言語」で、自動・日本語・English を選べる（`AppLanguage`）。選んだ言語は、アプリの設定の `AppleLanguages` に書く（自動なら消す）。macOS のシステム設定でアプリごとに選んだ言語と同じ置き場所なので、どちらで変えても食い違わない。macOS は起動したときに言語を決めるので、選んだ言語がいまの言語と違えば「開き直す」ボタンを出す。この案内とボタンは、選んだ言語（開き直したあとの言語）で出す（いまの言語が読めない人でも分かるように。`InterfaceLanguage.localized(_:in:)` で言語を指定して翻訳表から引く）。開き直すときは、新しい Pinshelf を開いてからいまの Pinshelf を終了し（終了するときに棚を保存する）、新しい Pinshelf は前の Pinshelf が終わるのを待ってから動き始める（`AppRelaunch`。保存し終える前の棚を読まないように。待っている間に終わるときは保存しない）
- SwiftUI に文字をそのまま書いたところは自動で訳の対象になる。文字を受け取る自前の部品は、引数を `LocalizedStringResource` にする（設定の部品 `SettingTitle`・`SettingsNote`・`OptionPicker`・`KeyHintRow`・`InlineEditField`、選択肢の名前と説明 `SettingsLabels`・`ShelfColor+UI`・`ShelfExpiryOption.title`、メニューの項目 `StatusItemController.item(_:)`・`MainMenu` の `addItem(_:)`、設定のタブ `makeTab`）。呼ぶ側で `String(localized:)` を包むと、包み忘れても気づけない（訳す対象として書き出されないので `make l10n-check` にも出ない）ため。棚の名前など訳さない文字は `item(verbatim:)` や `Text(verbatim:)` のように分ける。`String` の性質（ポップアップの説明・副題など）に入れるところと、`String` を返すところだけ `String(localized:)` で書く
- 「3 個」などの件数は、翻訳表の複数形の書き分けで英語の 1 item / 2 items を分ける。語順が変わる文は、つなぎ合わせずに文ごと訳す（「%@ ほか %lld 個」→「%@ and %lld more」）
- 画面に依存しない中心のロジック（PinshelfCore）には、画面の言葉を置かない。版の「（β 版）」はアプリの側で付け、クリップボードの画像のファイル名の頭の言葉（「クリップボード」「Clipboard」）はアプリの側で訳して渡す
- 名前のない棚をお気に入りにしたときの仮の名前は、言語によらない「#1」「#2」…にする（数字だけだと、見出しで名前の横に並ぶ件数と見分けにくいため）。前の版で付いた「棚 1」はそのまま残し、番号を数えるときはどちらも使っている番号として見る
- 不具合・改善の依頼の報告に付ける設定の一覧は、画面の言語によらず日本語のまま送る（作者が読むため）。選択肢の名前は、訳す前の日本語（`SettingsOption` の `reportName`。`LocalizedStringResource` の `key`）を使う。記録（Logger）も日本語のまま
- Xcode の画面でビルドすると、翻訳表に新しい言葉が自動で足されるが、`make build`（xcodebuild）では足されない。言葉を足したり変えたりしたら `make l10n-check` を流し、出てきた言葉を英語の訳と一緒に翻訳表に書き足す
- 更新の画面の説明は、`scripts/release-changes.md` の「**English:**」の行から後ろを英語の説明として、版の一覧に `xml:lang="ja"`・`xml:lang="en"` の 2 つの説明を載せる（`make-appcast.sh`）。Sparkle が使う人の言語に合うほうを選ぶ

## テスト

- `make test`（または Xcode の ⌘U）で、`PinshelfCore` のテストを流す（シェイクの判定・棚の位置・棚の中身と選び方・保存の形式と移し替え・設定・大きさ・版の見せ方など）
- 画面の操作は、[TESTING.md](TESTING.md) の一覧で手で確かめる
