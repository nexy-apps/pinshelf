import SwiftUI

/// 設定のタブの共通の見た目
struct SettingsPane<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Form {
            content
        }
        .formStyle(.grouped)
        // タブを切り替えても横幅が変わらないよう、どのタブも同じ幅にする（高さは中身に合わせる）
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// 項目の下に添える小さな説明
struct SettingsNote: View {
    let text: LocalizedStringResource

    init(_ text: LocalizedStringResource) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// 項目名と、その横の ⓘ（押すと説明が出る）。長い説明を並べず、画面を短く保つ
struct SettingTitle: View {
    let title: LocalizedStringResource
    let info: LocalizedStringResource?

    init(_ title: LocalizedStringResource, info: LocalizedStringResource? = nil) {
        self.title = title
        self.info = info
    }

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
            if let info {
                InfoButton(info)
            }
        }
    }
}

/// 押すと説明を吹き出しで出す ⓘ のボタン
private struct InfoButton: View {
    let text: LocalizedStringResource
    @State private var isShown = false

    init(_ text: LocalizedStringResource) {
        self.text = text
    }

    var body: some View {
        Button {
            isShown.toggle()
        } label: {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.borderless)
        .help("説明を見る")
        .accessibilityLabel("説明を見る")
        .popover(isPresented: $isShown, arrowEdge: .bottom) {
            Text(text)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 300, alignment: .leading)
                .padding(14)
        }
    }
}

/// 設定の選択肢（名前を持ち、すべての値を並べられる）
protocol SettingsOption: CaseIterable, Hashable {
    var title: LocalizedStringResource { get }
}

extension SettingsOption {
    /// 不具合・改善の依頼の報告に送る名前。画面の言語によらず、訳す前の日本語（String Catalog のキー）にする
    /// （報告の中身は日本語のまま。Pin シリーズの決まり 16 の節）
    var reportName: String { title.key }
}

/// 選択肢をすべて並べた Picker
struct OptionPicker<Option: SettingsOption>: View where Option.AllCases: RandomAccessCollection {
    let title: LocalizedStringResource
    let info: LocalizedStringResource?
    @Binding var selection: Option

    init(_ title: LocalizedStringResource, info: LocalizedStringResource? = nil, selection: Binding<Option>) {
        self.title = title
        self.info = info
        _selection = selection
    }

    var body: some View {
        Picker(selection: $selection) {
            ForEach(Array(Option.allCases), id: \.self) { option in
                Text(option.title).tag(option)
            }
        } label: {
            SettingTitle(title, info: info)
        }
    }
}

/// キー操作の一覧の 1 行
struct KeyHintRow: View {
    private let action: LocalizedStringResource
    private let keysText: Text

    init(action: LocalizedStringResource, keys: LocalizedStringResource) {
        self.action = action
        self.keysText = Text(keys)
    }

    init(action: LocalizedStringResource, verbatimKeys: String) {
        self.action = action
        self.keysText = Text(verbatim: verbatimKeys)
    }

    var body: some View {
        LabeledContent {
            keysText
                .foregroundStyle(.secondary)
        } label: {
            Text(action)
        }
    }
}

extension Binding where Value == Bool {
    /// オンとオフを逆にしたつなぎ方（保存している値と、画面のスイッチの向きが逆の設定に使う）
    var negated: Binding<Bool> {
        Binding(get: { !wrappedValue }, set: { wrappedValue = !$0 })
    }
}
