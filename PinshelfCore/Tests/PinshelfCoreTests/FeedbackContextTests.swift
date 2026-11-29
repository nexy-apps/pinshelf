import Testing
@testable import PinshelfCore

@Suite("不具合の報告・改善の依頼に自動で付ける情報")
struct FeedbackContextTests {
    typealias Setting = FeedbackContext.Setting
    typealias Row = FeedbackContext.Row

    @Test("いつも送る設定は、初期値のままでも値をそのまま送る")
    func alwaysSettingIsSentAsIs() {
        let rows = FeedbackContext.rows(
            settings: [Setting(name: "出し方：画面の端に出す", value: "オン", initial: "オン", always: true)],
            usage: []
        )
        #expect(rows == [Row(name: "出し方：画面の端に出す", value: "オン")])
    }

    @Test("ほかの設定は、初期値のままなら送らない")
    func unchangedSettingIsSkipped() {
        let rows = FeedbackContext.rows(
            settings: [Setting(name: "出し方：感度", value: "軽く", initial: "軽く")],
            usage: []
        )
        #expect(rows.isEmpty)
    }

    @Test("初期値から変えた設定は、初期値を添えて送る")
    func changedSettingShowsInitial() {
        let rows = FeedbackContext.rows(
            settings: [Setting(name: "出し方：感度", value: "しっかり", initial: "軽く")],
            usage: []
        )
        #expect(rows == [Row(name: "出し方：感度", value: "しっかり（初期値：軽く）")])
    }

    @Test("並びは、いつも送る設定 → 使っている様子 → 変えた設定の順")
    func order() {
        let rows = FeedbackContext.rows(
            settings: [
                Setting(name: "変えた設定", value: "B", initial: "A"),
                Setting(name: "いつもの設定", value: "オフ", initial: "オン", always: true),
                Setting(name: "変えていない設定", value: "A", initial: "A"),
            ],
            usage: [Row(name: "画面の数", value: "2 枚")]
        )
        #expect(rows.map(\.name) == ["いつもの設定", "画面の数", "変えた設定"])
        // いつも送る設定は、初期値と違っても初期値を添えない
        #expect(rows.first?.value == "オフ")
    }

    @Test("値の言葉")
    func valueWords() {
        #expect(FeedbackContext.onOff(true) == "オン")
        #expect(FeedbackContext.onOff(false) == "オフ")
        #expect(FeedbackContext.count(3) == "3 個")
        #expect(FeedbackContext.count(2, unit: "枚") == "2 枚")
    }
}
