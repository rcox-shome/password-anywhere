import XCTest
@testable import PasswordAnywhere

final class PasswordGeneratorTests: XCTestCase {
    private let generator = PasswordGenerator()

    func testRequestedLengthAndEveryEnabledGroupAreRepresented() throws {
        let policy = PasswordPolicy(length: 32)

        for _ in 0..<100 {
            let password = try generator.generate(policy: policy)

            XCTAssertEqual(password.count, 32)
            XCTAssertTrue(password.contains(where: { $0.isASCIIUppercase }))
            XCTAssertTrue(password.contains(where: { $0.isASCIILowercase }))
            XCTAssertTrue(password.contains(where: { $0.isASCIINumber }))
            XCTAssertTrue(password.contains(where: { PasswordPolicy.defaultSymbols.contains($0) }))
        }
    }

    func testDisabledGroupsNeverAppear() throws {
        let policy = PasswordPolicy(
            length: 64,
            includeUppercase: false,
            includeLowercase: true,
            includeNumbers: false,
            includeSymbols: false
        )

        let password = try generator.generate(policy: policy)

        XCTAssertTrue(password.allSatisfy(\.isASCIILowercase))
    }

    func testAmbiguousCharactersAreExcluded() throws {
        let policy = PasswordPolicy(
            length: 128,
            excludeAmbiguousCharacters: true
        )

        for _ in 0..<20 {
            let password = try generator.generate(policy: policy)
            XCTAssertTrue(Set(password).isDisjoint(with: Set("0O1lI")))
        }
    }

    func testInvalidLengthFailsGracefully() {
        let policy = PasswordPolicy(length: 4)

        XCTAssertThrowsError(try generator.generate(policy: policy)) { error in
            XCTAssertEqual(
                error as? PasswordPolicyError,
                .lengthOutOfRange(minimum: 8, maximum: 128)
            )
        }
    }

    func testNoEnabledGroupsFailsGracefully() {
        let policy = PasswordPolicy(
            length: 20,
            includeUppercase: false,
            includeLowercase: false,
            includeNumbers: false,
            includeSymbols: false
        )

        XCTAssertThrowsError(try generator.generate(policy: policy)) { error in
            XCTAssertEqual(error as? PasswordPolicyError, .noCharacterGroupsEnabled)
        }
    }

    func testEmptyCustomSymbolSetFailsWhenSymbolsAreEnabled() {
        let policy = PasswordPolicy(
            length: 20,
            includeUppercase: false,
            includeLowercase: false,
            includeNumbers: false,
            includeSymbols: true,
            customSymbols: "letters123"
        )

        XCTAssertThrowsError(try generator.generate(policy: policy)) { error in
            XCTAssertEqual(error as? PasswordPolicyError, .enabledGroupHasNoCharacters)
        }
    }

    func testRepeatedGenerationProducesDifferentValues() throws {
        let policy = PasswordPolicy(length: 20)
        let passwords = try Set((0..<100).map { _ in
            try generator.generate(policy: policy)
        })

        XCTAssertEqual(passwords.count, 100)
    }
}

private extension Character {
    var isASCIIUppercase: Bool { ("A"..."Z").contains(self) }
    var isASCIILowercase: Bool { ("a"..."z").contains(self) }
    var isASCIINumber: Bool { ("0"..."9").contains(self) }
}
