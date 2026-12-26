// DeenBuddy/Features/Silver/SilverCornerView.swift
import DeenBuddyKit
import SwiftUI

struct SilverCornerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                Color.clear.frame(height: 220)
                    .overlay { ArtworkImage(slot: .silversCornerHeader) }
                    .clipShape(RoundedRectangle(cornerRadius: DBRadius.hero, style: .continuous))
                    .accessibilityHidden(true)
                SectionHeader(title: "Silver’s Corner", subtitle: "A quiet place for memories of Silver.")
                Text("Take a breath, think of a favorite moment, and save it somewhere private.")
                    .font(DBFont.body())
                    .foregroundStyle(DBColor.textSecondary)
                NavigationLink {
                    PrivateEntriesView(kind: .silver)
                } label: {
                    Label("Silver’s memories", systemImage: "pawprint.fill")
                }
                .buttonStyle(.dbPrimary)
                .accessibilityIdentifier("silver.memories")
            }
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Silver’s Corner")
        .navigationBarTitleDisplayMode(.inline)
    }
}
