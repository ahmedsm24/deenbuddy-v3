import DeenBuddyKit
import SwiftUI

/// The one-time first-launch presentation (section 3.1). It is the only screen
/// that shows the gift attribution, and every page can be left immediately.
struct BirthdayPresentationView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var step: Step = .gift
    @State private var nameChoice: NameChoice = NamePreference.initial.choice
    @State private var customName = ""
    @State private var isAttributionRevealed = false

    private enum Step: Int, CaseIterable {
        case gift
        case welcome
        case name
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            GeometryReader { proxy in
                ScrollView {
                    page
                        .id(step)
                        .transition(pageTransition)
                        .padding(.vertical, DBSpacing.lg)
                        .frame(minHeight: proxy.size.height, alignment: step == .gift ? .center : .top)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            footer
        }
        .padding(.horizontal, DBSpacing.xl)
        .background {
            LinearGradient(
                colors: [DBColor.ivory, DBColor.blush.opacity(0.55), DBColor.ivory],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
        }
        .onAppear {
            if reduceMotion {
                isAttributionRevealed = true
            } else {
                withAnimation(.easeOut(duration: 1.2).delay(0.3)) {
                    isAttributionRevealed = true
                }
            }
        }
    }

    // MARK: Pages

    @ViewBuilder
    private var page: some View {
        switch step {
        case .gift: giftPage
        case .welcome: welcomePage
        case .name: namePage
        }
    }

    private var giftPage: some View {
        VStack(spacing: DBSpacing.lg) {
            Color.clear
                .frame(width: 156, height: 188)
                .overlay { ArtworkImage(slot: .birthdayHero, fallback: .homeHero) }
                .clipShape(ArchShape())
                .overlay(ArchShape().stroke(DBColor.antiqueGold.opacity(0.7), lineWidth: 1.5))
                .accessibilityHidden(true)

            VStack(spacing: DBSpacing.sm) {
                Text("A birthday gift")
                    .eyebrowStyle()
                Text("Deen Buddy")
                    .font(DBFont.display())
                    .foregroundStyle(DBColor.textAccent)
            }

            VStack(spacing: DBSpacing.xs) {
                Text(GiftAttribution.dedication)
            }
            .font(DBFont.heading(.title3))
            .foregroundStyle(DBColor.textPrimary)
            .multilineTextAlignment(.center)
            .opacity(isAttributionRevealed ? 1 : 0)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("birthday.attribution")

            VStack(spacing: DBSpacing.sm) {
                Text(GiftAttribution.origin)
                Text("To help complete the app, please reach out to")
                if let email = URL(string: "mailto:" + GiftAttribution.contactEmail) {
                    Link(GiftAttribution.contactEmail, destination: email)
                        .foregroundStyle(DBColor.textAccent)
                }
            }
            .font(DBFont.body())
            .foregroundStyle(DBColor.textPrimary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var welcomePage: some View {
        VStack(alignment: .leading, spacing: DBSpacing.xl) {
            Text("A quiet place for your deen")
                .font(DBFont.display(.title))
                .foregroundStyle(DBColor.textAccent)
                .accessibilityAddTraits(.isHeader)

            PromiseRow(
                systemImage: "leaf.fill",
                title: "Gentle by design",
                detail: "A calm space for prayer, remembrance, and reflection, at your own pace."
            )
            PromiseRow(
                systemImage: "lock.fill",
                title: "Private by default",
                detail: "What you write and track stays on this iPhone unless you choose to share it."
            )
            PromiseRow(
                systemImage: "person.2.fill",
                title: "Together, only if you choose",
                detail: "If you ever want to, invite one person to grow alongside you. Neither of you can see the other's private space."
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var namePage: some View {
        VStack(alignment: .leading, spacing: DBSpacing.lg) {
            Text("What should Deen Buddy call you?")
                .font(DBFont.display(.title))
                .foregroundStyle(DBColor.textAccent)
                .accessibilityAddTraits(.isHeader)

            NameChoiceList(choice: $nameChoice, customName: $customName)

            GreetingPreview(text: Greeting.salaam(to: candidateName))

            Text("You can change this anytime in Settings → Personalization → My Name.")
                .font(.footnote)
                .foregroundStyle(DBColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Chrome

    private var topBar: some View {
        HStack {
            Spacer()
            if step != .name {
                Button {
                    model.completeBirthdayPresentation(.skipped)
                } label: {
                    Text("Skip")
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(DBColor.textSecondary)
                .accessibilityHint("Opens Deen Buddy now. This introduction won't appear again.")
                .accessibilityIdentifier("birthday.skip")
            }
        }
        .frame(height: 44)
    }

    private var footer: some View {
        VStack(spacing: DBSpacing.lg) {
            if !model.isDedicationUpdate { PageDots(count: Step.allCases.count, index: step.rawValue) }
            Button(primaryTitle, action: advance)
                .buttonStyle(.dbPrimary)
                .disabled(step == .name && candidate == nil)
                .accessibilityValue("Page \(step.rawValue + 1) of \(Step.allCases.count)")
                .accessibilityIdentifier("birthday.primary")
        }
        .padding(.vertical, DBSpacing.lg)
    }

    private var primaryTitle: String {
        switch step {
        case .gift: model.isDedicationUpdate ? "Continue" : "Open your gift"
        case .welcome: "Continue"
        case .name: "Begin"
        }
    }

    private var pageTransition: AnyTransition {
        reduceMotion
            ? .opacity
            : .asymmetric(
                insertion: .move(edge: .trailing).combined(with: .opacity),
                removal: .move(edge: .leading).combined(with: .opacity)
            )
    }

    // MARK: Behavior

    private var candidate: NamePreference? {
        try? NamePreference.resolve(choice: nameChoice, customInput: customName).get()
    }

    private var candidateName: String {
        candidate?.displayName ?? NamePreference.suggestedShortName
    }

    private func advance() {
        if model.isDedicationUpdate {
            model.completeBirthdayPresentation(.finished)
            return
        }
        switch step {
        case .gift:
            go(to: .welcome)
        case .welcome:
            go(to: .name)
        case .name:
            guard let candidate else { return }
            model.completeBirthdayPresentation(.finished, choosing: candidate)
        }
    }

    private func go(to next: Step) {
        if reduceMotion {
            step = next
        } else {
            withAnimation(.easeInOut(duration: 0.45)) {
                step = next
            }
        }
    }
}

private struct PromiseRow: View {
    let systemImage: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: DBSpacing.lg) {
            IconBadge(systemImage: systemImage, tint: DBColor.lavender)
            VStack(alignment: .leading, spacing: DBSpacing.xs) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(DBColor.textPrimary)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(DBColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct PageDots: View {
    let count: Int
    let index: Int

    var body: some View {
        HStack(spacing: DBSpacing.sm) {
            ForEach(0..<count, id: \.self) { position in
                Capsule()
                    .fill(position == index ? DBColor.plum : DBColor.rose.opacity(0.4))
                    .frame(width: position == index ? 20 : 8, height: 8)
            }
        }
        // The primary button announces the page instead.
        .accessibilityHidden(true)
    }
}
