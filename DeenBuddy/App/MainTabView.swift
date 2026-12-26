// DeenBuddy/App/MainTabView.swift
import DeenBuddyKit
import SwiftUI

@MainActor
struct MainTabView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var quranAudio = QuranAudioPlayer()
    @Binding var incomingInvitation: TogetherInvitation?

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                content(for: tab)
                    .tabItem { Label(tab.title, systemImage: tab.systemImage) }
                    .tag(tab)
            }
        }
        .font(DBFont.body())
        .environmentObject(quranAudio)
        .task(id: scenePhase) {
            if scenePhase == .active { try? await PrayerAlerts.refresh(model) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { quranAudio.persist() }
        }
        .onDisappear { quranAudio.teardown() }

    }

    @ViewBuilder
    private func content(for tab: AppTab) -> some View {
        switch tab {
        case .home:
            HomeDashboardView()
        case .quran:
            NavigationStack { FeatureDestination(feature: .quran) }
        case .together:
            TogetherView(incoming: $incomingInvitation)
        case .aiCompanion:
            NavigationStack { CompanionView() }
        case .more:
            NavigationStack { SpacesView(kind: .more) }
        }
    }
}

struct FeatureDestination: View {
    let feature: Feature

    var body: some View {
        switch feature {
        case .quran: QuranLibraryView()
        case .dhikr: DhikrView()
        case .journal: PrivateEntriesView(kind: .journal)
        case .prayer: PrayerView()
        case .qibla: QiblaView()
        case .duas: DuasView()
        case .aiCompanion: CompanionView()
        case .forYou: ForYouView()
        case .moments: SpacesView(kind: .moments)
        case .silversCorner: SilverCornerView()
        default: UpcomingFeatureView(feature: feature)
        }
    }
}
