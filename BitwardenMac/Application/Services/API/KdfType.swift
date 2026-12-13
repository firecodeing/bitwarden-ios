import BitwardenSdk
import Foundation

// MARK: - KdfType

/// The type of key derivation function.
enum KdfType: Int, Codable, Equatable {
    /// The PBKDF2 SHA256 type.
    case pbkdf2sha256 = 0

    /// The Argon2id type.
    case argon2id = 1
}

// MARK: - KdfConfigProtocol

/// A protocol for a model that contains the user's KDF configuration.
protocol KdfConfigProtocol {
    /// The type of KDF algorithm to use.
    var kdf: KdfType { get }

    /// The number of iterations to use when calculating a password hash.
    var kdfIterations: Int { get }

    /// The amount of memory to use when calculating a password hash.
    var kdfMemory: Int? { get }

    /// The number of threads to use when calculating a password hash.
    var kdfParallelism: Int? { get }
}

extension KdfConfigProtocol {
    /// The KDF configuration in the format used by the Bitwarden SDK.
    var sdkKdf: Kdf {
        switch kdf {
        case .argon2id:
            .argon2id(
                iterations: NonZeroU32(kdfIterations),
                memory: NonZeroU32(kdfMemory ?? Constants.kdfArgonMemory),
                parallelism: NonZeroU32(kdfParallelism ?? Constants.kdfArgonParallelism),
            )
        case .pbkdf2sha256:
            .pbkdf2(
                iterations: NonZeroU32(kdfIterations),
            )
        }
    }
}

// MARK: - Constants

/// Constants used throughout the app.
enum Constants {
    /// The default amount of memory in KiB to use with Argon2id when the server doesn't provide a
    /// value.
    static let kdfArgonMemory = 64

    /// The default number of threads to use with Argon2id when the server doesn't provide a value.
    static let kdfArgonParallelism = 4

    /// The `client_id` used for identity requests, matching the Bitwarden desktop clients.
    static let clientType = "desktop"
}
