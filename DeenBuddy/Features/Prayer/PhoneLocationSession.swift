// DeenBuddy/Features/Prayer/PhoneLocationSession.swift
import Combine
import CoreLocation
import DeenBuddyKit
import Foundation

@MainActor
final class PhoneLocationSession: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var wantsCompass = false
    private var waiting = false
    @Published private(set) var position: GeoPoint?
    @Published private(set) var heading: Double?
    @Published private(set) var headingAccuracy: Double?
    @Published private(set) var status = "Location has not been requested."

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.headingFilter = 2
        manager.headingOrientation = .portrait
    }

    func start(compass: Bool) {
        stop()
        wantsCompass = compass
        waiting = true
        position = nil
        heading = nil
        headingAccuracy = nil
        updateAuthorization()
    }

    func stop() {
        waiting = false
        wantsCompass = false
        manager.stopUpdatingLocation()
        manager.stopUpdatingHeading()
        manager.dismissHeadingCalibrationDisplay()
        heading = nil
        headingAccuracy = nil
    }

    private func updateAuthorization() {
        guard waiting || wantsCompass else { return }
        switch manager.authorizationStatus {
        case .notDetermined:
            status = "Waiting for location permission."
            manager.requestWhenInUseAuthorization()
        case .restricted, .denied:
            stop()
            position = nil
            status = "Location is unavailable. Enter coordinates manually or allow location in iPhone Settings."
        case .authorizedAlways, .authorizedWhenInUse:
            status = "Getting a location…"
            if wantsCompass && CLLocationManager.headingAvailable() {
                manager.startUpdatingLocation()
                manager.startUpdatingHeading()
            } else {
                manager.requestLocation()
            }
        @unknown default:
            status = "Location authorization could not be determined."
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        updateAuthorization()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard waiting || wantsCompass,
              let location = locations.last(where: {
                  $0.horizontalAccuracy >= 0 && abs($0.timestamp.timeIntervalSinceNow) < 180
              }),
              let point = GeoPoint(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude) else {
            if waiting && !wantsCompass { status = "A recent location could not be obtained. Try again." }
            return
        }
        position = point
        waiting = false
        status = wantsCompass && !CLLocationManager.headingAvailable()
            ? "This device does not provide compass heading. Use the true-north bearing."
            : "Location available."
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading reading: CLHeading) {
        guard wantsCompass else { return }
        headingAccuracy = reading.headingAccuracy.isFinite && reading.headingAccuracy >= 0 ? reading.headingAccuracy : nil
        guard abs(reading.timestamp.timeIntervalSinceNow) < 30,
              (0..<360).contains(reading.trueHeading),
              (0...25).contains(reading.headingAccuracy) else {
            heading = nil
            return
        }
        heading = reading.trueHeading
    }

    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool {
        wantsCompass && (headingAccuracy ?? 180) > 25
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard waiting || wantsCompass else { return }
        if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            stop()
            position = nil
            status = "Location permission is unavailable. Check iPhone Settings or use manual coordinates."
        } else {
            if !wantsCompass { waiting = false }
            status = "A recent location could not be obtained. Try again or use manual coordinates."
        }
    }
}
