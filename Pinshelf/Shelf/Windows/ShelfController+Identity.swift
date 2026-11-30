import AppKit
import PinshelfCore
import SwiftUI

/// 名前・色・お気に入りと、保存の形式
extension ShelfController {
    // MARK: - 名前・色・お気に入り

    /// 名前・メモを入力し始める（見出し・見出しの下で直接入力する）
    func beginEditing(_ entry: ShelfState.TextEntry) {
        if state.isFolded {
            unfold(waitForEntry: true)
        }
        state.editing = entry
        // 文字を打てるよう、棚をキーウィンドウにする（前面のアプリは変えない）
        panel.makeKey()
    }

    func rename(to name: String) {
        state.name = ShelfNaming.normalized(name)
        state.editing = nil
        onStateChange?()
    }

    func setColor(_ color: ShelfColor) {
        state.color = color
        onStateChange?()
    }

    /// お気に入りにする・外す（名前のない棚をお気に入りにしたら、仮の名前を付ける）
    func setFavorite(_ isFavorite: Bool) {
        guard state.isFavorite != isFavorite else { return }
        state.isFavorite = isFavorite
        if isFavorite, state.name == nil {
            state.name = defaultNameProvider?()
        }
        onStateChange?()
    }

    func toggleFavorite() {
        setFavorite(!state.isFavorite)
    }

    /// 一覧・知らせに出す名前（なければ件数）
    var title: String {
        state.name ?? model.countLabel
    }

    // MARK: - メモ

    /// メモを決める（空なら消す）
    func setNote(_ note: String) {
        state.note = ShelfNaming.normalized(note)
        state.editing = nil
        onStateChange?()
    }

    // MARK: - 期限

    /// 期限を決める・なくす（nil でなくす）
    func setExpiry(_ option: ShelfExpiryOption?) {
        state.expiry = option.map { ShelfExpiry(option: $0) }
        onStateChange?()
    }

    /// 期限が来ていれば、ロックしていないものを外し、期限をなくす
    /// - Returns: 外したもの（外す前の棚の形。最近閉じた棚に入れるため）。期限が来ていなければ nil
    func expireIfNeeded(at date: Date = .now) -> StoredShelfWindow? {
        guard let expiry = state.expiry, expiry.isExpired(at: date) else { return nil }
        state.expiry = nil
        let ids = model.shelf.idsRemovedOnExpiry
        guard !ids.isEmpty else {
            // 外すものがない（すべてロックしている）: 期限がなくなったことだけ保存する
            onStateChange?()
            return nil
        }
        var removed = archive()
        removed.shelf.items.removeAll { !ids.contains($0.id) }
        // 外したものは ⌘Z で戻せる（棚を閉じるまで）。中身が変わったので、期限をなくしたことも一緒に保存される
        model.removeItems(withIDs: ids)
        return removed
    }

    /// 保存しておいた名前・色・お気に入り・メモ・期限を戻す
    func applyIdentity(from stored: StoredShelfWindow) {
        state.name = stored.name
        state.color = stored.color
        state.isFavorite = stored.isFavorite
        state.note = stored.note
        state.expiry = stored.expiry
    }

    // MARK: - 保存

    /// 保存の形式にする（しまっているときは、戻したときの枠と、しまった端・高さ）
    func archive() -> StoredShelfWindow {
        var stored: StoredShelfWindow
        switch state.placement {
        case .floating:
            // 出す・消すアニメーションの途中でも、落ち着いたときの枠を残す
            stored = StoredShelfWindow(id: id, frame: moveTracker.restingFrame, shelf: model.archive())
        case .docked(let edge):
            let visible = dockScreen?.visibleFrame ?? panel.screen?.visibleFrame ?? panel.frame
            let frame = DockLayout.undockedFrame(edge: edge, centerY: dockCenterY, size: state.floatingSize, in: visible)
            stored = StoredShelfWindow(id: id, frame: frame, shelf: model.archive(), dockedEdge: edge, dockedCenterY: Double(dockCenterY))
        }
        stored.name = state.name
        stored.color = state.color
        stored.isFavorite = state.isFavorite
        stored.isHidden = isHidden
        stored.isEdgeShelf = state.isEdgeShelf
        stored.dockedSize = state.dockedSize
        stored.keepsOpen = state.keepsOpen
        stored.note = state.note
        stored.expiry = state.expiry
        return stored
    }
}
