// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personal/DhikrProgress.swift
import Foundation

public enum DhikrTarget: Int, CaseIterable, Codable, Identifiable, Sendable {
    case thirtyThree = 33
    case ninetyNine = 99
    case oneHundred = 100

    public var id: Int { rawValue }
}

public struct DhikrProgress: PrivateRecord, Equatable {
    public static let recordKey = "tracking.dhikr"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.privateHabits]

    public private(set) var target: DhikrTarget = .thirtyThree
    public private(set) var count: Int = 0
    public private(set) var completedSessions: Int = 0

    public init() {}

    public mutating func selectTarget(_ target: DhikrTarget) {
        guard self.target != target else { return }
        self.target = target
        count = 0
    }

    public mutating func increment() {
        guard (0..<target.rawValue).contains(count) else { return }
        count += 1
        if count == target.rawValue, completedSessions < Int.max { completedSessions += 1 }
    }

    public mutating func reset() {
        count = 0
    }
}
