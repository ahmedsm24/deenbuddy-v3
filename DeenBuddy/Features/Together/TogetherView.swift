import DeenBuddyKit
import SwiftUI

/// Together is optional and uses the offline preview until a server is configured.
@MainActor
struct TogetherView: View {
    @Environment(AppModel.self) private var app
    @Binding var incoming: TogetherInvitation?

    var body: some View {
        if let endpoint = TogetherHTTP.configuredEndpoint {
            TogetherLiveView(endpoint: endpoint, app: app, incoming: $incoming)
        } else {
            TogetherPreviewView()
        }
    }
}

private struct TogetherPreviewView: View {
    @State private var isInviteInfoPresented = false
    @State private var example = TogetherDashboardSnapshot.example(today: LogicalDay(date: Date(), timeZone: .current))

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DBSpacing.xl) {
                    TogetherHeader()
                    ConnectionCard { isInviteInfoPresented = true }
                    HowTogetherWorksCard()
                    TogetherDashboardCard(snapshot: example)
                    SharingBoundaryCard()
                }
                .padding(DBSpacing.lg)
            }
            .background(DBColor.ivory.ignoresSafeArea())
            .navigationTitle("Together")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isInviteInfoPresented) {
                InviteUnavailableSheet()
            }
        }
    }
}

