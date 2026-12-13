import Foundation
import Networking

// MARK: - IdentityTokenError

/// Constants for the `error` type returned in `IdentityTokenErrorModel`.
enum IdentityTokenError {
    static let deviceError = "device_error"

    static let invalidGrant = "invalid_grant"

    static let encryptionKeyMigrationRequired = "Encryption key migration is required. Please log in to the web vault"
}

// MARK: - IdentityTokenErrorModel

/// An error model for `IdentityTokenRequest`.
struct IdentityTokenErrorModel: Codable {
    // MARK: Types

    /// Key names used for encoding and decoding.
    enum CodingKeys: String, CodingKey {
        case masterPasswordPolicy
        case ssoToken = "ssoEmail2faSessionToken"
        case twoFactorProvidersData = "twoFactorProviders2"
        case error
        case errorDetails = "errorModel"
    }

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The error type.
    let error: String?

    /// An `ErrorResponseModel` object that provides more details about the error.
    let errorDetails: ErrorResponseModel?

    /// The master password policies that the org has enabled.
    let masterPasswordPolicy: MasterPasswordPolicyResponseModel?

    /// The user's SSO token.
    let ssoToken: String?

    /// The two-factor providers data that the user has enabled and set up for their account.
    let twoFactorProvidersData: AuthMethodsData?
}

// MARK: - AuthMethodsData

/// The structure of the data returned in the two-factor authentication error.
struct AuthMethodsData: Codable, Equatable {
    /// Key names used for encoding and decoding.
    enum CodingKeys: String, CodingKey {
        case authenticator = "0"
        case email = "1"
        case duo = "2"
        case organizationDuo = "6"
        case yubikey = "3"
        case webAuthn = "7"
    }

    /// Whether the authenticator provider is enabled.
    let authenticator: Bool

    /// Whether the email provider is enabled, in which case the value is the encrypted email.
    let email: String?

    /// Whether the Duo provider is enabled.
    let duo: String?

    /// Whether the organization Duo provider is enabled.
    let organizationDuo: String?

    /// Whether the Yubikey provider is enabled.
    let yubikey: String?

    /// Whether the WebAuthn provider is enabled.
    let webAuthn: String?

    /// List of all available two factor authentication for the user.
    var providersAvailable: [String]? {
        var providers: [String] = []
        if authenticator { providers.append(CodingKeys.authenticator.rawValue) }
        if email != nil { providers.append(CodingKeys.email.rawValue) }
        if duo != nil { providers.append(CodingKeys.duo.rawValue) }
        if organizationDuo != nil { providers.append(CodingKeys.organizationDuo.rawValue) }
        if yubikey != nil { providers.append(CodingKeys.yubikey.rawValue) }
        if webAuthn != nil { providers.append(CodingKeys.webAuthn.rawValue) }
        return providers
    }
}

// MARK: - MasterPasswordPolicyResponseModel

/// A response model for the master password policy.
struct MasterPasswordPolicyResponseModel: Codable, Equatable {
    // MARK: Types

    enum CodingKeys: String, CodingKey {
        case minComplexity
        case minLength
        case minNumberWords
        case minNumbers
        case minSpecial
        case requireUpper
        case requireLower
        case requireNumbers
        case requireSpecial
        case enforceOnLogin
    }

    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// The minimum complexity required for the master password.
    let minComplexity: Int?

    /// The minimum length required for the master password.
    let minLength: Int?

    /// The minimum number of words required for the master password.
    let minNumberWords: Int?

    /// The minimum number of numbers required for the master password.
    let minNumbers: Int?

    /// The minimum number of special characters required for the master password.
    let minSpecial: Int?

    /// Whether the master password is required to have an uppercase character.
    let requireUpper: Bool?

    /// Whether the master password is required to have a lowercase character.
    let requireLower: Bool?

    /// Whether the master password is required to have numbers.
    let requireNumbers: Bool?

    /// Whether the master password is required to have special characters.
    let requireSpecial: Bool?

    /// Whether the policy is enforced on login.
    let enforceOnLogin: Bool?
}

// MARK: - IdentityTokenRequestModel

/// The request body for fetching an identity token.
struct IdentityTokenRequestModel: FormURLEncodedRequestBody {
    // MARK: Types

    /// The methods used to authenticate a user.
    enum AuthenticationMethod {
        /// The user is authenticating with a username and password.
        case password(username: String, password: String)
    }

