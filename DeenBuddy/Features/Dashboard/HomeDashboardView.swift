// DeenBuddy/Features/Dashboard/HomeDashboardView.swift
import DeenBuddyKit
import SwiftUI

/// The personalized Home dashboard (section 16, item 10), following the Figma
/// reference: artwork hero with the greeting, a menu button, the five daily
/// prayers, a quote card, and a quick-access grid.
struct HomeDashboardView: View {
    @Environment(AppModel.self) private var model
    @State private var path: [Feature] = []
    @State private var prayerHistory = PrayerHistory()
    @State private var prayerPreference = PrayerPreference()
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
    private var quickAccessFeatures: [Feature] {
        switch model.experience {
        case .sanctuary: [.journal, .duas, .forYou, .silversCorner]
        case .focus: [.quran, .dhikr, .prayer, .qibla]
        case .deenBuddy, .together, .personalStudio: [.dhikr, .journal, .forYou, .silversCorner, .duas, .qibla]
        }
    }

    private var heroArtwork: ArtworkSlot {
        if model.theme == .nightSanctuary { return .nightModeBackdrop }
        switch model.experience {
        case .sanctuary: return .sanctuaryHero
        case .focus: return .quranHeader
        case .deenBuddy, .together, .personalStudio: return .homeHero
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            GeometryReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: DBSpacing.xl) {
                        DashboardHero(
                            greeting: model.greeting,
                            artwork: heroArtwork,
                            topInset: proxy.safeAreaInsets.top,
                            onMenu: { presentedSheet = .menu },
                            onSettings: { presentedSheet = .settings }
                        )

                        VStack(alignment: .leading, spacing: DBSpacing.xl) {
                            if let error = model.lastStorageError {
                                StorageIssueBanner(error: error, onRetry: model.canRetryStorage ? { model.retryStorage() } : nil) { model.clearStorageError() }
                            }
                            TimelineView(.everyMinute) { context in
                                let zone = prayerPreference.timeZone(fallback: .current)
                                let day = LogicalDay(date: context.date, timeZone: zone)
                                PrayerNamesStrip(times: PrayerCalculation.times(for: day, preferences: prayerPreference), zone: zone, completed: prayerHistory.completions(for: day)) {
                                    open(.prayer)
                                }
                            }
                            EncouragementCard()
                            Button { open(.aiCompanion) } label: {
                                HStack(spacing: DBSpacing.md) {
                                    IconBadge(systemImage: "bubble.left.fill", tint: DBColor.ivory)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("AI Companion").font(.headline).foregroundStyle(DBColor.textPrimary)
                                        Text("A private space to talk or reflect").font(.subheadline).foregroundStyle(DBColor.textSecondary)
                                    }
                                    Spacer(minLength: 8)
                                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                                        .foregroundStyle(DBColor.textAccent).accessibilityHidden(true)
                                }
                                .dbCard(background: DBColor.lavender)
                                .contentShape(.interaction, Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("home.companion")
                            QuickAccessGrid(features: quickAccessFeatures, onOpen: open)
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
            .onAppear {
                prayerHistory = (try? model.personalStore.load(PrayerHistory.self)) ?? PrayerHistory()
                prayerPreference = (try? model.personalStore.load(PrayerPreference.self)) ?? PrayerPreference()
            }
            .onChange(of: model.prayerLogRevision) { _, _ in
                if let current = try? model.personalStore.load(PrayerHistory.self) { prayerHistory = current }
            }
            .navigationDestination(for: Feature.self) { feature in
                FeatureDestination(feature: feature)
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

    private func open(_ feature: Feature) {
        if let tab = feature.tab {
            model.selectedTab = tab
        } else {
            path.append(feature)
        }
    }

    private func runPendingAction() {
        guard let action = pendingAction else { return }
        pendingAction = nil
        switch action {
        case let .open(feature):
            open(feature)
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
    let artwork: ArtworkSlot
    let topInset: CGFloat
    let onMenu: () -> Void
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Color.clear fixes the band's size; the fill-scaled artwork is drawn
            // into it, so artwork of any aspect ratio cannot widen the layout.
            Color.clear
                .frame(height: 260 + topInset)
                .overlay { ArtworkImage(slot: artwork) }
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
                .font(DBFont.body(.subheadline))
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
            .font(DBFont.body(.footnote).weight(.semibold))
            .foregroundStyle(DBColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("home.date")
    }
}

// MARK: - Prayers

private extension DailyPrayer {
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

/// A single Home summary for today’s prayers.
private struct PrayerNamesStrip: View {
    let times: [DailyPrayer: Date]?
    let zone: TimeZone
    let completed: Set<DailyPrayer>
    let onOpenPrayer: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: onOpenPrayer) {
            VStack(alignment: .leading, spacing: DBSpacing.md) {
                headerLayout {
                    SectionHeader(title: "Today's prayers", subtitle: "\(completed.count) of 5 logged")
                    TagPill(text: times == nil ? "Times unavailable" : "Calculated locally")
                }
                LazyVGrid(columns: columns, spacing: DBSpacing.sm) {
                    ForEach(DailyPrayer.allCases) { prayer in
                        VStack(spacing: DBSpacing.xs) {
                            Image(systemName: completed.contains(prayer) ? "checkmark.circle.fill" : prayer.systemImage)
                                .font(.body)
                                .foregroundStyle(completed.contains(prayer) ? DBColor.textAccent : DBColor.plum)
                            Text(prayer.title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(DBColor.textPrimary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            if let time = times?[prayer] {
                                Text(time, format: Date.FormatStyle(date: .omitted, time: .shortened, timeZone: zone))
                                    .font(.caption2)
                                    .foregroundStyle(DBColor.textSecondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .padding(.vertical, DBSpacing.sm)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(completed.contains(prayer) ? DBColor.antiqueGold.opacity(0.32) : DBColor.card, in: RoundedRectangle(cornerRadius: DBRadius.chip, style: .continuous))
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
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens Prayer.")
        .accessibilityIdentifier("home.prayers")
    }

    /// At larger text sizes five chips in a row cannot fit "Maghrib".
    private var columns: [GridItem] {
        let count = switch dynamicTypeSize {
        case _ where dynamicTypeSize.isAccessibilitySize: 2
        case .xxLarge, .xxxLarge: 3
        default: DailyPrayer.allCases.count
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
    nonisolated private static let passages: [QuranVerseID] = [
        .init(surah: 94, verse: 5), .init(surah: 13, verse: 28),
        .init(surah: 2, verse: 152), .init(surah: 2, verse: 153),
        .init(surah: 65, verse: 3)
    ]
    @State private var verses: [QuranVerse] = []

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
                if !verses.isEmpty {
                    let day = Calendar.current.ordinality(of: .day, in: .era, for: context.date) ?? 0
                    let verse = verses[day % verses.count]
                    Divider()
                    Text(verse.translation)
                        .font(DBFont.body())
                    Text("Quran \(verse.id.surah):\(verse.id.verse) · Pickthall")
                        .font(.caption)
                        .foregroundStyle(DBColor.textSecondary)
                }
            }
            .dbCard(background: DBColor.peach.opacity(0.7))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("home.encouragement")
        }
        .task {
            guard verses.isEmpty else { return }
            verses = await Task.detached(priority: .utility) {
                guard let corpus = try? QuranCorpus.bundled() else { return [QuranVerse]() }
                return Self.passages.compactMap { corpus.verse($0) }
            }.value
        }
    }
}

private struct QuickAccessGrid: View {
    let features: [Feature]
    let onOpen: (Feature) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: DBSpacing.md) {
            SectionHeader(title: "Your spaces")
            LazyVGrid(columns: columns, spacing: DBSpacing.md) {
                ForEach(features) { feature in
                    Button { onOpen(feature) } label: {
                        FeatureTile(feature: feature)
                            .contentShape(.interaction, Rectangle())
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
                .allowsHitTesting(false)
        )
        .contentShape(.interaction, Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(feature.title)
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
                .font(DBFont.body(.subheadline))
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
            Text("Deen Buddy keeps your personal data private. Your iPhone backups may include it.")
        } icon: {
            Image(systemName: "lock.fill")
        }
        .font(.footnote)
        .foregroundStyle(DBColor.textSecondary)
        .frame(maxWidth: .infinity, alignment: .center)
        .multilineTextAlignment(.center)
    }
}