struct TogetherHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            Color.clear
                .frame(height: 180)
                .overlay { ArtworkImage(slot: .togetherHero) }
                .clipShape(RoundedRectangle(cornerRadius: DBRadius.hero, style: .continuous))
                .accessibilityHidden(true)
            Text("Grow together, gently")
                .font(DBFont.display(.title))
                .foregroundStyle(DBColor.textAccent)
                .accessibilityAddTraits(.isHeader)
            Text("Build beneficial habits with one person you trust. Check in each day, keep a shared streak, and cheer each other on.")
                .font(.body)
                .foregroundStyle(DBColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct ConnectionCard: View {
    let onInvite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.lg) {
            HStack(alignment: .top, spacing: DBSpacing.md) {
                IconBadge(systemImage: "person.crop.circle.badge.plus", tint: DBColor.lavender)
                VStack(alignment: .leading, spacing: DBSpacing.xs) {
                    Text("Not connected")
                        .font(.headline)
                        .foregroundStyle(DBColor.textPrimary)
                    Text("Together starts only when you invite someone and they accept.")
                        .font(.subheadline)
                        .foregroundStyle(DBColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("together.connectionState")

            Button("Invite a partner", action: onInvite)
                .buttonStyle(.dbPrimary)
                .accessibilityHint("Explains how invitations will work. Invitations aren't available yet.")
                .accessibilityIdentifier("together.invite")
        }
        .dbCard()
    }
}

private struct HowTogetherWorksCard: View {
    private struct Step {
        let systemImage: String
        let title: String
        let detail: String
    }

    private let steps = [
        Step(systemImage: "envelope.fill", title: "Invite one person",
             detail: "Send a private invitation that expires. Nobody is ever connected automatically."),
        Step(systemImage: "hand.raised.fill", title: "Agree on habits",
             detail: "Either of you can propose a habit, like reading Quran or morning adhkar. It starts only when you both accept."),
        Step(systemImage: "checkmark.circle.fill", title: "Check in each day",
             detail: "Mark your own habit as done. Your partner sees that it's done, never your notes or private activity."),
        Step(systemImage: "flame.fill", title: "Grow a shared streak",
             detail: "Your streak grows on days you both complete. It's about consistency, never about anyone's worth."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.lg) {
            SectionHeader(title: "How Together works")
            ForEach(steps, id: \.title) { step in
                HStack(alignment: .top, spacing: DBSpacing.md) {
                    IconBadge(systemImage: step.systemImage, tint: DBColor.blush, size: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DBColor.textPrimary)
                        Text(step.detail)
                            .font(.subheadline)
                            .foregroundStyle(DBColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .dbCard()
    }
}

// MARK: - Shared dashboard (section 7.6)

private struct TogetherDashboardCard: View {
    let snapshot: TogetherDashboardSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.lg) {
            HStack(alignment: .firstTextBaseline) {
                SectionHeader(
                    title: "Your shared space",
                    subtitle: snapshot.isExample ? "An example of what you'd see together. None of this is real data." : nil
                )
                if snapshot.isExample {
                    TagPill(text: "Example", systemImage: "eye")
                }
            }

            StreakSummary(streak: snapshot.sharedStreak)

            VStack(alignment: .leading, spacing: DBSpacing.md) {
                Text("Today")
                    .eyebrowStyle()
                ForEach(snapshot.habits) { habit in
                    SharedHabitRow(habit: habit, partnerName: snapshot.partnerName)
                }
            }

            WeeklyConsistencyView(week: snapshot.week, completedDays: snapshot.weeklyCompletedDays)

            if let milestone = snapshot.upcomingMilestone {
                DetailRow(
                    systemImage: "flag.fill",
                    title: milestone.title,
                    detail: "\(dayCount(milestone.daysRemaining)) to go"
                )
            }

            if let challenge = snapshot.activeChallenge {
                VStack(alignment: .leading, spacing: DBSpacing.sm) {
                    DetailRow(
                        systemImage: "calendar",
                        title: challenge.title,
                        detail: "Day \(challenge.dayNumber) of \(challenge.totalDays)"
                    )
                    ProgressView(value: Double(challenge.dayNumber), total: Double(challenge.totalDays))
                        .tint(DBColor.plum)
                        .accessibilityHidden(true)
                }
            }
        }
        .dbCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(snapshot.isExample ? "together.example" : "together.dashboard")
    }
}

private struct StreakSummary: View {
    let streak: SharedStreakSummary

    var body: some View {
        HStack(spacing: DBSpacing.lg) {
            Image(systemName: "flame.fill")
                .font(.system(size: 34))
                .foregroundStyle(DBColor.plum)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(dayCount(streak.current))
                    .font(DBFont.display(.title2))
                    .foregroundStyle(DBColor.textAccent)
                Text("Shared streak · Longest \(dayCount(streak.longest))")
                    .font(.subheadline)
                    .foregroundStyle(DBColor.textSecondary)
            }
        }
        .padding(DBSpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DBColor.blush.opacity(0.5), in: RoundedRectangle(cornerRadius: DBRadius.tile, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct SharedHabitRow: View {
    let habit: TogetherDashboardSnapshot.HabitProgress
    let partnerName: String

    var body: some View {
        HStack(spacing: DBSpacing.md) {
            IconBadge(systemImage: habit.kind.systemImage, tint: DBColor.lavender, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(habit.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(DBColor.textPrimary)
                Text("\(habit.streak.current)-day streak")
                    .font(.caption)
                    .foregroundStyle(DBColor.textSecondary)
            }
            Spacer(minLength: DBSpacing.sm)
            CompletionMark(title: "You", spokenName: "You", isComplete: habit.youCompletedToday)
            CompletionMark(title: "Partner", spokenName: partnerName, isComplete: habit.partnerCompletedToday)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Shape, not only color, shows completion: a filled check or an empty ring.
private struct CompletionMark: View {
    let title: String
    let spokenName: String
    let isComplete: Bool

    var body: some View {
        VStack(spacing: 2) {
            Image(systemName: isComplete ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isComplete ? DBColor.plum : DBColor.textSecondary)
            Text(title)
                .font(.caption2)
                .foregroundStyle(DBColor.textSecondary)
        }
        .frame(minWidth: 52)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isComplete ? "\(spokenName): done today" : "\(spokenName): not yet today")
    }
}

private struct WeeklyConsistencyView: View {
    let week: [TogetherDashboardSnapshot.DayConsistency]
    let completedDays: Int

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.sm) {
            HStack {
                Text("This week")
                    .eyebrowStyle()
                Spacer()
                Text("\(completedDays) of \(week.count) days together")
                    .font(.caption)
                    .foregroundStyle(DBColor.textSecondary)
            }
            HStack(spacing: DBSpacing.xs) {
                ForEach(week) { entry in
                    VStack(spacing: DBSpacing.xs) {
                        ZStack {
                            Circle()
                                .fill(entry.bothCompleted ? DBColor.plum : Color.clear)
                            Circle()
                                .strokeBorder(entry.bothCompleted ? DBColor.plum : DBColor.textSecondary.opacity(0.6), lineWidth: 1.5)
                            if entry.bothCompleted {
                                Image(systemName: "checkmark")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(DBColor.textOnAccent)
                            }
                        }
                        .frame(width: 28, height: 28)
                        Text(Self.shortWeekday(of: entry.day))
                            .font(.caption2)
                            .foregroundStyle(DBColor.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Completed together on \(completedDays) of the last \(week.count) days")
        }
    }

    private static func shortWeekday(of day: LogicalDay) -> String {
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        let index = day.weekday.rawValue - 1
        return symbols.indices.contains(index) ? symbols[index] : ""
    }
}

private struct DetailRow: View {
    let systemImage: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: DBSpacing.md) {
            IconBadge(systemImage: systemImage, tint: DBColor.peach, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DBColor.textPrimary)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(DBColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Privacy boundary (section 8)

/// Rendered from `DataCategoryCatalog`, the same classification every stored
/// record declares, so this list cannot drift from what the data layer enforces.
struct SharingBoundaryCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.lg) {
            SectionHeader(title: "What a partner could see", subtitle: "Only these, and only after you both agree:")
            CategoryList(categories: DataCategoryCatalog.sharedCategories, systemImage: "person.2.fill")
            Divider()
            SectionHeader(title: "Never shared", subtitle: "These stay private on this iPhone:")
            CategoryList(categories: DataCategoryCatalog.privateCategories, systemImage: "lock.fill")
        }
        .dbCard()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("together.sharingBoundary")
    }
}

private struct CategoryList: View {
    let categories: [DataCategory]
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.sm) {
            ForEach(categories) { category in
                Label {
                    Text(category.title)
                        .foregroundStyle(DBColor.textPrimary)
                } icon: {
                    Image(systemName: systemImage)
                        .foregroundStyle(DBColor.plum)
                }
                .font(.subheadline)
            }
        }
    }
}

// MARK: - Invitation (not available yet)

private struct InviteUnavailableSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let steps = [
        "You create an invitation that expires after a short time.",
        "You choose how to send it, for example in Messages.",
        "The person you invite sees exactly what would be shared, then accepts or declines.",
        "Shared habits begin only when you both agree to them. Either of you can disconnect at any time.",
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DBSpacing.lg) {
                    Text("Invitations aren't ready yet")
                        .font(DBFont.display(.title2))
                        .foregroundStyle(DBColor.textAccent)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("together.inviteInfo.title")
                    Text("Partner connections are coming in a future update. When they arrive, this is how they'll work:")
                        .font(.body)
                        .foregroundStyle(DBColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: DBSpacing.md) {
                            Text("\(index + 1)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(DBColor.textOnAccent)
                                .frame(width: 28, height: 28)
                                .background(DBColor.plum, in: Circle())
                                .accessibilityHidden(true)
                            Text(step)
                                .font(.subheadline)
                                .foregroundStyle(DBColor.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text("No one can connect to you without your acceptance, and no one gets special access.")
                        .font(.footnote)
                        .foregroundStyle(DBColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(DBSpacing.xl)
            }
            .background(DBColor.ivory.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("together.invite.done")
                }
            }
        }
        .tint(DBColor.plum)
        .presentationDetents([.medium, .large])
    }
}

private func dayCount(_ days: Int) -> String {
    days == 1 ? "1 day" : "\(days) days"
}

extension SharedHabitKind {
    var systemImage: String {
        switch self {
        case .quranReading: "book.fill"
        case .dhikr: "circle.dotted"
        case .islamicLearning: "graduationcap.fill"
        case .gratitude: "heart.fill"
        case .charity: "gift.fill"
        case .reflection: "leaf.fill"
        case .reading: "text.book.closed.fill"
        case .walking: "figure.walk"
        case .exercise: "figure.run"
        case .healthyRoutine: "heart.text.square.fill"
        case .custom: "star.fill"
        }
    }
}
