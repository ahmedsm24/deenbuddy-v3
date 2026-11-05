import DeenBuddyKit
import SwiftUI

/// The personalized Home dashboard (section 16, item 10), following the Figma
/// reference: artwork hero with the greeting, a menu button, the five daily
/// prayers, a quote card, and a quick-access grid.
struct HomeDashboardView: View {
    @Environment(AppModel.self) private var model
    @State private var path: [Feature] = []
    @State private var presentedSheet: HomeSheet?
    @State private var pendingAction: PendingAction?

    private enum HomeSheet: String, Identifiable {
        case menu
        case settings

        var id: String { rawValue }
    }

    /// Navigation that waits until the current sheet has finished dismissing.
    private enum PendingAction {
        case open(Feature)
        case showSettings
    }

    /// Features that have no tab of their own, so Home is their entry point.
    static let quickAccessFeatures: [Feature] = [.dhikr, .journal, .forYou, .silversCorner]

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: DBSpacing.xl) {
                        DashboardHero(
                            greeting: model.greeting,
                            topInset: proxy.safeAreaInsets.top,
                            onMenu: { presentedSheet = .menu },
                            onSettings: { presentedSheet = .settings }
                        )

                        VStack(alignment: .leading, spacing: DBSpacing.xl) {
                            if let error = model.lastStorageError {
                                StorageIssueBanner(error: error) { model.clearStorageError() }
                            }
                            PrayerNamesStrip { model.selectedTab = .prayer }
                            EncouragementCard()
                            QuickAccessGrid(features: Self.quickAccessFeatures)
                            TogetherHomeCard { model.selectedTab = .together }
                            PrivacyFootnote()
                        }
                        .padding(.horizontal, DBSpacing.lg)
                        .padding(.bottom, DBSpacing.xxl)
                    }
                }
                .ignoresSafeArea(edges: .top)
                .softTopScrollEdge()
            }
            .background(DBColor.ivory.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Feature.self) { feature in
                UpcomingFeatureView(feature: feature)
            }
            .sheet(item: $presentedSheet, onDismiss: runPendingAction) { sheet in
                switch sheet {
                case .menu:
                    AllFeaturesMenu { destination in
                        switch destination {
                        case let .feature(feature):
                            pendingAction = .open(feature)
                        case .settings:
                            pendingAction = .showSettings
                        }
                        presentedSheet = nil
                    }
                case .settings:
                    SettingsSheet()
                }
            }
        }
    }

    private func runPendingAction() {
        guard let action = pendingAction else { return }
        pendingAction = nil
        switch action {
        case let .open(feature):
            if let tab = feature.tab {
                model.selectedTab = tab
            } else {
                path.append(feature)
            }
        case .showSettings:
            presentedSheet = .settings
        }
    }
}

private extension View {
    /// Fades content that scrolls under the status bar, which Home's hidden
    /// navigation bar would otherwise leave colliding with the clock.
    @ViewBuilder
    func softTopScrollEdge() -> some View {
        if #available(iOS 26.0, *) {
            scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }
}

// MARK: - Hero

private struct DashboardHero: View {
    let greeting: String
    let topInset: CGFloat
    let onMenu: () -> Void
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Color.clear fixes the band's size; the fill-scaled artwork is drawn
            // into it, so artwork of any aspect ratio cannot widen the layout.
            Color.clear
                .frame(height: 260 + topInset)
                .overlay { ArtworkImage(slot: .homeHero) }
                .overlay(alignment: .top) { controls }
                .clipShape(
                    UnevenRoundedRectangle(
                        bottomLeadingRadius: DBRadius.hero,
                        bottomTrailingRadius: DBRadius.hero,
                        style: .continuous
                    )
                )

            greetingCard
                .padding(.horizontal, DBSpacing.lg)
                .padding(.top, -72)
        }
    }

    private var controls: some View {
        HStack {
            Button(action: onMenu) {
                Image(systemName: "line.3.horizontal")
            }
            .buttonStyle(.dbCircleIcon)
            .accessibilityLabel("All features")
            .accessibilityIdentifier("home.menu")

            Spacer()

            Button(action: onSettings) {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.dbCircleIcon)
            .accessibilityLabel("Settings")
            .accessibilityIdentifier("home.settings")
        }
        .padding(.horizontal, DBSpacing.lg)
        .padding(.top, topInset + DBSpacing.sm)
    }

    private var greetingCard: some View {
        VStack(alignment: .leading, spacing: DBSpacing.sm) {
            TimelineView(.everyMinute) { context in
                DateLine(date: context.date)
            }
            Text(greeting)
                .font(DBFont.display(.title))
                .foregroundStyle(DBColor.textAccent)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("home.greeting")
            Text("Wishing you a calm and gentle day.")
                .font(.subheadline)
                .foregroundStyle(DBColor.textSecondary)
        }
        .dbCard(background: DBColor.ivory)
    }
}

/// Today's Gregorian and Umm al-Qura Hijri dates.
private struct DateLine: View {
    let date: Date

