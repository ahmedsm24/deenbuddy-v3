// DeenBuddy/Features/Reminders/ReminderSettingsView.swift
import DeenBuddyKit
import SwiftUI
import UserNotifications
import UIKit

@MainActor
struct ReminderSettingsView: View {
    static let requestID = "deenbuddy.local.daily"
    @Environment(AppModel.self) private var model
    @State private var enabled = false
    @State private var time = Date()
    @State private var saved: ReminderPreference?
    @State private var available = false
    @State private var working = false
    @State private var issue: String?

    @State private var prayerAlerts = PrayerReminderPreference()

    @State private var nextAlert: Date?
    @State private var loadedPrayerAlerts = PrayerReminderPreference()

    var body: some View {
        Form {
            Section {
                Toggle("Daily reminder", isOn: $enabled)
                if enabled { DatePicker("Remind me at", selection: $time, displayedComponents: .hourAndMinute) }
                Button("Save reminder preferences") { Task { await apply() } }
            } header: {
                Text("Remembrance reminder")
            } footer: {
                Text("The reminder uses your iPhone’s local time. Its notification contains no prayer history or private entries.")
            }
            .disabled(!available || working)
            Section {
                Toggle("Makkah adhan at prayer time", isOn: $prayerAlerts.adhan)
                Toggle("10 minutes before iqamah", isOn: $prayerAlerts.beforeIqamah)
                if prayerAlerts.beforeIqamah {
                    ForEach(DailyPrayer.allCases) { prayer in
                        Picker(prayer.title, selection: Binding(
                            get: { prayerAlerts.iqamahOffsets[prayer] ?? -1 },
                            set: { prayerAlerts.iqamahOffsets[prayer] = $0 < 0 ? nil : $0 }
                        )) {
                            Text("Off").tag(-1)
                            ForEach(0...120, id: \.self) { Text("\($0) min after adhan").tag($0) }
                        }
                    }
                }
                if let nextAlert {
                    LabeledContent("Next alert", value: nextAlert.formatted(date: .abbreviated, time: .shortened))
                } else {
                    Text("No prayer alerts scheduled").font(.footnote)
                }
                Link("Makkah adhan · Seyfula Islam (CC BY 3.0)",
                     destination: URL(string: "https://commons.wikimedia.org/wiki/File:Adhan,_Great_Mosque_of_Mecca_-_Jan_21,_2013.webm")!)
            } header: {
                Text("Prayer alerts")
            } footer: {
                Text("Use your mosque’s iqamah schedule. Alerts use your saved prayer location. Open Deen Buddy every few days to refresh them. The adhan alert plays a short excerpt.")
            }
            .disabled(!available || working)
            if let issue {
                Section {
                    Text(issue)
                    Button("Reload saved reminder", action: load)
                        .disabled(working)
                }
            }
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            load()
            Task { await refreshNextAlert() }
        }
        .onChange(of: prayerAlerts) { _, updated in
            guard available, updated != loadedPrayerAlerts else { return }
            Task { await savePrayerAlerts() }
        }
    }

    private func load() {
        do {
            saved = try model.personalStore.load(ReminderPreference.self)
            loadedPrayerAlerts = try model.personalStore.load(PrayerReminderPreference.self) ?? PrayerReminderPreference()
            prayerAlerts = loadedPrayerAlerts
            let current = Calendar.current
            let stored = saved?.time
            let hour = stored?.hour ?? 20
            let minute = stored?.minute ?? 0
            guard let valid = ReminderTime(hour: hour, minute: minute) else {
                available = false
                issue = "The saved reminder time is invalid."
                return
            }
            time = current.date(bySettingHour: valid.hour, minute: valid.minute, second: 0, of: Date()) ?? Date()
            enabled = saved?.enabled ?? false
            available = true
            issue = nil
        } catch {
            available = false
            issue = "Reminder preferences couldn’t be loaded. The original data is kept."
        }
    }

