import AppKit
import PinshelfCore

/// ドラッグに合わせて棚を出す（画面端の棚・振る・修飾キー・しまった棚）
extension AppCoordinator {
    // MARK: - ドラッグ

    func dragBegan(at location: CGPoint, startedIn window: NSWindow?) {
        settings = TriggerSettings(defaults: .standard)
        dragEndCloseTask?.cancel()
        dragEndCloseTask = nil
        shelfOpenedInThisDrag = nil

        // 修飾キーで出すのは利用者がはっきり選んだ操作なので、自動では出さないアプリの中でも使える
        modifierDetector = ModifierTriggerDetector(
            trigger: settings.triggerModifier,
            initial: ModifierKeys(NSEvent.modifierFlags)
        )

        // 自動では出さないアプリでドラッグを始めたときは、画面端の棚もシェイクも使わない
        let behavior = ShelfBehaviorSettings(defaults: .standard)
        guard TriggerPolicy.allowsAutomaticShelf(
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            startedInPinshelf: window != nil,
            ignored: behavior.ignoredBundleIDs
        ) else {
            isShakeArmed = false
            isEdgeShelfArmed = false
            return
        }

        isShakeArmed = settings.triggerMode.usesShake
        if isShakeArmed {
            shakeDetector = ShakeDetector(configuration: .preset(settings.shakeSensitivity))
        }

        // 画面端の棚から取り出すドラッグでは、画面端の棚そのものは出し入れしない。
        // 浮いた棚から始まったドラッグでは出す（画面端の棚へ移せるように）
        let startedInEdgeShelf = window != nil && window === edgeDriver.shelf?.panel
        isEdgeShelfArmed = settings.triggerMode.usesEdge && !startedInEdgeShelf
        if isEdgeShelfArmed {
            edgeDriver.dragBegan(at: location, settings: settings)
        }
    }

    func dragMoved(to location: CGPoint, at time: TimeInterval) {
        if isEdgeShelfArmed {
            edgeDriver.dragMoved(to: location)
        }
        // 画面の端の棚は、帯に近づけたら開く（ドラッグで出た棚も同じ。隠している棚は除く）
        for shelf in shelvesFollowingDrag {
            shelf.dragMoved(to: location)
        }

        // 振る・修飾キーを押すと、カーソルの位置に棚を出す（1 回のドラッグで 1 つまで）
        guard shelfOpenedInThisDrag == nil else { return }
        let shaken = isShakeArmed && shakeDetector.addSample(x: location.x, y: location.y, at: time)
        let keyPressed = modifierDetector.update(ModifierKeys(NSEvent.modifierFlags))
        if shaken || keyPressed {
            isShakeArmed = false
            shelfOpenedInThisDrag = openShelf(centeredAt: location)
        }
    }

    func dragEnded() {
        for shelf in shelvesFollowingDrag {
            shelf.dragEnded()
        }
        if isEdgeShelfArmed {
            edgeDriver.dragEnded()
            isEdgeShelfArmed = false
        }
        isShakeArmed = false

        // ドロップの読み込みが終わるのを待ってから、空のままの棚を閉じる
        let openedShelf = shelfOpenedInThisDrag
        shelfOpenedInThisDrag = nil
        guard let openedShelf else { return }
        dragEndCloseTask?.cancel()
        dragEndCloseTask = Task { [weak self, weak openedShelf] in
            try? await Task.sleep(for: .milliseconds(400))
            // 重いドロップの読み込み中なら、終わるまで少し待つ
            for _ in 0..<10 {
                guard !Task.isCancelled, let openedShelf else { return }
                if openedShelf.model.isSettled { break }
                try? await Task.sleep(for: .milliseconds(200))
            }
            guard !Task.isCancelled, let self, let openedShelf else { return }
            if openedShelf.model.isEmpty,
               openedShelf.model.isSettled,
               !openedShelf.state.isFavorite,
               openedShelf.state.editing == nil,
               !openedShelf.panel.frame.contains(NSEvent.mouseLocation) {
                openedShelf.close()
            }
            self.dragEndCloseTask = nil
        }
    }

    /// ドラッグに合わせて自分で出し入れする棚（隠している棚は除く）
    private var shelvesFollowingDrag: [ShelfController] {
        shelves.filter { !$0.isHidden }
    }
}

extension ModifierKeys {
    /// AppKit の修飾キーから作る
    init(_ flags: NSEvent.ModifierFlags) {
        var keys: ModifierKeys = []
        if flags.contains(.shift) { keys.insert(.shift) }
        if flags.contains(.control) { keys.insert(.control) }
        if flags.contains(.option) { keys.insert(.option) }
        if flags.contains(.command) { keys.insert(.command) }
        self = keys
    }
}
