import Foundation

public enum NameChoice: String, Codable, Sendable, CaseIterable, Identifiable {
    case shortName
    case fullName
    case custom

    public var id: String { rawValue }
}

/// How Deen Buddy addresses its user (section 3.2). Private, stored on device only.
public struct NamePreference: PrivateRecord, Equatable {
    public static let recordKey = "personalization.display-name"
    public static let schemaVersion = 1
    public static let dataCategories = [DataCategoryCatalog.personalPreferences]

    public static let fullName = "Hamna Tameez"
    public static let suggestedShortName = "Hamna"

    /// The first-launch default: the suggested short name.
    public static let initial = NamePreference(validatedChoice: .shortName, customName: nil)

    public let choice: NameChoice
    /// Present only when `choice == .custom`; always normalized and valid.
    public let customName: String?

    private init(validatedChoice: NameChoice, customName: String?) {
        self.choice = validatedChoice
        self.customName = customName
    }

    public static var shortName: NamePreference { NamePreference(validatedChoice: .shortName, customName: nil) }
    public static var full: NamePreference { NamePreference(validatedChoice: .fullName, customName: nil) }

    public static func custom(_ rawName: String) throws -> NamePreference {
        let name = try DisplayNameValidator.normalized(rawName)
        return NamePreference(validatedChoice: .custom, customName: name)
    }

    /// The preference a name picker currently describes. `customInput` is used
    /// only when `choice` is `.custom`.
    public static func resolve(choice: NameChoice, customInput: String) -> Result<NamePreference, DisplayNameValidationError> {
        switch choice {
        case .shortName:
            return .success(.shortName)
        case .fullName:
            return .success(.full)
        case .custom:
            do {
                return .success(try .custom(customInput))
            } catch let error as DisplayNameValidationError {
                return .failure(error)
            } catch {
                return .failure(.empty)
            }
        }
    }

    public var displayName: String {
        switch choice {
        case .shortName: Self.suggestedShortName
        case .fullName: Self.fullName
        case .custom: customName ?? Self.suggestedShortName
        }
    }

    private enum CodingKeys: String, CodingKey {
        case choice
        case customName
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let choice = try container.decode(NameChoice.self, forKey: .choice)
        switch choice {
        case .shortName, .fullName:
            self.init(validatedChoice: choice, customName: nil)
        case .custom:
            let raw = try container.decode(String.self, forKey: .customName)
            do {
                self = try .custom(raw)
            } catch {
                throw DecodingError.dataCorruptedError(
                    forKey: .customName,
                    in: container,
                    debugDescription: "Stored custom name failed validation"
                )
            }
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(choice, forKey: .choice)
        try container.encodeIfPresent(customName, forKey: .customName)
    }
}

public enum DisplayNameValidationError: Error, Equatable, Sendable {
    case empty
    case tooLong(maximum: Int)
}

public enum DisplayNameValidator {
    public static let maximumLength = 40

    /// Turns whitespace (including newlines) into single spaces, drops other
    /// control characters, and trims. Format characters such as the zero-width
    /// joiner and non-joiner are kept because emoji sequences and Urdu or Persian
    /// spellings depend on them. Length is counted in user-perceived characters.
    public static func normalized(_ raw: String) throws -> String {
        var spaced = String.UnicodeScalarView()
        for scalar in raw.unicodeScalars {
            if scalar.properties.isWhitespace {
                spaced.append(" ")
            } else if scalar.properties.generalCategory != .control {
                spaced.append(scalar)
            }
        }
        let collapsed = String(spaced)
            .split(separator: " ", omittingEmptySubsequences: true)
            .joined(separator: " ")

        guard !collapsed.isEmpty else {
            throw DisplayNameValidationError.empty
        }
        guard collapsed.count <= maximumLength else {
            throw DisplayNameValidationError.tooLong(maximum: maximumLength)
        }
        return collapsed
    }
}

public enum Greeting {
    public static func salaam(to name: String) -> String {
        "Assalamu Alaikum, \(name) 🌷"
    }
}
