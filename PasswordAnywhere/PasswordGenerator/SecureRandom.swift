import Foundation
import Security

enum SecureRandomError: LocalizedError, Equatable {
    case generationFailed(OSStatus)
    case invalidUpperBound

    var errorDescription: String? {
        switch self {
        case .generationFailed(let status):
            return "Secure random generation failed (OSStatus \(status))."
        case .invalidUpperBound:
            return "The secure random upper bound must be greater than zero."
        }
    }
}

/// A deliberately small wrapper around Security.framework's system CSPRNG.
///
/// Password generation never falls back to a predictable pseudo-random source.
enum SecureRandom {
    static func bytes(count: Int) throws -> [UInt8] {
        guard count >= 0 else {
            throw SecureRandomError.invalidUpperBound
        }

        guard count > 0 else {
            return []
        }

        var bytes = [UInt8](repeating: 0, count: count)
        let status = bytes.withUnsafeMutableBytes { buffer in
            SecRandomCopyBytes(kSecRandomDefault, count, buffer.baseAddress!)
        }

        guard status == errSecSuccess else {
            throw SecureRandomError.generationFailed(status)
        }

        return bytes
    }

    /// Returns a uniform integer in `0..<upperBound` using rejection sampling.
    /// Rejecting the incomplete tail of UInt32's range prevents modulo bias.
    static func uniformIndex(upperBound: Int) throws -> Int {
        guard upperBound > 0, upperBound <= Int(UInt32.max) else {
            throw SecureRandomError.invalidUpperBound
        }

        let bound = UInt32(upperBound)
        let acceptanceLimit = UInt32.max - (UInt32.max % bound)

        while true {
            let randomBytes = try bytes(count: MemoryLayout<UInt32>.size)
            let value = randomBytes.withUnsafeBytes { rawBuffer in
                rawBuffer.loadUnaligned(as: UInt32.self)
            }

            if value < acceptanceLimit {
                return Int(value % bound)
            }
        }
    }
}
