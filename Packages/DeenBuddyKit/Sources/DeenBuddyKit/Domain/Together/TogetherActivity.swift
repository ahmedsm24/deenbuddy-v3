// Packages/DeenBuddyKit/Sources/DeenBuddyKit/Domain/Together/TogetherActivity.swift
import Foundation

/// Only explicit Together UI actions can construct these plaintext payloads.
/// No personal journal, prayer log, or record type can enter this wire format.
public enum TogetherAction: Codable, Equatable, Sendable {
    case proposal(title: String, category: TogetherCategory, starts: LogicalDay, days: Int?)
    case accept(proposalId: String, category: TogetherCategory, day: LogicalDay)
    case checkIn(proposalId: String, category: TogetherCategory, day: LogicalDay)
    case encouragement(EncouragementTemplate)

    public var category: TogetherCategory {
        switch self {
        case .proposal(_, let category, _, _), .accept(_, let category, _), .checkIn(_, let category, _): category
        case .encouragement: .encouragement
        }
    }

    public var isAnchor: Bool {
        switch self {
        case .proposal, .accept: true
        case .checkIn, .encouragement: false
        }
    }

    public var isValid: Bool {
        switch self {
        case .proposal(let title, let category, _, let days):
            !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && title.count <= 60 &&
            title.utf8.count <= 240 && !title.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) &&
            ((category == .habits && days == nil) || (category == .challenges && (days == 7 || days == 30)))
        case .accept(let id, let category, _), .checkIn(let id, let category, _):
            Self.isCanonicalID(id) && category != .encouragement
        case .encouragement: true
        }
    }

    public static func isCanonicalID(_ value: String) -> Bool {
        UUID(uuidString: value)?.uuidString.lowercased() == value
    }
}

public struct TogetherActivity {
    public struct Event {
        public let id: String
        public let authorId: String
        public let action: TogetherAction

        public init(id: String, authorId: String, action: TogetherAction) {
            self.id = id
            self.authorId = authorId
            self.action = action
        }
    }

    public struct Item: Identifiable {
        public let id: String
        public let title: String
        public let category: TogetherCategory
        public let authorId: String
        public fileprivate(set) var starts: LogicalDay
        public let days: Int?
        public fileprivate(set) var accepted = false
        fileprivate var checkIns: [LogicalDay: Set<String>] = [:]

        public func canCheckIn(_ day: LogicalDay) -> Bool {
            accepted && day >= starts && (days.map { starts.days(until: day) < $0 } ?? true)
        }

        public func checkedIn(_ actor: String, on day: LogicalDay) -> Bool {
            checkIns[day]?.contains(actor) == true
        }

        public var jointDays: Int { checkIns.values.filter { $0.count == 2 }.count }

        public func streak(through today: LogicalDay) -> Int {
            var day = today
            if checkIns[day]?.count != 2 { day = day.adding(days: -1) }
            var result = 0
            while result < checkIns.count && checkIns[day]?.count == 2 {
                result += 1
                day = day.adding(days: -1)
            }
            return result
        }
    }

    public private(set) var items: [Item] = []
    public private(set) var encouragement: [Event] = []

    /// The caller supplies authenticated, server-cursor order. The reducer
    /// deduplicates deliveries and accepts check-ins only after the peer accepts.
    public init(events: [Event], participants: Set<String>, today: LogicalDay) {
        guard participants.count == 2 else { return }
        var seen: Set<String> = []
        var indices: [String: Int] = [:]
        for event in events where participants.contains(event.authorId) && TogetherAction.isCanonicalID(event.id)
            && event.action.isValid && seen.insert(event.id).inserted {
            switch event.action {
            case .proposal(let title, let category, let starts, let days):
                guard starts <= today.adding(days: 1) else { continue }
                indices[event.id] = items.count
                items.append(Item(id: event.id, title: title, category: category, authorId: event.authorId,
                                  starts: starts, days: days))
            case .accept(let id, let category, let day):
                guard let i = indices[id], items[i].category == category, items[i].authorId != event.authorId,
                      !items[i].accepted, day <= today else { continue }
                if items[i].days != nil { items[i].starts = max(items[i].starts, day) }
                items[i].accepted = true
            case .checkIn(let id, let category, let day):
                guard let i = indices[id], items[i].category == category, day <= today, items[i].canCheckIn(day) else { continue }
                items[i].checkIns[day, default: []].insert(event.authorId)
            case .encouragement:
                encouragement.append(event)
            }
        }
    }
}