    var body: some View {
        Text("\(date.formatted(.dateTime.weekday(.wide).day().month(.wide))) · \(HijriDate.formatted(date, in: .current))")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(DBColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("home.date")
    }
}

// MARK: - Prayers

private enum PrayerName: String, CaseIterable, Identifiable {
    case fajr, dhuhr, asr, maghrib, isha

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fajr: "Fajr"
        case .dhuhr: "Dhuhr"
        case .asr: "Asr"
        case .maghrib: "Maghrib"
        case .isha: "Isha"
        }
    }

    var systemImage: String {
        switch self {
        case .fajr: "sunrise.fill"
        case .dhuhr: "sun.max.fill"
        case .asr: "sun.min.fill"
        case .maghrib: "sunset.fill"
        case .isha: "moon.stars.fill"
        }
    }
}

/// The five prayers without times. Prayer times are calculated in a later
/// checkpoint; until then the strip says so instead of showing invented times.
private struct PrayerNamesStrip: View {
    let onOpenPrayer: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: onOpenPrayer) {
            VStack(alignment: .leading, spacing: DBSpacing.md) {
                headerLayout {
                    SectionHeader(title: "Today's prayers")
                    TagPill(text: "Times coming soon")
                }
                LazyVGrid(columns: columns, spacing: DBSpacing.sm) {
                    ForEach(PrayerName.allCases) { prayer in
                        VStack(spacing: DBSpacing.xs) {
                            Image(systemName: prayer.systemImage)
                                .font(.body)
                                .foregroundStyle(DBColor.plum)
                            Text(prayer.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(DBColor.textPrimary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, DBSpacing.sm)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(DBColor.card, in: RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous)
                                .strokeBorder(DBColor.antiqueGold.opacity(0.45), lineWidth: 1)
                        )
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Today's prayers: Fajr, Dhuhr, Asr, Maghrib, and Isha. Prayer times are coming soon.")
        .accessibilityHint("Opens the Prayer tab.")
        .accessibilityIdentifier("home.prayers")
    }

    /// At larger text sizes five chips in a row cannot fit "Maghrib".
    private var columns: [GridItem] {
        let count = switch dynamicTypeSize {
        case _ where dynamicTypeSize.isAccessibilitySize: 2
        case .xxLarge, .xxxLarge: 3
        default: PrayerName.allCases.count
        }
        return Array(repeating: GridItem(.flexible(), spacing: DBSpacing.sm), count: count)
    }

    private var headerLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DBSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
    }
}

// MARK: - Cards

private struct EncouragementCard: View {
    var body: some View {
        TimelineView(.everyMinute) { context in
            VStack(alignment: .leading, spacing: DBSpacing.md) {
                Label {
                    Text("A gentle note for today")
                        .eyebrowStyle()
                } icon: {
                    Image(systemName: "leaf.fill")
                        .foregroundStyle(DBColor.plum)
                }
                Text(DailyEncouragement.line(for: LogicalDay(date: context.date, timeZone: .current)))
                    .font(DBFont.heading(.title3))
                    .foregroundStyle(DBColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .dbCard(background: DBColor.peach.opacity(0.7))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home.encouragement")
        }
    }
}

private struct QuickAccessGrid: View {
    let features: [Feature]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: "Your spaces")
            LazyVGrid(columns: columns, spacing: DBSpacing.md) {
                ForEach(features) { feature in
                    NavigationLink(value: feature) {
                        FeatureTile(feature: feature)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("home.tile.\(feature.rawValue)")
                }
            }
        }
    }

    private var columns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: DBSpacing.md), count: count)
    }
}

private struct FeatureTile: View {
    let feature: Feature

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.sm) {
            IconBadge(systemImage: feature.systemImage, tint: DBColor.ivory)
            Spacer(minLength: DBSpacing.sm)
            Text(feature.title)
                .font(.headline)
                .foregroundStyle(DBColor.textPrimary)
            Text(feature.isAvailable ? "Open" : "Coming soon")
                .font(.caption)
                .foregroundStyle(DBColor.textSecondary)
        }
        .padding(DBSpacing.lg)
        .frame(maxWidth: .infinity, minHeight: 140, alignment: .leading)
        .background(DBColor.lavender, in: RoundedRectangle(cornerRadius: DBRadius.tile, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DBRadius.tile, style: .continuous)
                .strokeBorder(DBColor.hairline, lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: DBRadius.tile, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct TogetherHomeCard: View {
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            Color.clear
                .frame(height: 160)
                .overlay { ArtworkImage(slot: .togetherHero) }
                .clipShape(RoundedRectangle(cornerRadius: DBRadius.tile, style: .continuous))
                .accessibilityHidden(true)
            Text("Together")
                .font(DBFont.heading(.title2))
                .foregroundStyle(DBColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Build gentle habits with one person you trust, with shared streaks and encouragement. Only if you both choose to.")
                .font(.subheadline)
                .foregroundStyle(DBColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Explore Together", action: onOpen)
                .buttonStyle(.dbSecondary)
                .accessibilityIdentifier("home.together")
        }
        .dbCard(background: DBColor.blush.opacity(0.45))
    }
}

private struct PrivacyFootnote: View {
    var body: some View {
        Label {
            Text("No account, no ads, no analytics. What you add stays on this iPhone.")
        } icon: {
            Image(systemName: "lock.fill")
        }
        .font(.footnote)
        .foregroundStyle(DBColor.textSecondary)
        .frame(maxWidth: .infinity, alignment: .center)
        .multilineTextAlignment(.center)
    }
}