    private func apply() async {
        guard available, !working else { return }
        working = true
        issue = nil
        defer { working = false }
        let selected = Calendar.current.dateComponents([.hour, .minute], from: time)
        guard let hour = selected.hour, let minute = selected.minute,
              let clock = ReminderTime(hour: hour, minute: minute) else { return }
        let next = ReminderPreference(enabled: enabled, time: clock)
        let center = UNUserNotificationCenter.current()
        let generation = model.dataGeneration

        do {
            if next.enabled {
                let permission = try await center.requestAuthorization(options: [.alert, .sound])
                guard permission else {
                    issue = "Notifications are off in iPhone Settings."
                    return
                }
            }
            guard generation == model.dataGeneration else { return }
            try model.personalStore.save(next)
            do {
                if next.enabled {
                    let content = UNMutableNotificationContent()
                    content.title = "Deen Buddy"
                    content.body = "Take a quiet moment for remembrance."
                    content.sound = .default
                    let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
                    try await center.add(UNNotificationRequest(identifier: Self.requestID, content: content, trigger: trigger))
                    guard generation == model.dataGeneration else {
                        Self.clearScheduledReminder()
                        return
                    }
                } else {
                    Self.clearScheduledReminder()
                }
                saved = next
            } catch {
                guard generation == model.dataGeneration else { return }
                do {
                    if let saved {
                        try model.personalStore.save(saved)
                    } else {
                        try model.personalStore.delete(ReminderPreference.self)
                    }
                    issue = "The reminder could not be scheduled. Previous preferences were kept."
                } catch {
                    issue = "The reminder and saved settings could not be reconciled. Check iPhone Settings and try again."
                }
            }
        } catch {
            issue = "The reminder couldn’t be saved. Try again when storage and permissions are available."
        }
    }

    private func savePrayerAlerts() async {
        working = true
        defer { working = false }
        issue = nil
        let generation = model.dataGeneration
        do {
            let needsPermission = prayerAlerts.adhan || prayerAlerts.beforeIqamah
            let allowed = needsPermission
                ? try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
                : true
            guard model.dataGeneration == generation else { return }
            try model.personalStore.save(prayerAlerts)
            loadedPrayerAlerts = prayerAlerts
            try await PrayerAlerts.refresh(model)
            await refreshNextAlert()
            if !allowed {
                issue = "Allow notifications in iPhone Settings to use prayer alerts."
            } else if needsPermission, try model.personalStore.load(PrayerPreference.self)?.location == nil {
                issue = "Set a location in Prayer settings to schedule these alerts."
            }
        } catch {
            issue = "Prayer alerts could not be updated. Try saving again."
        }
    }

    private func refreshNextAlert() async {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        nextAlert = pending.filter { $0.identifier.hasPrefix(PrayerAlerts.prefix) }
            .compactMap { ($0.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate() }.min()
    }

    static func clearScheduledReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [requestID])
        center.removeDeliveredNotifications(withIdentifiers: [requestID])
    }
}

@MainActor
enum PrayerAlerts {
    nonisolated static let prefix = "deenbuddy.prayer."
    private static var revision = 0

    static func clear() {
        revision += 1
        let request = revision
        Task {
            await removeCurrent(if: request)
            let center = UNUserNotificationCenter.current()
            let delivered = await center.deliveredNotifications()
            guard request == revision else { return }
            center.removeDeliveredNotifications(withIdentifiers: delivered.map(\.request.identifier).filter { $0.hasPrefix(prefix) })
        }
    }

