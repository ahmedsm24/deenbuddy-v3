// DeenBuddy/App/DeenBuddyApp.swift
import Combine
import DeenBuddyKit
import SwiftUI
import UIKit
import UserNotifications

@main
struct DeenBuddyApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @UIApplicationDelegateAdaptor(PrayerNotificationDelegate.self) private var prayerNotifications
    @State private var model: AppModel?

    var body: some Scene {
        WindowGroup {
            Group {
                if let model {
                    RootView().environment(model)
                } else {
                    ContentUnavailableView {
                        Label("Storage unavailable", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("Deen Buddy needs its saved data to open. Unlock your iPhone and try again.")
                    } actions: {
                        Button("Try again", action: openStorage)
                            .buttonStyle(.borderedProminent)
                    }
                    .accessibilityIdentifier("storage.unavailable")
                }
            }
            .task { openStorage() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { openStorage() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.protectedDataDidBecomeAvailableNotification)) { _ in
                if let model {
                    model.retryStorage()
                } else {
                    openStorage()
                }
            }
        }
    }

    private func openStorage() {
        guard model == nil, UIApplication.shared.isProtectedDataAvailable else { return }
        do {
            let configuration = try LaunchConfiguration.current()
            let stack = LocalDataStack(rootDirectory: configuration.dataRoot)
            try stack.prepareRoot()
            let opened = AppModel(dataStack: stack)
            prayerNotifications.attach(opened)
            model = opened
        } catch {
            // Leave the retry screen visible until the persistent store opens.
        }
    }
}
