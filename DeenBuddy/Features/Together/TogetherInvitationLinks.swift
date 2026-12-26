// DeenBuddy/Features/Together/TogetherInvitationLinks.swift
import DeenBuddyKit
import Foundation

enum TogetherInvitationLinks {
    static let host: String? = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "DeenBuddyInvitationHost") as? String,
              value.range(of: #"^[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil else { return nil }
        return value
    }()

    static var development: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }
}
