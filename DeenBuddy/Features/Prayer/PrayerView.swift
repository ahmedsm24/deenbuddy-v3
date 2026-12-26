// DeenBuddy/Features/Prayer/PrayerView.swift
import DeenBuddyKit
import SwiftUI

@MainActor
struct PrayerView: View {
    @Environment(AppModel.self) private var model
    @State private var preferences = PrayerPreference()
    @State private var history = PrayerHistory()
    @State private var excusals = ExcusalLog()
    @State private var selectedDate = Date()
    @State private var issue: String?
    @State private var ready = false
    @State private var showSettings = false

    private var zone: TimeZone { preferences.timeZone(fallback: .current) }
    private var day: LogicalDay { LogicalDay(date: selectedDate, timeZone: zone) }
    private var excused: Bool { excusals.isExcused(day, for: .prayerTracking) }

    var body: some View {
        List {
            if let issue {
                Section {
                    Text(issue)
                    Button("Reload saved prayer data", action: load)
                }
            }
            Section {
                DatePicker("Prayer date", selection: $selectedDate, in: ...Date(), displayedComponents: .date)
                let times = PrayerCalculation.times(for: day, preferences: preferences)
                ForEach(DailyPrayer.allCases) { prayer in
                    let checked = history.completions(for: day).contains(prayer)
                    HStack {
                        VStack(alignment: .leading) {
                            Text(prayer.title).font(.headline)
                            if let time = times?[prayer] {
                                Text(time, format: Date.FormatStyle(date: .omitted, time: .shortened, timeZone: zone))
                                    .foregroundStyle(DBColor.textSecondary)
                            } else {
                                Text("Time unavailable").foregroundStyle(DBColor.textSecondary)
                            }
                        }
                        Spacer()
                        Button {
                            toggle(prayer)
                        } label: {
                            Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(checked ? DBColor.textAccent : DBColor.textSecondary)
                                .frame(minWidth: 44, minHeight: 44)
                                .accessibilityLabel(checked ? "Undo \(prayer.title) check-in" : "Mark \(prayer.title) complete")
                        }
                        .buttonStyle(.borderless)
                        .disabled(!ready || excused)
                    }
                    .listRowBackground(checked ? DBColor.antiqueGold.opacity(0.32) : DBColor.card)
                }
            } header: {
                Text("Prayer times and check-ins")
            } footer: {
                Text(preferences.location == nil
                     ? "Set your location to calculate times. You can still log prayers."
                     : "Calculated using \(preferences.method.title). Follow your local mosque when its schedule differs.")
            }

            Section("Optional prayers") {
                ForEach(VoluntaryPrayer.allCases) { prayer in
                    let checked = history.completedOptional(prayer, on: day)
                    Button {
                        saveHistory { $0.toggleOptional(prayer, on: day) }
                    } label: {
                        Label(prayer.rawValue, systemImage: checked ? "checkmark.circle.fill" : "circle")
                    }
                    .accessibilityAddTraits(checked ? .isSelected : [])
                    .listRowBackground(checked ? DBColor.antiqueGold.opacity(0.32) : DBColor.card)
                    .disabled(!ready)
                }
            }
            Section("Private progress") {
                LabeledContent("Daily prayers logged", value: "\(history.completions(for: day).count) of 5")
                if !excused {
                    let unlogged = DailyPrayer.allCases.filter { !history.completions(for: day).contains($0) }
                    if !unlogged.isEmpty { Text("Still to review: " + unlogged.map(\.title).joined(separator: ", ")) }
                }
                LabeledContent("Check-ins in the last 7 days", value: history.count(
                    last: 7, through: LogicalDay(date: Date(), timeZone: zone), excusals: excusals
                ).formatted())
                if excused {
                    Text("Excused for this day").foregroundStyle(DBColor.textSecondary)
                }
                Button(excused ? "Remove excusal for this day" : "Excuse this day") { toggleExcusal() }
                    .disabled(!ready)
            }
        }
        .scrollContentBackground(.hidden)
        .background(DBColor.ivory.ignoresSafeArea())
        .environment(\.timeZone, zone)
        .navigationTitle("Prayer")
        .accessibilityIdentifier("prayer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Calculation settings", systemImage: "slider.horizontal.3") { showSettings = true }
                .disabled(!ready)
        }
        .sheet(isPresented: $showSettings) {
            PrayerSettingsView(preferences: preferences) { next in
                try model.personalStore.save(next)
                preferences = next
                Task { try? await PrayerAlerts.refresh(model) }
            }
        }
        .onAppear(perform: load)
        .onChange(of: model.prayerLogRevision) { _, _ in load() }
    }

    private func load() {
        do {
            preferences = try model.personalStore.load(PrayerPreference.self) ?? PrayerPreference()
            history = try model.personalStore.load(PrayerHistory.self) ?? PrayerHistory()
            excusals = try model.personalStore.load(ExcusalLog.self) ?? ExcusalLog()
            issue = nil
            ready = true
        } catch {
            ready = false
            issue = "Saved prayer data is unavailable. The original data is kept."
        }
    }

    private func toggle(_ prayer: DailyPrayer) {
        guard ready, !excused else { return }
        saveHistory { $0.toggle(prayer, on: day) }
    }

    private func saveHistory(_ edit: (inout PrayerHistory) -> Void) {
        do {
            try model.updatePrayerLog(edit)
            load()
            issue = nil
        } catch {
            issue = "The prayer check-in couldn’t be saved."
        }
    }

    private func toggleExcusal() {
        guard ready else { return }
        var next = excusals
        if excused {
            next.excusals = next.excusals.flatMap { excusal -> [Excusal] in
                guard excusal.scope == .prayerTracking, excusal.contains(day) else { return [excusal] }
                var pieces: [Excusal] = []
                if excusal.firstDay < day {
                    pieces.append(Excusal(scope: .prayerTracking, firstDay: excusal.firstDay,
                                          lastDay: day.adding(days: -1), privateNote: excusal.privateNote))
                }
                if day < excusal.lastDay {
                    pieces.append(Excusal(scope: .prayerTracking, firstDay: day.adding(days: 1),
                                          lastDay: excusal.lastDay, privateNote: excusal.privateNote))
                }
                return pieces
            }
        } else {
            next.excusals.append(Excusal(scope: .prayerTracking, firstDay: day, lastDay: day))
        }
        do {
            try model.personalStore.save(next)
            excusals = next
            issue = nil
        } catch {
            issue = "The private excusal couldn’t be saved."
        }
    }
}

