import SwiftUI
import AppKit
import StillpointCore

/// The free library.
///
/// Every resource offered here is either public domain — the texts that ship inside the app —
/// or published by an organisation that releases its work under an open licence. Nothing is
/// behind a paywall, nothing is copyrighted material offered without permission, and nothing
/// is fetched from anywhere but the publisher's own site.
struct FreeLibraryView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var focus: FreeLibraryResource.Focus?

    private var resources: [FreeLibraryResource] {
        guard let focus else { return FreeLibrary.all }
        return FreeLibrary.all.filter { $0.focus == focus }
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    intro
                    focusPicker
                    ForEach(resources) { resource in
                        resourceRow(resource)
                    }
                }
                .padding(20)
            }
        }
        .frame(width: 780, height: 620)
        .onAppear { state.refreshInstalledFreeResources() }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Free Library")
                    .font(.title3.weight(.bold))
                Text("Public-domain and openly-licensed material. Everything here is free to read, and everything stays on your Mac.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                Task { await state.installBundledFreeLibrary() }
            } label: {
                Label("Install All Bundled", systemImage: "arrow.down.circle")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .disabled(state.installingFreeResources.isEmpty == false)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(.bar)
    }

    private var intro: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(.teal)
            Text("The bundled texts are public domain and ship inside the app. The World Health Organization guides are downloaded straight from WHO's own repository when you ask for them, and the classic titles link to the publisher. Either way, nothing is uploaded and nothing is tracked.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.teal.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.teal.opacity(0.22)))
    }

    private var focusPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "All", symbol: "square.grid.2x2", selected: focus == nil) { focus = nil }
                ForEach(FreeLibraryResource.Focus.allCases, id: \.rawValue) { item in
                    chip(title: item.rawValue, symbol: item.symbol, selected: focus == item) {
                        focus = focus == item ? nil : item
                    }
                }
            }
            .padding(.bottom, 2)
        }
    }

    private func chip(title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background(selected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.10),
                            in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Rows

    private func resourceRow(_ resource: FreeLibraryResource) -> some View {
        let isInstalled = state.installedFreeResourceIDs.contains(resource.id)
        let isInstalling = state.installingFreeResources.contains(resource.id)

        return HStack(alignment: .top, spacing: 14) {
            Image(systemName: resource.focus.symbol)
                .font(.title3)
                .foregroundStyle(.teal)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(resource.title)
                        .font(.subheadline.weight(.semibold))
                    if isInstalled {
                        Label("Installed", systemImage: "checkmark.circle.fill")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.green)
                    } else if resource.isBundled {
                        Label("In the app", systemImage: "shippingbox.fill")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }

                Text(resource.author)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(resource.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Link(destination: resource.sourceURL) {
                        Label(resource.sourceName, systemImage: "arrow.up.right.square")
                            .font(.caption2)
                    }
                    if let licenceURL = resource.licenceURL {
                        Link(destination: licenceURL) {
                            Text(resource.licence)
                                .font(.caption2)
                        }
                    }
                }
                .padding(.top, 1)
            }

            Spacer(minLength: 8)

            VStack(spacing: 6) {
                if resource.canInstallDirectly {
                    Button {
                        Task { await state.installFreeLibraryResource(resource) }
                    } label: {
                        if isInstalling {
                            ProgressView().controlSize(.small)
                        } else {
                            Text(isInstalled ? "Re-add" : "Add")
                                .font(.caption.weight(.medium))
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .disabled(isInstalling)
                } else {
                    Link(destination: resource.sourceURL) {
                        Text("Get it")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.primary.opacity(0.08)))
    }
}
