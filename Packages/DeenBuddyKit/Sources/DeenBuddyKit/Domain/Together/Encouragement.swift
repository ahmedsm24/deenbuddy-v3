import Foundation

/// Predefined supportive messages (section 7.7). Partners pick from this list;
/// there is no free-text messaging.
public enum EncouragementTemplate: String, Codable, CaseIterable, Sendable {
    case proudOfYou
    case keepGoing
    case makingDua
    case mashaAllah
    case thinkingOfYou
    case tomorrowTogether

    public var text: String {
        switch self {
        case .proudOfYou: "Proud of you today."
        case .keepGoing: "Keep going. You're doing beautifully."
        case .makingDua: "Making dua for you."
        case .mashaAllah: "MashaAllah, what lovely consistency."
        case .thinkingOfYou: "Thinking of you. Take it gently today."
        case .tomorrowTogether: "No pressure. We'll pick it up together tomorrow."
        }
    }
}

public struct EncouragementMessage: Codable, Hashable, Sendable, Identifiable {
    public let id: UUID
    public let template: EncouragementTemplate
    public let sender: ParticipantID
    public let sentAt: Date

    public init(id: UUID = UUID(), template: EncouragementTemplate, sender: ParticipantID, sentAt: Date) {
        self.id = id
        self.template = template
        self.sender = sender
        self.sentAt = sentAt
    }
}
