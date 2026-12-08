## この版の変更（0.3.1）

<!-- 出すたびに、この版の変更に書き直す（make publish が、リリースの説明の先頭と、アプリの中の更新の画面に入れる） -->
<!-- 書き方は Pin シリーズで共通（共通のノート「Pinシリーズの決まり」の 7 の節）：小見出しは「新しいこと → 変えたこと → 直したこと」のうちあるものだけ。各行は「**一言。** くわしい説明」。最後に **English:** で変更だけを短く（この行から後ろは、英語の人のアプリの更新の画面にも出る）。更新のしかた・「設定は残る」は書かない（release-notes.md にある） -->

### 変えたこと

- **設定画面やメニューの言葉づかいと英語表示を整えました。** 自動片付けのアイコンを時計のマークにそろえ、「ポインタ」「お気に入りから外す」「アップデート」などの表現と英語訳を統一しました

### 直したこと

- **画面の端にしまった棚が空になったときに、自動でたたまないことがあったのを直しました。** 浮いた棚を画面の端へしまったあと、中身をすべて取り出してポインタを離すと、設定どおりに帯へたたむ（または閉じる）ようになります
- **棚の右クリックメニューの「貼り付け」の状態が古いままになるのを直しました。** 棚を開いたときや右クリックしたときにクリップボードを確かめ直し、貼り付けられるかどうかを正しく反映します
- **起動した直後に右クリックの「サービス」が反応しないことがあったのを直しました。** 起動時にすぐ受け口を登録するようにしました
- **ドラッグ中に修飾キーで棚を出すとき、ほかのキーと同時押ししていたときの誤反応を直しました。** ドラッグを始めた時点でほかの修飾キーと一緒に押していた場合は、いったん離して押し直したときに棚が出るようになります
- **メニューバー周りや更新確認の細かい不具合を直しました。** 棚からメニューバーのアイコンへ自分の棚の中身を落としたときの挙動や、更新の確認ウィンドウの切り替わり・内部の待機処理を整えました

**English:** Polished labels, tooltips, and English translations, and updated the Auto Clear badge icon to a clock. Fixed an issue where docked shelves stayed open after being emptied, refreshed the Paste menu item state to match the clipboard, registered the Services menu handler immediately on launch, fixed modifier-key triggering when other keys were held at drag start, and improved menu bar drop handling and update-check reliability.
