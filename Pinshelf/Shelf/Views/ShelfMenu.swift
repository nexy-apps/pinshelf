import PinshelfCore
import SwiftUI

/// 棚の見出しの … ボタンと、見出しの右クリックのメニュー
///
/// この棚のこと → 大きさ → すべての棚に効く設定 → 窓の操作、の順に並べ、まとまりごとに区切り線を入れる。
/// サブメニューにするのは、選ぶものが多い「色」と「自動で片付ける」だけ（ほかは開いてすぐ見えるように）。
struct ShelfMenu: View {
    let state: ShelfState
    let actions: ShelfActions
    // すべての棚に効く設定（設定画面の「棚」タブと同じもの）
    @AppStorage(ShelfBehaviorSettings.Key.docksWhenDraggedToEdge)
    private var docksWhenDraggedToEdge = ShelfBehaviorSettings.defaults.docksWhenDraggedToEdge
    @AppStorage(ShelfBehaviorSettings.Key.foldsNewShelves)
    private var foldsNewShelves = ShelfBehaviorSettings.defaults.foldsNewShelves

    var body: some View {
        // この棚のこと
        Button("名前を変える…", action: actions.beginRename)
        Picker("色", selection: Binding(get: { state.color }, set: actions.setColor)) {
            ForEach(ShelfColor.allCases, id: \.self) { color in
                Label {
                    Text(color.title)
                } icon: {
                    Image(nsImage: color.menuImage)
                }
                .tag(color)
            }
        }
        Toggle("お気に入り（閉じても残す）", isOn: Binding(get: { state.isFavorite }, set: { _ in actions.toggleFavorite() }))
        // ひとことメモ（見出しの下に出す）
        Button(state.note == nil ? "メモを書く…" : "メモを編集…", action: actions.beginEditNote)
        if state.note != nil {
            Button("メモを消す") { actions.commitNote("") }
        }
        // 自動で片付ける（時間が来たら、ロックしていないものを外す。コードでは「期限」と呼ぶ）
        Picker("自動で片付ける", selection: Binding(get: { state.expiry?.option }, set: actions.setExpiry)) {
            Text("しない").tag(ShelfExpiryOption?.none)
            ForEach(ShelfExpiryOption.allCases, id: \.self) { option in
                Text(option.title).tag(ShelfExpiryOption?.some(option))
            }
        }
        // 画面の端にある棚だけ（見出しのピンと同じ）
        if state.isDocked {
            Toggle("画面の端で開いたままにする", isOn: Binding(get: { state.keepsOpen }, set: { _ in actions.toggleKeepsOpen() }))
        }

        Divider()

        // 大きさ（今の置き方の標準が対象。画面の端にあれば画面の端の、浮いていれば浮いているときの標準）
        Section(state.isDocked ? "大きさ（画面の端にあるとき）" : "大きさ（浮いているとき）") {
            Button("この大きさを標準にする", action: actions.makeSizeDefault)
            Button("標準の大きさに戻す", action: actions.resetSize)
        }

        Divider()

        // すべての棚に効く設定
        Section("すべての棚") {
            Toggle("画面の端までドラッグしたら自動でしまう", isOn: $docksWhenDraggedToEdge)
            Toggle("画面の端の新しい棚は開いたままにする", isOn: Binding(get: { !foldsNewShelves }, set: { foldsNewShelves = !$0 }))
            Button("設定を開く…", action: actions.openSettings)
        }

        Divider()

        // 棚の窓の操作
        Button(state.isDocked ? "浮かせる" : "画面の端にしまう", action: actions.toggleDock)
        Button(state.isFavorite ? "隠す" : "閉じる", action: actions.close)
    }
}

extension ShelfExpiryOption {
    /// 棚の … メニューの「自動で片付ける」に出す名前
    var title: LocalizedStringResource {
        switch self {
        case .today: "今日の終わり（24 時）"
        case .threeDays: "3 日後"
        case .oneWeek: "1 週間後"
        }
    }
}
