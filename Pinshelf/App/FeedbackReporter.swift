import AppKit
import FeedbackKit
import PinshelfCore

/// 「不具合の報告・改善の依頼…」のフォームを開く（フォームの画面と送る処理は FeedbackKit が持つ）。
///
/// 自動で付ける情報の決まりは共通のノート「不具合・改善の依頼の窓口（仕様）」の 15 の節。
/// 個人の情報になりうるもの（ファイル名・棚の名前・除外するアプリの名前）は付けない
enum FeedbackReporter {
    /// 中継に送るときのアプリの ID。開発のビルド（app.nexy.Pinshelf.dev）でも本番の ID を渡す（部品の決まり）
    static let appID = "app.nexy.Pinshelf"

    /// 中継の URL（Info.plist の NexyFeedbackEndpoint）。空のビルドでは、メニューに項目を出さない
    static var endpoint: URL? {
        guard let text = Bundle.main.object(forInfoDictionaryKey: "NexyFeedbackEndpoint") as? String,
              !text.trimmingCharacters(in: .whitespaces).isEmpty
        else { return nil }
        return URL(string: text)
    }

    /// フォームを開く（すでに開いていれば前に出す）
    /// - Parameter shelves: いま持っている棚（数だけを数える）
    static func show(shelves: [ShelfController]) {
        guard let endpoint else { return }
        let rows = FeedbackContext.rows(settings: settings(), usage: usage(shelves: shelves))
        FeedbackForm.show(
            appID: appID,
            appName: "Pinshelf",
            endpoint: endpoint,
            settings: rows.map { FeedbackSetting(name: $0.name, value: $0.value) }
        )
    }

    // MARK: - 設定

    /// 設定の画面と同じ言葉で並べる（タブの順・画面の上からの順）。画面の言語によらず、訳す前の日本語で送る（Pin シリーズの決まり 16 の節）
    private static func settings(defaults store: UserDefaults = .standard) -> [FeedbackContext.Setting] {
        let trigger = TriggerSettings(defaults: store)
        let behavior = ShelfBehaviorSettings(defaults: store)
        let onOff = FeedbackContext.onOff

        // 画面に出す言葉の取り出し方を 1 回だけ書き、いまの値と初期値の両方に使う
        func fromTrigger(_ name: String, always: Bool = false, _ text: (TriggerSettings) -> String) -> FeedbackContext.Setting {
            .init(name: name, value: text(trigger), initial: text(.defaults), always: always)
        }
        func fromBehavior(_ name: String, _ text: (ShelfBehaviorSettings) -> String) -> FeedbackContext.Setting {
            .init(name: name, value: text(behavior), initial: text(.defaults))
        }

        return [
            // 出し方（2 つのスイッチは、いつも送る）
            fromTrigger("出し方：ドラッグを始めたら、画面の端に棚を出す", always: true) { onOff($0.triggerMode.usesEdge) },
            fromTrigger("出し方：ドラッグ中にマウスを振ったら、棚を出す", always: true) { onOff($0.triggerMode.usesShake) },
            fromTrigger("出し方：出す端") { $0.edgePreference.title.key },
            fromTrigger("出し方：出すとき") { $0.edgeRevealTiming.title.key },
            fromTrigger("出し方：出す高さ") { $0.edgeVerticalPosition.title.key },
            fromTrigger("出し方：感度") { $0.shakeSensitivity.title.key },
            fromTrigger("出し方：ドラッグ中に押すキー") { $0.triggerModifier.title.key },
            // 一般
            .init(name: "一般：言語",
                  value: AppLanguageSetting(defaults: store, domain: Bundle.main.bundleIdentifier ?? "").value.title.key,
                  initial: AppLanguage.automatic.title.key),
            fromBehavior("一般：入れる棚") { $0.inboxDestination.title.key },
            fromBehavior("一般：クリップボードから棚へ") { $0.clipboardShortcut.title.key },
            // 棚
            fromBehavior("棚：縁をつかんで変えた大きさを、標準にする") { onOff($0.remembersResizedSize) },
            fromBehavior("棚：画面の端まで運んだら、自動でしまう") { onOff($0.docksWhenDraggedToEdge) },
            // 画面では「開いたままにする」と、保存している値（たたむ）の逆で出している
            fromBehavior("棚：新しい棚は、画面の端で開いたままにする") { onOff(!$0.foldsNewShelves) },
            fromBehavior("棚：画面の端の棚が空になったら、閉じる") { onOff($0.closesEmptyDockedShelves) },
            fromBehavior("棚：浮いた棚が空になったら、閉じる") { onOff($0.closesEmptyFloatingShelves) },
            // 中身
            fromBehavior("中身：一緒に置いた複数のものを、スタックにまとめる") { onOff($0.stackMultipleDrops) },
            fromBehavior("中身：コピーで取り出したものも、棚から外す") { onOff($0.removesCopiedItems) },
            // 除外するアプリ（アプリの名前は送らず、件数だけ）
            fromBehavior("除外するアプリ：自動では出さないアプリ") { ignoredCount($0.ignoredBundleIDs.count) },
        ]
    }

    private static func ignoredCount(_ count: Int) -> String {
        count == 0 ? "なし" : FeedbackContext.count(count)
    }

    // MARK: - 使っている様子

    private static func usage(shelves: [ShelfController]) -> [FeedbackContext.Row] {
        let shown = shelves.filter { !$0.isHidden }
        let items = shelves.reduce(0) { $0 + $1.model.items.count }
        return [
            FeedbackContext.Row(name: "画面の数", value: FeedbackContext.count(NSScreen.screens.count, unit: "枚")),
            FeedbackContext.Row(name: "macOS：視差効果を減らす",
                                value: FeedbackContext.onOff(NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)),
            FeedbackContext.Row(name: "棚の数", value: "出している \(shown.count) 個・隠している \(shelves.count - shown.count) 個"),
            FeedbackContext.Row(name: "棚の中身の数（合計）", value: FeedbackContext.count(items)),
        ]
    }
}