    // MARK: Properties

    /// The type of authentication method used.
    let authenticationMethod: AuthenticationMethod

    /// The device's details.
    let deviceInfo: DeviceInfo

    var values: [URLQueryItem] {
        var queryItems = [
            URLQueryItem(name: "scope", value: "api offline_access"),
            URLQueryItem(name: "client_id", value: Constants.clientType),
            URLQueryItem(name: "deviceIdentifier", value: deviceInfo.identifier),
            URLQueryItem(name: "deviceName", value: deviceInfo.name),
            URLQueryItem(name: "deviceType", value: String(deviceInfo.type)),
        ]

        switch authenticationMethod {
        case let .password(username, password):
            queryItems.append(contentsOf: [
                URLQueryItem(name: "grant_type", value: "password"),
                URLQueryItem(name: "username", value: username),
                URLQueryItem(name: "password", value: password),
            ])
        }

        return queryItems
    }
}

// MARK: - DeviceInfo

/// The device's details for identity requests.
struct DeviceInfo {
    /// The unique identifier of the device installation.
    let identifier: String

    /// The name of the device.
    let name: String

    /// The raw value of the device type, matching the SDK's `DeviceType.macOsDesktop`.
    let type: Int = 8
}

// MARK: - IdentityTokenResponseModel

/// API response model for the identity token request.
struct IdentityTokenResponseModel: Equatable, JSONResponse, KdfConfigProtocol {
    static let decoder = JSONDecoder.pascalOrSnakeCaseDecoder

    // MARK: Properties

    /// Whether the app needs to force a password reset.
    var forcePasswordReset: Bool = false

    /// The type of KDF algorithm to use.
    let kdf: KdfType

    /// The number of iterations to use when calculating a password hash.
    let kdfIterations: Int

    /// The amount of memory to use when calculating a password hash.
    let kdfMemory: Int?

    /// The number of threads to use when calculating a password hash.
    let kdfParallelism: Int?

    /// The user's encrypted key.
    let key: String?

    /// The user's encrypted private key.
    let privateKey: String?

    /// The user's access token.
    let accessToken: String

    /// The number of seconds before the access token expires.
    let expiresIn: Int

    /// The type of token.
    let tokenType: String

    /// The user's refresh token.
    let refreshToken: String
}

// MARK: - IdentityTokenRequestError

/// Errors that can occur when sending an `IdentityTokenRequest`.
enum IdentityTokenRequestError: Error, Equatable {
    /// The encryption key migration is required.
    case encryptionKeyMigrationRequired

    /// The new device is not verified.
    case newDeviceNotVerified

    /// Two-factor authentication is required for this login attempt.
    case twoFactorRequired

    /// Two factor providers aren't configured.
    case twoFactorProvidersNotConfigured
}

// MARK: - IdentityTokenRequest

/// Data model for performing an identity token request.
struct IdentityTokenRequest: Request {
    // MARK: Types

    typealias Response = IdentityTokenResponseModel

    // MARK: Properties

    /// The body of the request.
    var body: IdentityTokenRequestModel? {
        requestModel
    }

    /// The HTTP method for this request.
    let method = HTTPMethod.post

    /// The URL path for this request.
    let path = "/connect/token"

    /// The request details to include in the body of the request.
    let requestModel: IdentityTokenRequestModel

    // MARK: Methods

    func validate(_ response: HTTPResponse) throws {
        switch response.statusCode {
        case 400:
            guard let errorModel = try? IdentityTokenErrorModel.decoder.decode(
                IdentityTokenErrorModel.self,
                from: response.body,
            ) else { return }

            if let twoFactorProvidersData = errorModel.twoFactorProvidersData {
                guard twoFactorProvidersData.providersAvailable != nil else {
                    throw IdentityTokenRequestError.twoFactorProvidersNotConfigured
                }
                throw IdentityTokenRequestError.twoFactorRequired
            } else if let error = errorModel.error,
                      error == IdentityTokenError.deviceError {
                throw IdentityTokenRequestError.newDeviceNotVerified
            } else if let error = errorModel.error,
                      let errorMessage = errorModel.errorDetails?.message,
                      error == IdentityTokenError.invalidGrant,
                      errorMessage.contains(IdentityTokenError.encryptionKeyMigrationRequired) {
                throw IdentityTokenRequestError.encryptionKeyMigrationRequired
            }
        default:
            return
        }
    }
}
