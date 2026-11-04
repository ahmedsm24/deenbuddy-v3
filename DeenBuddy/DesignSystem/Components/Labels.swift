import DeenBuddyKit
import SwiftUI

struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(DBFont.heading(.title3))
                .foregroundStyle(DBColor.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(DBColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Small status capsule, for example "Coming soon" or "Example".
struct TagPill: View {
    let text: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(DBColor.textAccent)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(DBColor.lavender, in: Capsule())
    }
}

/// Icon in a tinted circle, used by tiles and rows.
struct IconBadge: View {
    let systemImage: String
    var tint: Color = DBColor.blush
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(DBColor.plum)
            .frame(width: size, height: size)
            .background(tint, in: Circle())
            .accessibilityHidden(true)
    }
}

struct StorageIssueBanner: View {
    let error: DomainStoreError
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: DBSpacing.md) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(DBColor.plum)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DBSpacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DBColor.textPrimary)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(DBColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onDismiss) {
                    Text("Dismiss")
                        .frame(minWidth: 44, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DBColor.textAccent)
            }
        }
        .dbCard(background: DBColor.peach)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storageIssue")
    }

    private var title: String {
        error.isReadFailure
            ? "Some saved settings couldn't be read."
            : "A change couldn't be saved on this iPhone."
    }

    private var detail: String {
        error.isReadFailure
            ? "Deen Buddy is using its defaults for now. Choosing a setting again saves it fresh."
            : "It still applies until you close Deen Buddy."
    }
}