@MainActor
private struct PrayerSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var location = PhoneLocationSession()
    @State private var preferences: PrayerPreference
    @State private var latitude: String
    @State private var longitude: String
    @State private var issue: String?
    let save: (PrayerPreference) throws -> Void

    init(preferences: PrayerPreference, save: @escaping (PrayerPreference) throws -> Void) {
        _preferences = State(initialValue: preferences)
        _latitude = State(initialValue: preferences.location.map { String($0.latitude) } ?? "")
        _longitude = State(initialValue: preferences.location.map { String($0.longitude) } ?? "")
        self.save = save
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Method") {
                    Picker("Calculation method", selection: $preferences.method) {
                        ForEach(PrayerMethod.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Asr convention", selection: $preferences.asr) {
                        ForEach(AsrConvention.allCases) { Text($0.title).tag($0) }
                    }
                }
                Section {
                    TextField("Latitude", text: $latitude).keyboardType(.numbersAndPunctuation)
                    TextField("Longitude", text: $longitude).keyboardType(.numbersAndPunctuation)
                    Button("Use current location") { location.start(compass: false) }
                    Text(location.status).font(.footnote)
                    Picker("Time zone", selection: $preferences.timeZoneID) {
                        Text("iPhone time zone").tag(String?.none)
                        ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { id in
                            Text(id).tag(Optional(id))
                        }
                    }
                } header: {
                    Text("Location and time zone")
                } footer: {
                    Text("Coordinates are saved only on this iPhone when you tap Save. Leave both fields blank to clear the location.")
                }
                if let issue { Text(issue).foregroundStyle(DBColor.textAccent) }
            }
            .navigationTitle("Calculation settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: commit) }
            }
            .onChange(of: location.position) { _, value in
                if let value {
                    latitude = String(value.latitude)
                    longitude = String(value.longitude)
                    preferences.timeZoneID = nil
                }
            }
            .onDisappear { location.stop() }
        }
    }

    private func commit() {
        var next = preferences
        let lat = latitude.trimmingCharacters(in: .whitespacesAndNewlines)
        let lon = longitude.trimmingCharacters(in: .whitespacesAndNewlines)
        if lat.isEmpty && lon.isEmpty {
            next.location = nil
        } else if let north = Double(lat), let east = Double(lon), let point = GeoPoint(latitude: north, longitude: east) {
            next.location = point
        } else {
            issue = "Enter a latitude from −90 to 90 and a longitude from −180 to 180."
            return
        }

        do {
            try save(next)
            dismiss()
        } catch {
            issue = "Settings couldn’t be saved. Your changes are still here."
        }
    }
}
