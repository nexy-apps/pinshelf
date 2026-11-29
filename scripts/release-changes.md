## この版の変更（0.2.2）

<!-- 出すたびに、この版の変更に書き直す（make publish が、リリースの説明の先頭と、アプリの中の更新の画面に入れる） -->
<!-- 書き方は Pin シリーズで共通（共通のノート「Pinシリーズの決まり」の 7 の節）：小見出しは「新しいこと → 変えたこと → 直したこと」のうちあるものだけ。各行は「**一言。** くわしい説明」。最後に **English:** で変更だけを短く（この行から後ろは、英語の人のアプリの更新の画面にも出る）。更新のしかた・「設定は残る」は書かない（release-notes.md にある） -->

### 直したこと

- **ソースからビルドするときの `make stop` の知らせで、pid が文字化けしていたのを直しました。** 「Pinshelf Dev を終了します（pid 123。…）」のように、止めたアプリの pid が正しく出ます。アプリの動きは 0.2.1 と同じです

**English:** Fixed garbled text in the `make stop` message when building from source (the process ID now appears correctly). The app itself works the same as 0.2.1.
