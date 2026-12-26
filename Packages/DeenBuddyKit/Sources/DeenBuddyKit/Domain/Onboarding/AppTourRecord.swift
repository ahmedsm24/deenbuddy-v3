// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Onboarding/AppTourRecord.swift
import Foundation

public struct AppTourRecord: PrivateRecord, Equatable {
    public static let recordKey = "onboarding.app-tour"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]
    public let completedAt: Date

    public init(completedAt: Date) { self.completedAt = completedAt }
}
