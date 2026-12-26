// DeenBuddy/Features/Onboarding/AppTourView.swift
import DeenBuddyKit
import SwiftUI

struct AppTourView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    private let steps = [
        ("house.fill", "Make yourself at home", "Home brings your prayer tools, daily encouragement, and favourite spaces together."),
        ("book.fill", "Read or listen", "Find a surah, save a verse, or continue where you left off. Listening has its own progress."),
        ("bubble.left.fill", "Talk it through", "Ask about a Quran verse or share what’s on your mind. AI Companion runs on your iPhone. Memory is optional."),
        ("person.2.fill", "Share only what you choose", "Together is optional. Compare your safety code before sharing. Find your journal, Moments, and privacy settings under More.")
    ]

    private func move(_ direction: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { page += direction }
    }

    var body: some View {
        VStack(spacing: DBSpacing.md) {
            HStack {
                Text("QUICK TOUR").font(.caption.weight(.semibold)).tracking(2)
                    .foregroundStyle(DBColor.textAccent)
                Spacer()
                Button("Skip tour") { model.completeAppTour() }
                    .accessibilityIdentifier("appTour.skip")
            }
            .padding(.horizontal, DBSpacing.lg)

            TabView(selection: $page) {
                ForEach(steps.indices, id: \.self) { index in
                    let (icon, title, description) = steps[index]
                    ScrollView {
                        VStack(alignment: .leading, spacing: DBSpacing.lg) {
                            Image(systemName: icon)
                                .font(.system(size: 34, weight: .medium))
                                .foregroundStyle(DBColor.textAccent)
                                .frame(width: 76, height: 76)
                                .background(DBColor.lavender, in: RoundedRectangle(cornerRadius: 25))
                                .accessibilityHidden(true)
                            Text(title).font(DBFont.display(.largeTitle)).accessibilityAddTraits(.isHeader)
                            Text(description).font(DBFont.body()).foregroundStyle(DBColor.textSecondary)
                        }
                        .frame(maxWidth: 450, alignment: .leading)
                        .padding(DBSpacing.xl)
                        .frame(maxWidth: .infinity)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            VStack(alignment: .leading, spacing: DBSpacing.md) {
                Text("Step \(page + 1) of \(steps.count)").font(.footnote).foregroundStyle(DBColor.textSecondary)
                if page > 0 { Button("Back") { move(-1) }.buttonStyle(.dbSecondary) }
                Button(page == steps.count - 1 ? "Get started" : "Continue") {
                    if page == steps.count - 1 { model.completeAppTour() }
                    else { move(1) }
                }
                .buttonStyle(.dbPrimary)
                .accessibilityIdentifier("appTour.next")
            }
            .padding(DBSpacing.lg)
        }
        .padding(.top, DBSpacing.lg)
        .foregroundStyle(DBColor.textPrimary)
        .background(DBColor.ivory.ignoresSafeArea())
        .accessibilityIdentifier("appTour")
    }
}
