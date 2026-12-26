// DeenBuddy/DesignSystem/Components/ArtworkImage.swift
import DeenBuddyKit
import SwiftUI
import UIKit

/// Shows the artwork in an asset-catalog slot, or a soft gradient placeholder
/// while the slot is empty. Callers size it with a frame or a background and
/// clip it; the image fills that space without distortion, keeping the slot's
/// `focus` in view when it has to crop.
struct ArtworkImage: View {
    let slot: ArtworkSlot
    var fallback: ArtworkSlot?

    var body: some View {
        if let image = UIImage(named: slot.assetName) ?? fallback.flatMap({ UIImage(named: $0.assetName) }) {
            GeometryReader { proxy in
                let frame = proxy.size
                let scale = max(frame.width / image.size.width, frame.height / image.size.height)
                let filled = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: filled.width, height: filled.height)
                    .offset(
                        x: (frame.width - filled.width) * slot.focus.x,
                        y: (frame.height - filled.height) * slot.focus.y
                    )
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        } else {
            ArtworkPlaceholder(slot: slot)
                .allowsHitTesting(false)
        }
    }
}

extension ArtworkSlot {
    /// Which part of the image stays visible when it is cropped: 0 keeps the
    /// top or leading edge, 1 the bottom or trailing edge.
    var focus: UnitPoint {
        switch self {
        case .quranHeader: UnitPoint(x: 0.5, y: 0)
        case .togetherHero: UnitPoint(x: 0.5, y: 0.4)
        case .homeHero: UnitPoint(x: 0.5, y: 0.4)
        case .birthdayHero, .sanctuaryHero, .prayerHeader, .duasHeader, .nightModeBackdrop,
             .silversCornerHeader, .messagesHeader: .center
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
