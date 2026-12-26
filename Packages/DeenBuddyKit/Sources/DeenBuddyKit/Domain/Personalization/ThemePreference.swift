// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Personalization/ThemePreference.swift
import Foundation

public enum AppTheme: String, Codable, CaseIterable, Identifiable, Sendable {
    case warmIvory
    case nightSanctuary

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .warmIvory: "Warm Ivory"
        case .nightSanctuary: "Night Sanctuary"
        }
    }
}

public struct ThemePreference: PrivateRecord, Equatable {
    public static let recordKey = "personalization.theme"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public var theme: AppTheme

    public init(theme: AppTheme) {
        self.theme = theme
    }
}
