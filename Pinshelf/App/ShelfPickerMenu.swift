import AppKit
import os
import PinshelfCore

/// 入れる棚を選ぶメニュー（サービスのメニューの「Pinshelf の棚に入れる…」から、カーソルの位置に出す）
///
/// 今ある棚（隠しているお気に入りの棚も）を並べ、いちばん下に「新しい棚に入れる」を置く。
/// Pinshelf はメニューバーだけのアプリで、サービスを選んだときは前面にいない。前面にいないアプリのメニューは、出てもすぐ閉じることがあるので、
/// 出している間だけ Pinshelf を前面にし、閉じたら元のアプリに戻す。
@MainActor
final class ShelfPickerMenu: NSObject {
    private static let logger = Logger(pinshelf: "services")

    /// メニューに並べる棚
    struct Entry {
        let id: UUID
        let title: String
        let color: ShelfColor
        let count: Int
        /// 隠しているお気に入りの棚か
        let isHidden: Bool
    }

    /// 選んだもの
    enum Choice {
        case shelf(UUID)
        case newShelf
    }

    private var onChoose: ((Choice) -> Void)?

    /// カーソルの位置にメニューを出す（選ばずに閉じたら、何もしない）
    func popUp(_ entries: [Entry], at point: CGPoint, onChoose: @escaping (Choice) -> Void) {
        self.onChoose = onChoose
        let menu = NSMenu()
        menu.addItem(.sectionHeader(title: String(localized: "入れる棚")))
        for entry in entries {
            let item = NSMenuItem(title: entry.title, action: #selector(choose(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = entry.id
            item.image = entry.color.menuImage
            let count = String(localized: "\(entry.count) 個")
            item.subtitle = entry.isHidden ? String(localized: "\(count)・閉じている") : count
            menu.addItem(item)
        }
        menu.addItem(.separator())
        let newShelf = NSMenuItem(title: String(localized: "新しい棚に入れる"), action: #selector(choose(_:)), keyEquivalent: "")
        newShelf.target = self
        newShelf.image = NSImage(systemSymbolName: "plus.rectangle.on.rectangle", accessibilityDescription: nil)
        menu.addItem(newShelf)

        // 出している間だけ前面にする（閉じたら、前に前面だったアプリに戻す）
        let previous = NSWorkspace.shared.frontmostApplication
        NSApp.activate()
        let selected = menu.popUp(positioning: nil, at: point, in: nil)
        if let previous, previous != NSRunningApplication.current {
            previous.activate()
        }
        Self.logger.notice("入れる棚を選ぶメニュー: 棚 \(entries.count, privacy: .public) 個、選んだか: \(selected, privacy: .public)")
    }

    /// 項目を選んだ（選んだ棚に入れる。棚を出すのに前面である必要はないので、元のアプリに戻すのを待たない）
    @objc private func choose(_ sender: NSMenuItem) {
        let choice: Choice = (sender.representedObject as? UUID).map(Choice.shelf) ?? .newShelf
        Self.logger.notice("入れる棚を選びました: \(String(describing: choice), privacy: .public)")
        onChoose?(choice)
        onChoose = nil
    }
}
