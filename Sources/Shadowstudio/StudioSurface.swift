import AppKit
import StudioKit
import SwiftUI

/// A room set to System asks for no colour scheme. After a dark room, the window then turns light while
/// SwiftUI keeps drawing its content dark, so text disappears. Answer such a request with the Mac's
/// current appearance, and keep following it. A room's own Light or Dark choice passes through.
private struct ResolvedAppearance: ViewModifier {
    @State private var system = Self.current

    private static var current: ColorScheme {
        NSApplication.shared.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light
    }

    func body(content: Content) -> some View {
        content
            .labeledContentStyle(ReadableLabeledContent())
            .transformPreference(PreferredColorSchemeKey.self) { [system] in $0 = $0 ?? system }
            .onReceive(NSApplication.shared.publisher(for: \.effectiveAppearance)) { _ in system = Self.current }
    }
}

extension View {
    /// Use once at the root of a window whose content changes with the room. Form values get the readable gray too.
    func resolvesRoomAppearance() -> some View { modifier(ResolvedAppearance()) }
}

struct StudioSurface: View {
    @ObservedObject var workspace: Workspace
    @Environment(\.openSettings) private var settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 7) {
                ForEach(Room.allCases) { item in
                    let active = item == workspace.room
                    Button {
                        workspace.select(item)
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: item.symbol).font(.system(size: 20, weight: .medium)).frame(height: 23)
                            Text(item.rawValue).font(.system(size: 11, weight: active ? .semibold : .regular))
                        }
                        .frame(width: 59, height: 59)
                        .foregroundStyle(active ? Color.white : .primary)
                        .background {
                            if active {
                                RoundedRectangle(cornerRadius: 10).fill(Color(red: 0.39, green: 0.29, blue: 0.71).gradient)
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white.opacity(0.23)))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(item.rawValue)
                    .accessibilityIdentifier("studio." + item.rawValue)
                    .accessibilityAddTraits(active ? .isSelected : [])
                }
                Spacer()
                Button { workspace.showSettings { settings() } } label: {
                    Image(systemName: "gearshape").font(.title2).frame(width: 46, height: 42)
                }.buttonStyle(.plain).help("Settings").accessibilityLabel("Settings")
            }
            .padding(.horizontal, 6).padding(.vertical, 12)
            .background(scheme == .dark ? Color(white: 0.12) : Color(white: 0.95))
            .disabled(workspace.transferring)
            Divider()
            ZStack {
                // Edit is the hub every transfer returns to. Keep it mounted but hidden, inert and
                // out of the accessibility tree while another room is in front.
                let editing = workspace.room == .edit
                workspace.editor.workspace(active: editing)
                    .opacity(editing ? 1 : 0)
                    .allowsHitTesting(editing)
                    .disabled(!editing)
                    .accessibilityHidden(!editing)
                Group {
                    switch workspace.room {
                    case .edit: EmptyView()
                    case .download: workspace.downloads?.workspace
                    case .wire: workspace.news?.workspace { [weak workspace] in workspace?.select(.wire) == true }
                    case .voice: workspace.voice?.workspace
                    case .stream: workspace.broadcast?.workspace
                    case .capture:
                        workspace.capture?.workspace { file in
                            Task { await workspace.transfer(capture: file) }
                        }
                    }
                }
            }
            // Accept the width left by the room rail even while a native
            // split view is resizing its inspector.
            .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .onChange(of: workspace.room) { old, _ in
                // A hidden editor field must not keep receiving keystrokes.
                if old == .edit { NSApp.keyWindow?.makeFirstResponder(nil) }
            }
        }
        .frame(minWidth: 1120, minHeight: 650)
        .tint(scheme == .dark ? Color(red: 0.66, green: 0.56, blue: 0.98) : Color(red: 0.38, green: 0.24, blue: 0.72))
        .toolbar {
            // The address field and queue controls in Import, and the broadcast tools in Stream,
            // need the toolbar space on a compact window.
            let compactToolbarRoom = workspace.room == .download || workspace.room == .stream
            if !compactToolbarRoom {
                ToolbarItem(placement: .navigation) {
                    Label("Shadow Studio", systemImage: "square.3.layers.3d")
                        .labelStyle(.titleAndIcon).font(.headline)
                }
            }
            if workspace.room != .edit {
                ToolbarItem(placement: compactToolbarRoom ? .navigation : .primaryAction) {
                    Button { Task { await workspace.transfer() } } label: {
                        Label(workspace.room.action, systemImage: "plus.rectangle.on.rectangle")
                            .labelStyle(.titleAndIcon)
                    }
                    .accessibilityIdentifier("studio.transfer")
                    .disabled(workspace.transferring)
                    .help(workspace.room.action + " to " + workspace.editor.name)
                }
            } else {
                ToolbarItem(placement: .primaryAction) {
                    Button { workspace.select(.stream) } label: {
                        Label("Open Stream", systemImage: "dot.radiowaves.left.and.right").labelStyle(.titleAndIcon)
                    }.help("Set up a broadcast or recording in Stream")
                }
            }
        }
        .disabled(workspace.closing)
        .resolvesRoomAppearance()
        .onOpenURL { url in Task { await workspace.open(url) } }
        .alert("Shadow Studio", isPresented: Binding(get: { workspace.issue != nil },
            set: { if !$0 { workspace.issue = nil } })) {
            Button("OK") { workspace.issue = nil }
        } message: { Text(workspace.issue ?? "") }
    }
}