    private static func removeCurrent(if request: Int) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        guard request == revision else { return }
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })
    }

    static func refresh(_ model: AppModel) async throws {
        revision += 1
        let request = revision
        let settings = try model.personalStore.load(PrayerReminderPreference.self) ?? PrayerReminderPreference()
        let prayer = try model.personalStore.load(PrayerPreference.self) ?? PrayerPreference()
        await removeCurrent(if: request)
        guard request == revision, settings.adhan || settings.beforeIqamah, prayer.location != nil else { return }

        let center = UNUserNotificationCenter.current()
        let authorization = await center.notificationSettings().authorizationStatus
        guard authorization == .authorized || authorization == .provisional else { return }
        let zone = prayer.timeZone(fallback: .current)
        let now = Date()
        let today = LogicalDay(date: now, timeZone: zone)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let soundAvailable = Bundle.main.url(forResource: "MakkahAdhan", withExtension: "caf") != nil

        for offset in 0..<6 {
            let day = today.adding(days: offset)
            guard let times = PrayerCalculation.times(for: day, preferences: prayer) else { continue }
            for name in DailyPrayer.allCases {
                guard let time = times[name] else { continue }
                let alerts: [(String, Date?, String, UNNotificationSound)] = [
                    ("adhan", settings.adhan ? time : nil,
                     "It’s time for \(name.title). Give yourself a quiet moment to turn to Allah.",
                     soundAvailable ? UNNotificationSound(named: .init(rawValue: "MakkahAdhan.caf")) : .default),
                    ("iqamah", settings.iqamahReminder(for: name, adhanAt: time),
                     "About 10 minutes until your planned \(name.title) iqamah. Take a breath and get ready at your own pace.", .default)
                ]
                for (kind, date, message, sound) in alerts {
                    guard let date, date > now else { continue }
                    guard request == revision, !Task.isCancelled else { return }
                    let content = UNMutableNotificationContent()
                    content.title = "Deen Buddy"
                    content.body = message
                    content.sound = sound
                    if kind == "adhan" {
                        content.categoryIdentifier = "prayer.check-in"
                        content.userInfo = ["prayer": name.rawValue, "year": day.year, "month": day.month, "day": day.day]
                    }
                    var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
                    parts.timeZone = zone
                    let id = prefix + "\(request).\(day.year)-\(day.month)-\(day.day).\(name.rawValue).\(kind)"
                    let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                    try await center.add(.init(identifier: id, content: content, trigger: trigger))
                    if request != revision {
                        center.removePendingNotificationRequests(withIdentifiers: [id])
                        return
                    }
                }
            }
        }
    }
}


@MainActor
final class PrayerNotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    private weak var model: AppModel?
    private var pending: [(DailyPrayer, LogicalDay)] = []

    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let action = UNNotificationAction(identifier: "prayer.mark", title: "Mark prayed",
                                          options: [.foreground, .authenticationRequired])
        center.setNotificationCategories([UNNotificationCategory(identifier: "prayer.check-in",
                                                                  actions: [action], intentIdentifiers: [])])
        return true
    }

    func attach(_ model: AppModel) {
        self.model = model
        for (prayer, day) in pending { mark(prayer, on: day, model: model) }
        pending.removeAll()
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        notification.request.identifier.hasPrefix(PrayerAlerts.prefix) ? [.banner, .sound] : []
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == "prayer.mark" else { return }
        let info = response.notification.request.content.userInfo
        guard let raw = info["prayer"] as? String, let prayer = DailyPrayer(rawValue: raw),
              let year = info["year"] as? Int, let month = info["month"] as? Int,
              let number = info["day"] as? Int, let day = LogicalDay(year: year, month: month, day: number) else { return }
        await record(prayer, on: day)
    }

    private func record(_ prayer: DailyPrayer, on day: LogicalDay) {
        if let model { mark(prayer, on: day, model: model) }
        else { pending.append((prayer, day)) }
    }

    private func mark(_ prayer: DailyPrayer, on day: LogicalDay, model: AppModel) {
        do {
            let excusals = try model.personalStore.load(ExcusalLog.self) ?? ExcusalLog()
            guard !excusals.isExcused(day, for: .prayerTracking) else { return }
            try model.updatePrayerLog { history in
                if !history.completions(for: day).contains(prayer) { history.toggle(prayer, on: day) }
            }
        } catch {
            model.retryStorage()
        }
    }
}
