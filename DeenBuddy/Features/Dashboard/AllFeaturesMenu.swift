import DeenBuddyKit
import SwiftUI

enum MenuDestination: Hashable {
    case feature(Feature)
    case settings
}

/// The menu behind Home's top-left button (the Figma reference's side menu,
/// presented as a sheet). It lists every feature and says which are coming soon.
struct AllFeaturesMenu: View {
    let onSelect: (MenuDestination) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Feature.allCases) { feature in
                        Button {
                            onSelect(.feature(feature))
                        } label: {
                            MenuRow(
                                systemImage: feature.systemImage,
                                title: feature.title,
                                status: feature.isAvailable ? nil : "Coming soon"
                            )
                        }
                        .accessibilityIdentifier("menu.\(feature.rawValue)")
                    }
                }

                Section {
                    Button {
                        onSelect(.settings)
                    } label: {
                        MenuRow(systemImage: "gearshape.fill", title: "Settings", status: nil)
                    }
                    .accessibilityIdentifier("menu.settings")
                }
            }
            .scrollContentBackground(.hidden)
            .background(DBColor.ivory.ignoresSafeArea())
            .navigationTitle("All features")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("menu.close")
                }
            }
        }
        .tint(DBColor.plum)
        .presentationDetents([.large])
    }
}

private struct MenuRow: View {
    let systemImage: String
    let title: String
    let status: String?

    var body: some View {
        HStack(spacing: DBSpacing.md) {
            IconBadge(systemImage: systemImage, tint: DBColor.lavender, size: 36)
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundStyle(DBColor.textPrimary)
            Spacer(minLength: DBSpacing.sm)
            if let status {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(DBColor.textSecondary)
            }
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
