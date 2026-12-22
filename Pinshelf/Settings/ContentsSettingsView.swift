import PinshelfCore
import SwiftUI

/// 「中身」のタブ: 取り出したとき・置いたときのふるまいと、棚のキー操作の一覧
struct ContentsSettingsView: View {
    @AppStorage(ShelfBehaviorSettings.Key.removesCopiedItems)
    private var removesCopiedItems = ShelfBehaviorSettings.defaults.removesCopiedItems
    @AppStorage(ShelfBehaviorSettings.Key.stackMultipleDrops)
    private var stackMultipleDrops = ShelfBehaviorSettings.defaults.stackMultipleDrops

    var body: some View {
        SettingsPane {
            Section {
                Toggle(isOn: $stackMultipleDrops) {
                    SettingTitle(
                        "一緒に置いた複数のものをスタックにまとめる",
                        info: "スタックは 1 つのまとまりとして並び、まとめて取り出せます。棚の上で右クリックして分けたり、あとからまとめたりできます。"
                    )
                }
                Toggle(isOn: $removesCopiedItems) {
                    SettingTitle(
                        "コピーで取り出したものも棚から外す",
                        info: "オフのときは、コピーで取り出したものを棚に残します。移動で取り出したもの（元の場所からなくなったもの）は、この設定にかかわらず棚から外れます。ロックしたもの（右クリックまたは ⌘L）は、オン・オフにかかわらず棚に残ります。"
                    )
                }
            } header: {
                Text("置く・取り出す")
            }

            Section("棚のキー操作") {
                KeyHintRow(action: "Quick Look で見る", keys: "スペース・⌘Y")
                KeyHintRow(action: "開く", keys: "ダブルクリック・⌘O")
                KeyHintRow(action: "すべて選ぶ", verbatimKeys: "⌘A")
                KeyHintRow(action: "クリップボードから貼り付ける", verbatimKeys: "⌘V")
                KeyHintRow(action: "ロックする・外す", verbatimKeys: "⌘L")
                KeyHintRow(action: "選んだものを棚から外す", keys: "delete")
                KeyHintRow(action: "外したものを戻す", verbatimKeys: "⌘Z")
                KeyHintRow(action: "コピーで取り出す", keys: "⌥ を押しながらドラッグ")
            }
        }
    }
}
