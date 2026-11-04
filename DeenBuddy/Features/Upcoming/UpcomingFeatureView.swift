import DeenBuddyKit
import SwiftUI

/// A feature planned for a later checkpoint. It says what is coming and how
/// that feature's data will be handled, without pretending the feature works.
struct UpcomingFeatureView: View {
    let feature: Feature

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.xl) {
                header

                VStack(alignment: .leading, spacing: DBSpacing.md) {
                    TagPill(text: "Coming soon", systemImage: "sparkles")
                    Text(feature.title)
                        .font(DBFont.display(.title))
                        .foregroundStyle(DBColor.textAccent)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("upcoming.title")
                    if let summary = feature.upcomingSummary {
                        Text(summary)
                            .font(.body)
                            .foregroundStyle(DBColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if let privacyNote = feature.privacyNote {
                    Label {
                        Text(privacyNote)
                            .foregroundStyle(DBColor.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(DBColor.plum)
                    }
                    .font(.subheadline)
                    .dbCard(background: DBColor.lavender.opacity(0.6))
                }
            }
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var header: some View {
        if let artwork = feature.artwork {
            Color.clear
                .frame(height: 200)
                .overlay { ArtworkImage(slot: artwork) }
                .clipShape(RoundedRectangle(cornerRadius: DBRadius.hero, style: .continuous))
                .accessibilityHidden(true)
        } else {
            IconBadge(systemImage: feature.systemImage, tint: DBColor.lavender, size: 72)
        }
    }
}
