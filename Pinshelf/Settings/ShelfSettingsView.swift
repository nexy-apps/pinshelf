import PinshelfCore
import SwiftUI

/// 「棚」のタブ: 新しく開く棚の大きさ・画面の端にしまう動き・空になった棚
struct ShelfSettingsView: View {
    @AppStorage(ShelfBehaviorSettings.Key.remembersResizedSize)
    private var remembersResizedSize = ShelfBehaviorSettings.defaults.remembersResizedSize
    @AppStorage(ShelfBehaviorSettings.Key.docksWhenDraggedToEdge)
    private var docksWhenDraggedToEdge = ShelfBehaviorSettings.defaults.docksWhenDraggedToEdge
    @AppStorage(ShelfBehaviorSettings.Key.foldsNewShelves)
    private var foldsNewShelves = ShelfBehaviorSettings.defaults.foldsNewShelves
    @AppStorage(ShelfBehaviorSettings.Key.closesEmptyDockedShelves)
    private var closesEmptyDockedShelves = ShelfBehaviorSettings.defaults.closesEmptyDockedShelves
    @AppStorage(ShelfBehaviorSettings.Key.closesEmptyFloatingShelves)
    private var closesEmptyFloatingShelves = ShelfBehaviorSettings.defaults.closesEmptyFloatingShelves

    var body: some View {
        SettingsPane {
            Section {
                ShelfSizeEditor(
                    "画面の端にあるとき",
                    kind: .docked,
                    info: "画面の端の棚を開いたときの大きさです。浮いた棚を画面の端にしまうと、この大きさになります。"
                )
                ShelfSizeEditor(
                    "浮いているとき",
                    kind: .floating,
                    info: "浮いた棚（振って出す棚や、キー・メニューで開く棚）の大きさです。画面の端の棚を浮かせると、この大きさになります。"
                )
                Toggle(isOn: $remembersResizedSize) {
                    SettingTitle(
                        "縁をドラッグして変えた大きさを標準にする",
                        info: "オンにすると、棚の縁をドラッグして大きさを変えたとき、その状態（画面の端にあるとき・浮いているとき）の標準の大きさも更新されます。オフにすると、変えた棚だけに反映されます。棚の … メニューの「この大きさを標準にする」からも設定できます。"
                    )
                }
                HStack {
                    Spacer()
                    Button("初期値に戻す") {
                        for kind in ShelfSizing.Kind.allCases {
                            ShelfSizing.resetRemembered(kind, defaults: .standard)
                        }
                    }
                }
            } header: {
                Text("棚の大きさ（標準）")
            } footer: {
                SettingsNote("新しく開く棚の大きさです。画面の端にあるときと浮いているときで別々の大きさを覚えておき、しまったり浮かせたりすると、それぞれの大きさに切り替わります。幅 \(Int(ShelfSizing.minimumSize.width))〜\(Int(ShelfSizing.maximumSize.width))、高さ \(Int(ShelfSizing.minimumSize.height))〜\(Int(ShelfSizing.maximumSize.height)) pt。開いている棚の大きさは、棚の縁をドラッグして変えられます。")
            }

            Section {
                Toggle(isOn: $docksWhenDraggedToEdge) {
                    SettingTitle(
                        "画面の端までドラッグしたら自動でしまう",
                        info: "浮いた棚の見出しを画面の左右の端までドラッグして離したときの動きです。オフにすると、端にはしまわず、浮いた棚のまま画面内に収めます。オフでも、見出しのしまうボタンや見出しのダブルクリック、… メニューからしまえます。"
                    )
                }
                Toggle(isOn: $foldsNewShelves.negated) {
                    SettingTitle(
                        "画面の端の新しい棚は開いたままにする",
                        info: "画面の端の棚を細い帯にたたまず開いたままにするかどうかは、棚ごとに見出しのピンで切り替えられます。ここでは、新しく出す棚のピンの初期状態を決めます。オンなら開いたまま（ドラッグで出る棚も最初から開いて出ます）、オフならドラッグ中やポインタを帯の近くに持ってきたときに開き、離れるとすぐにたたまれます。すでに出ている棚には影響しません。"
                    )
                }
            } header: {
                Text("画面の端での動き")
            } footer: {
                SettingsNote("棚の … メニューの「すべての棚」からも切り替えられます。")
            }

            Section {
                Toggle(isOn: $closesEmptyDockedShelves) {
                    SettingTitle(
                        "画面の端の棚が空になったら閉じる",
                        info: "中身を取り出したり外したりして空になったら、画面の端の棚を閉じます。見出しのピンで開いたままにしている棚も閉じます。オフにすると、空の帯（開いたままの棚は、空の棚）のまま残します。"
                    )
                }
                Toggle(isOn: $closesEmptyFloatingShelves) {
                    SettingTitle(
                        "浮いた棚が空になったら閉じる",
                        info: "中身を取り出したり外したりして空になったら、浮いた棚（振って出す棚や、キー・メニューで開く棚）を閉じます。オフにすると、空の棚のまま残します。"
                    )
                }
            } header: {
                Text("空になった棚")
            } footer: {
                SettingsNote("ポインタが棚の上にある間は閉じず、離れたときに閉じます（その間は ⌘Z で戻せます）。お気に入りの棚は、空になっても閉じずに残ります。ドラッグで出た棚に何も置かなかったときは、この設定にかかわらず閉じます。")
            }
        }
    }
}

/// 標準の大きさ（幅 × 高さ）を変える欄
private struct ShelfSizeEditor: View {
    let title: LocalizedStringResource
    let info: LocalizedStringResource?
    @AppStorage private var width: Double
    @AppStorage private var height: Double

    init(_ title: LocalizedStringResource, kind: ShelfSizing.Kind, info: LocalizedStringResource? = nil) {
        self.title = title
        self.info = info
        _width = AppStorage(wrappedValue: Double(ShelfSizing.defaultSize(for: kind).width), ShelfSizing.widthKey(for: kind))
        _height = AppStorage(wrappedValue: Double(ShelfSizing.defaultSize(for: kind).height), ShelfSizing.heightKey(for: kind))
    }

    var body: some View {
        LabeledContent {
            HStack(spacing: 6) {
                dimensionField("幅", value: $width, range: Double(ShelfSizing.minimumSize.width)...Double(ShelfSizing.maximumSize.width))
                Text(verbatim: "×")
                    .foregroundStyle(.secondary)
                dimensionField("高さ", value: $height, range: Double(ShelfSizing.minimumSize.height)...Double(ShelfSizing.maximumSize.height))
                Text(verbatim: "pt")
                    .foregroundStyle(.secondary)
            }
        } label: {
            SettingTitle(title, info: info)
        }
    }

    /// 数字の欄と、10 ずつ増やす・減らすボタン
    private func dimensionField(_ title: LocalizedStringResource, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        let label = String(localized: title)
        // 範囲の外の値を入れたら、範囲に収める
        let clamped = Binding<Double>(
            get: { min(max(value.wrappedValue, range.lowerBound), range.upperBound) },
            set: { value.wrappedValue = min(max($0.rounded(), range.lowerBound), range.upperBound) }
        )
        return HStack(spacing: 2) {
            TextField(label, value: clamped, format: .number.grouping(.never))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(width: 52)
            Stepper(label, value: clamped, in: range, step: 10)
                .labelsHidden()
        }
        .help(label)
    }
}
