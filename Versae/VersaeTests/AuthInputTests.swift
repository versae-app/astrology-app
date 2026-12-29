import Foundation
import Testing
@testable import Versae

@MainActor
struct AuthInputTests {
    @Test(arguments: ["luke@example.com", "  Luke@Example.COM ", "a.b+c@mail.co.uk"])
    func acceptsValidEmails(email: String) {
        #expect(AuthInput.isValidEmail(email))
    }

    @Test(arguments: ["", "luke", "luke@", "@example.com", "luke@example", "luke@.com", "luke@example.", "lu ke@example.com", "a@b@c.com"])
    func rejectsInvalidEmails(email: String) {
        #expect(!AuthInput.isValidEmail(email))
    }

    @Test func normalizesEmails() {
        #expect(AuthInput.normalizedEmail("  Luke@Example.COM\n") == "luke@example.com")
    }

    @Test(arguments: ["123456", "0000000000"])
    func acceptsValidCodes(code: String) {
        #expect(AuthInput.isValidCode(code))
    }

    @Test(arguments: ["", "12345", "12345678901", "12345a", "١٢٣٤٥٦", "123 456"])
    func rejectsInvalidCodes(code: String) {
        #expect(!AuthInput.isValidCode(code))
    }
}
