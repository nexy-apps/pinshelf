import PinshelfCore
import SwiftUI

// MARK: - 設定の表示名
//
// 画面には、いまの言語に訳した言葉を出す。不具合・改善の依頼の報告には、訳す前の日本語を使う（SettingsOption の reportName）

/// 訳さずにそのまま出す記号・言語名などを LocalizedStringResource に包む（翻訳表へ書き出さないため）
private func verbatimResource(_ text: String) -> LocalizedStringResource {
    LocalizedStringResource(stringLiteral: text)
}

extension InboxDestination {
    var title: LocalizedStringResource {
        switch self {
        case .newShelf: "新しい棚"
        case .edgeShelf: "画面の端の棚"
        }
    }

    var explanation: LocalizedStringResource {
        switch self {
        case .newShelf: "新しい棚を開いて入れます（メニューバーから入れたときはアイコンのすぐ下に、ショートカットのときはポインタの位置に開きます）。"
        case .edgeShelf: "画面の端の棚に入れ、入ったことが分かるように少しの間だけ開きます（画面の端に棚がなければ、新しく出します）。"
        }
    }
}

extension EdgePreference {
    var title: LocalizedStringResource {
        switch self {
        case .nearest: "ポインタに近いほう"
        case .left: "左端"
        case .right: "右端"
        }
    }
}

extension EdgeRevealTiming {
    var title: LocalizedStringResource {
        switch self {
        case .onDragStart: "ドラッグを始めたとき"
        case .onApproach: "画面の端に近づいたとき"
        }
    }
}

extension EdgeVerticalPosition {
    var title: LocalizedStringResource {
        switch self {
        case .top: "上"
        case .middle: "中央"
        case .bottom: "下"
        case .cursor: "ポインタの高さ"
        }
    }

    var explanation: LocalizedStringResource? {
        switch self {
        case .top, .middle, .bottom: nil
        case .cursor: "新しく帯を出したドラッグ中は、ポインタの高さに合わせて帯が動き、画面の端に近づくとその高さで開きます（開いたあとは動きません）。"
        }
    }
}

extension TriggerModifier {
    var title: LocalizedStringResource {
        switch self {
        case .none: "使わない"
        case .shift: verbatimResource("⇧ Shift")
        case .control: verbatimResource("⌃ Control")
        case .command: verbatimResource("⌘ Command")
        }
    }

    var explanation: LocalizedStringResource? {
        switch self {
        case .none:
            nil
        case .shift, .control:
            "ドラッグ中にこのキーだけを押すと、ポインタの位置に棚が出ます。振らなくても出せます（マウスを振って出す設定がオフのときや、除外するアプリを使っているときも有効です）。"
        case .command:
            "ドラッグ中に ⌘ だけを押すと、ポインタの位置に棚が出ます。⌘ は Finder で移動操作にも使われるキーなので、ドロップするときに押したままだと移動になります。⇧ か ⌃ がおすすめです。"
        }
    }
}

extension ShakeSensitivity {
    var title: LocalizedStringResource {
        switch self {
        case .light: "軽く"
        case .normal: "ふつう"
        case .firm: "しっかり"
        }
    }

    var explanation: LocalizedStringResource {
        switch self {
        case .light: "小さく素早く 2〜3 回振るだけで出ます。"
        case .normal: "はっきり 3〜4 回振ると出ます。"
        case .firm: "大きく 4〜5 回振ったときだけ出ます。うっかり出るのを防ぎたいときにおすすめです。"
        }
    }
}

extension ClipboardShortcut {
    var title: LocalizedStringResource {
        switch self {
        case .off: "使わない"
        // キーの記号は訳さない
        default: verbatimResource(symbol)
        }
    }

    var explanation: LocalizedStringResource {
        switch self {
        case .off: "ショートカットは使いません（メニューバーや、棚の上での ⌘V からは入れられます）。"
        default: "\(symbol) で、コピーしたファイル・画像・テキスト・リンクを棚に入れます。画像はファイルとして入ります。"
        }
    }
}

extension AppLanguage {
    var title: LocalizedStringResource {
        switch self {
        case .automatic: "自動"
        // 言語の名前は、その言語のまま出す（どちらの画面でも同じ）
        case .japanese: verbatimResource("日本語")
        case .english: verbatimResource("English")
        }
    }
}

// MARK: - 選択肢として並べる

extension InboxDestination: SettingsOption {}
extension EdgePreference: SettingsOption {}
extension EdgeRevealTiming: SettingsOption {}
extension EdgeVerticalPosition: SettingsOption {}
extension TriggerModifier: SettingsOption {}
extension ShakeSensitivity: SettingsOption {}
extension ClipboardShortcut: SettingsOption {}
extension AppLanguage: SettingsOption {}
