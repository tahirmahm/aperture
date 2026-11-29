import AppKit
import ApertureCore
import SwiftUI

struct NotchView: View {
    @ObservedObject var controller: NotchController
    @ObservedObject var shelf: Shelf
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var expanded: Bool {
        [.expanded, .pinned, .command].contains(controller.mode)
    }

    var body: some View {
        VStack(spacing: 0) {
            if expanded {
                shelfContents.transition(.opacity)
            } else if controller.mode == .dropTarget {
                VStack(spacing: 9) {
                    Image(systemName: "arrow.down.to.line")
                        .font(.system(size: 24, weight: .medium))
                    Text("Drop on Shelf").font(.headline)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity)
            } else {
                Button {
                    controller.send(controller.mode == .preview || controller.mode == .compact ? .expand : .click)
                } label: {
                    if controller.mode == .preview || controller.mode == .compact {
                        HStack(spacing: 10) {
                            Image(systemName: "tray")
                            Text("File Shelf").fontWeight(.semibold)
                            Spacer()
                            Text(shelf.files.count, format: .number)
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.62))
                            Image(systemName: "chevron.down")
                                .font(.caption2)
                        }
                        .padding(.horizontal, 16)
                        .frame(maxHeight: .infinity)
                    } else {
                        Capsule()
                            .fill(.white.opacity(0.45))
                            .frame(width: 17, height: 2)
                            .frame(maxWidth: .infinity, maxHeight: .infinity,
                                   alignment: controller.screen.safeAreaInsets.top > 0 ? .bottom : .center)
                            .padding(.bottom, controller.screen.safeAreaInsets.top > 0 ? 3 : 0)
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Open Aperture Shelf")
            }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .clipShape(UnevenRoundedRectangle(
            topLeadingRadius: controller.screen.safeAreaInsets.top > 0 ? 0 : 13,
            bottomLeadingRadius: expanded ? 23 : 13,
            bottomTrailingRadius: expanded ? 23 : 13,
            topTrailingRadius: controller.screen.safeAreaInsets.top > 0 ? 0 : 13
        ))
        .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.85), value: controller.mode)
        .preferredColorScheme(.dark)
    }

    private var shelfContents: some View {
        VStack(spacing: 10) {
            HStack(spacing: 9) {
                Image(systemName: "tray")
                Text("File Shelf").font(.headline)
                Spacer()
                Button {
                    shelf.chooseFiles()
                } label: {
                    Image(systemName: "plus")
                }
                .help("Add files or folders")
                .accessibilityLabel("Add Files")
                Button {
                    controller.send(.pin)
                } label: {
                    Image(systemName: controller.mode == .pinned ? "pin.fill" : "pin")
                }
                .help(controller.mode == .pinned ? "Unpin shelf" : "Pin shelf")
                .accessibilityLabel(controller.mode == .pinned ? "Unpin Shelf" : "Pin Shelf")
                Button {
                    controller.send(.dismiss)
                } label: {
                    Image(systemName: "xmark")
                }
                .help("Close shelf")
                .accessibilityLabel("Close Shelf")
            }
            .buttonStyle(.borderless)
            if shelf.files.isEmpty {
                VStack(spacing: 7) {
                    Image(systemName: "tray.and.arrow.down")
                        .font(.system(size: 26, weight: .light))
                        .accessibilityHidden(true)
                    Text("Drop files or folders here")
                        .font(.subheadline)
                    Text("Items stay on the shelf until you quit.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14))
            } else {
                ScrollView {
                    LazyVStack(spacing: 5) {
                        ForEach(shelf.files, id: \.self) { url in
                            HStack {
                                Image(systemName: "doc")
                                    .accessibilityHidden(true)
                                Text(url.lastPathComponent)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                                Spacer()
                                Button {
                                    NSWorkspace.shared.activateFileViewerSelecting([url])
                                } label: { Image(systemName: "magnifyingglass") }
                                    .help("Reveal in Finder")
                                    .accessibilityLabel("Reveal in Finder")
                                Button {
                                    shelf.remove(url)
                                } label: { Image(systemName: "minus.circle") }
                                    .help("Remove from shelf")
                                    .accessibilityLabel("Remove from Shelf")
                            }
                            .buttonStyle(.borderless)
                            .padding(8)
                            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12)
    }
}

struct SettingsView: View {
    @ObservedObject var preferences: Preferences

    var body: some View {
        Form {
            Section("Notch") {
                Toggle("Pause notch panels", isOn: $preferences.paused)
                Toggle("Show on all displays", isOn: $preferences.allDisplays)
                Toggle("Collapse when the pointer leaves", isOn: $preferences.collapseOnExit)
                LabeledContent("Hover delay") {
                    Slider(value: $preferences.hoverDelay, in: 0...1, step: 0.05) { Text("Hover delay") }
                    Text(preferences.hoverDelay, format: .number.precision(.fractionLength(2)))
                        .monospacedDigit()
                    Text("seconds")
                }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 420, minHeight: 225)
    }
}
