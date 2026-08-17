import Foundation

struct PasswordPolicy: Equatable, Sendable {
    static let minimumLength = 8
    static let maximumLength = 128
    static let defaultLength = 20
    static let defaultSymbols = "!@#$%^&*()-_=+[]{};:,.?"
    static let websiteFriendlySymbols = "!@#$%*-_"

    var length: Int = Self.defaultLength
    var includeUppercase = true
    var includeLowercase = true
    var includeNumbers = true
    var includeSymbols = true
    var excludeAmbiguousCharacters = false
    var customSymbols: String? = Self.defaultSymbols

    private static let uppercase = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    private static let lowercase = Array("abcdefghijklmnopqrstuvwxyz")
    private static let numbers = Array("0123456789")
    private static let ambiguous = Set(Array("0O1lI"))

    func enabledCharacterGroups() throws -> [[Character]] {
        guard (Self.minimumLength...Self.maximumLength).contains(length) else {
            throw PasswordPolicyError.lengthOutOfRange(
                minimum: Self.minimumLength,
                maximum: Self.maximumLength
            )
        }

        var groups: [[Character]] = []

        if includeUppercase {
            groups.append(filtered(Self.uppercase))
        }
        if includeLowercase {
            groups.append(filtered(Self.lowercase))
        }
        if includeNumbers {
            groups.append(filtered(Self.numbers))
        }
        if includeSymbols {
            let source = customSymbols ?? Self.defaultSymbols
            groups.append(filtered(Self.sanitizedSymbols(source)))
        }

        guard !groups.isEmpty else {
            throw PasswordPolicyError.noCharacterGroupsEnabled
        }
        guard groups.allSatisfy({ !$0.isEmpty }) else {
            throw PasswordPolicyError.enabledGroupHasNoCharacters
        }
        guard length >= groups.count else {
            throw PasswordPolicyError.lengthTooShortForEnabledGroups
        }

        return groups
    }

    static func sanitizedSymbols(_ symbols: String) -> [Character] {
        var seen = Set<Character>()
        return symbols.filter { character in
            guard !character.isLetter,
                  !character.isNumber,
                  !character.isWhitespace,
                  seen.insert(character).inserted else {
                return false
            }
            return true
        }
    }

    private func filtered(_ characters: [Character]) -> [Character] {
        guard excludeAmbiguousCharacters else {
            return characters
        }
        return characters.filter { !Self.ambiguous.contains($0) }
    }
}

enum PasswordPolicyError: LocalizedError, Equatable {
    case lengthOutOfRange(minimum: Int, maximum: Int)
    case noCharacterGroupsEnabled
    case enabledGroupHasNoCharacters
    case lengthTooShortForEnabledGroups

    var errorDescription: String? {
        switch self {
        case .lengthOutOfRange(let minimum, let maximum):
            return "Password length must be between \(minimum) and \(maximum)."
        case .noCharacterGroupsEnabled:
            return "Enable at least one character group."
        case .enabledGroupHasNoCharacters:
            return "An enabled character group does not contain any usable characters."
        case .lengthTooShortForEnabledGroups:
            return "Password length must allow at least one character from every enabled group."
        }
    }
}

private extension Character {
    var isLetter: Bool {
        unicodeScalars.allSatisfy(CharacterSet.letters.contains)
    }

    var isNumber: Bool {
        unicodeScalars.allSatisfy(CharacterSet.decimalDigits.contains)
    }

    var isWhitespace: Bool {
        unicodeScalars.allSatisfy(CharacterSet.whitespacesAndNewlines.contains)
    }
}
