import DeenBuddyKit
import SwiftUI
import UIKit

/// Shows the artwork in an asset-catalog slot, or a soft gradient placeholder
/// while the slot is empty. Callers size it with a frame or a background and
/// clip it; the image fills that space without distortion.
struct ArtworkImage: View {
    let slot: ArtworkSlot
    var fallback: ArtworkSlot?

    var body: some View {
        if let image = UIImage(named: slot.assetName) ?? fallback.flatMap({ UIImage(named: $0.assetName) }) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .accessibilityHidden(true)
        } else {
            ArtworkPlaceholder(slot: slot)
        }
    }
}

struct ArtworkPlaceholder: View {
    let slot: ArtworkSlot
    #if DEBUG
    /// Debug builds only: launch with `-DeenBuddyShowAssetSlots YES` to label empty slots.
    private var showsSlotName: Bool { UserDefaults.standard.bool(forKey: "DeenBuddyShowAssetSlots") }
    #endif

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [DBColor.blush, DBColor.peach, DBColor.lavender],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "sparkles")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(DBColor.antiqueGold.opacity(0.6))
            #if DEBUG
            if showsSlotName {
                Text("Artwork slot: \(slot.rawValue)")
                    .font(.caption2.monospaced())
                    .foregroundStyle(DBColor.textPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(DBColor.ivory.opacity(0.9), in: Capsule())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(DBSpacing.sm)
            }
            #endif
        }
        .accessibilityHidden(true)
    }
}
