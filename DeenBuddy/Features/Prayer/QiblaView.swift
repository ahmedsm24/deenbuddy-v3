// DeenBuddy/Features/Prayer/QiblaView.swift
import DeenBuddyKit
import SwiftUI

@MainActor
struct QiblaView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var session = PhoneLocationSession()
    @State private var savedPoint: GeoPoint?
    @State private var usesDeviceLocation = false

    private var point: GeoPoint? { usesDeviceLocation ? session.position : savedPoint }
    private var bearing: Double? { point.flatMap(PrayerCalculation.qiblaBearing(from:)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: DBSpacing.lg) {
                SectionHeader(title: "Qibla", subtitle: "Find the direction of the Kaaba.")
                if let bearing {
                    Text("\(bearing.formatted(.number.precision(.fractionLength(1))))° from true north")
                        .font(DBFont.display(.title2))
                        .accessibilityIdentifier("qibla.bearing")
                    if let heading = session.heading, usesDeviceLocation {
                        Image(systemName: "location.north.circle.fill")
                            .font(.system(size: 106))
                            .rotationEffect(.degrees(PrayerCalculation.relativeBearing(bearing, trueHeading: heading)))
                            .frame(maxWidth: .infinity)
                            .accessibilityLabel("Qibla direction")
                    } else if usesDeviceLocation {
                        Text("Waiting for a reliable true-north heading. You can use the numerical bearing in the meantime.")
                    } else {
                        Text("Use the numerical bearing with a true-north compass.")
                    }
                } else if point != nil {
                    Text("A stable bearing is unavailable this close to the Kaaba.")
                } else {
                    Text("Use your current location, or enter coordinates in Prayer settings for a manual bearing.")
                }
                Button("Use current location and compass") {
                    usesDeviceLocation = true
                    session.start(compass: true)
                }
                .buttonStyle(.dbPrimary)
                if usesDeviceLocation {
                    Text(session.status)
                    Text("Hold your iPhone flat away from magnets and metal. Follow the iPhone’s calibration prompt if it appears.")
                        .foregroundStyle(DBColor.textSecondary)
                    if let accuracy = session.headingAccuracy {
                        Text("Heading uncertainty: ±\(accuracy.formatted(.number.precision(.fractionLength(0))))°")
                    }
                    if savedPoint != nil {
                        Button("Use saved Prayer coordinates") {
                            session.stop()
                            usesDeviceLocation = false
                        }
                        .buttonStyle(.dbSecondary)
                    }
                }
            }
            .dbCard()
            .padding(DBSpacing.lg)
        }
        .background(DBColor.ivory.ignoresSafeArea())
        .navigationTitle("Qibla")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            savedPoint = (try? model.personalStore.load(PrayerPreference.self))?.location
        }
        .onDisappear(perform: stopCompass)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { stopCompass() }
        }
    }

    private func stopCompass() {
        session.stop()
        usesDeviceLocation = false
    }
}
