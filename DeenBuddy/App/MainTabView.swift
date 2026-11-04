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
            NavigationStack { UpcomingFeatureView(feature: .prayer) }
        case .quran:
            NavigationStack { UpcomingFeatureView(feature: .quran) }
        case .duas:
            NavigationStack { UpcomingFeatureView(feature: .duas) }
        case .together:
            TogetherView()
        }
    }
}
