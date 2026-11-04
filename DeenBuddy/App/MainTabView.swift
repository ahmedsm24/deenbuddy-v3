import DeenBuddyKit
import SwiftUI

struct MainTabView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        TabView(selection: $model.selectedTab) {
            ForEach(AppTab.allCases) { tab in
                content(for: tab)
                    .tabItem { Label(tab.title, systemImage: tab.systemImage) }
                    .tag(tab)
            }
        }
    }

    @ViewBuilder
    private func content(for tab: AppTab) -> some View {
        switch tab {
        case .home:
            HomeDashboardView()
        case .prayer:
            UpcomingTab(feature: .prayer)
        case .quran:
            UpcomingTab(feature: .quran)
        case .duas:
            UpcomingTab(feature: .duas)
        case .together:
            TogetherView()
        }
    }
}

/// A tab whose feature arrives in a later checkpoint. The screen carries its
/// own title, so the empty navigation bar is hidden.
private struct UpcomingTab: View {
    let feature: Feature

    var body: some View {
        NavigationStack {
            UpcomingFeatureView(feature: feature)
                .toolbar(.hidden, for: .navigationBar)
        }
    }
}
