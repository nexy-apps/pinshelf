import PinshelfCore
import SwiftUI
import UniformTypeIdentifiers

/// 「除外するアプリ」のタブ: ドラッグを始めても、棚を自動では出さないアプリ
struct IgnoredAppsSettingsView: View {
    @State private var bundleIDs = ShelfBehaviorSettings(defaults: .standard).ignoredBundleIDs

    var body: some View {
        SettingsPane {
            Section {
                if bundleIDs.isEmpty {
                    Text("まだありません")
                        .foregroundStyle(.secondary)
                }
                ForEach(bundleIDs, id: \.self) { bundleID in
                    HStack(spacing: 8) {
                        Image(nsImage: AppBundleInfo.icon(for: bundleID, size: 20))
                        Text(AppBundleInfo.name(for: bundleID))
                        Spacer()
                        Button {
                            remove(bundleID)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .symbolRenderingMode(.hierarchical)
                        }
                        .buttonStyle(.borderless)
                        .help("一覧から外す")
                        .accessibilityLabel("一覧から外す")
                    }
                }
                HStack {
                    Spacer()
                    addMenu
                }
            } header: {
                SettingTitle(
                    "自動で棚を出さないアプリ",
                    info: "デザインツールなど、ドラッグ操作をよく使うアプリに向いています。ドラッグを始めたときに前面にあるアプリで判定します。"
                )
            } footer: {
                SettingsNote("これらのアプリでドラッグを始めたときは、画面の端の棚も振って出す棚も自動では出ません。キーやメニューバーからの操作では、いつでも棚を出せます。")
            }
        }
    }

    private var addMenu: some View {
        Menu("アプリを追加") {
            let running = runningApps
            if running.isEmpty {
                Text("追加できる起動中のアプリはありません")
            }
            ForEach(running, id: \.self) { bundleID in
                Button {
                    add([bundleID])
                } label: {
                    Label {
                        Text(AppBundleInfo.name(for: bundleID))
                    } icon: {
                        Image(nsImage: AppBundleInfo.icon(for: bundleID, size: 16))
                    }
                }
            }
            Divider()
            Button("その他のアプリを選ぶ…") { chooseApps() }
        }
        .fixedSize()
    }

    /// 起動中のアプリのうち、まだ一覧にないもの
    private var runningApps: [String] {
        let own = Bundle.main.bundleIdentifier
        let ids = Set(
            NSWorkspace.shared.runningApplications
                .filter { $0.activationPolicy == .regular }
                .compactMap(\.bundleIdentifier)
                .filter { $0 != own && !bundleIDs.contains($0) }
        )
        return ids
            .map { (id: $0, name: AppBundleInfo.name(for: $0)) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map(\.id)
    }

    private func add(_ ids: [String]) {
        for id in ids where !bundleIDs.contains(id) {
            bundleIDs.append(id)
        }
        save()
    }

    private func remove(_ id: String) {
        bundleIDs.removeAll { $0 == id }
        save()
    }

    private func save() {
        UserDefaults.standard.set(bundleIDs, forKey: ShelfBehaviorSettings.Key.ignoredApplications)
    }

    /// アプリケーションフォルダからアプリを選ぶ
    private func chooseApps() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = String(localized: "追加")
        panel.message = String(localized: "ドラッグしても棚を自動で出さないアプリを選んでください")
        guard panel.runModal() == .OK else { return }
        add(panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier })
    }
}

/// バンドル ID からアプリの名前とアイコンを引く
private enum AppBundleInfo {
    static func name(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        let name = FileManager.default.displayName(atPath: url.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }

    static func icon(for bundleID: String, size: CGFloat) -> NSImage {
        let image: NSImage
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            image = (NSWorkspace.shared.icon(forFile: url.path).copy() as? NSImage) ?? NSImage()
        } else {
            image = (NSWorkspace.shared.icon(for: .application).copy() as? NSImage) ?? NSImage()
        }
        image.size = NSSize(width: size, height: size)
        return image
    }
}
