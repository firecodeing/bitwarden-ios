import Foundation
import Networking
import XCTest

@testable import BitwardenMac

// MARK: - APIClientTests

class APIClientTests: BitwardenMacTestCase {
    // MARK: Properties

    var client: MockHTTPClient!
    var sessionStore: MockSessionStore!
    var subject: DefaultAPIClient!

    // MARK: Setup & Teardown

    override func setUp() {
        super.setUp()

        client = MockHTTPClient()
        sessionStore = MockSessionStore()
        subject = DefaultAPIClient(
            apiUrl: URL(string: "https://api.example.com")!,
            identityUrl: URL(string: "https://identity.example.com")!,
            sessionStore: sessionStore,
            client: client,
        )
    }

    override func tearDown() {
        client = nil
        sessionStore = nil
        subject = nil
        super.tearDown()
    }

    // MARK: Tests

    /// `preLogin(email:)` sends a POST to `/accounts/prelogin` on the identity service and decodes
    /// the KDF configuration.
    func test_preLogin_success() async throws {
        client.sendResult = .success(MockHTTPClient.response(json: """
        {"kdf":1,"kdfIterations":3,"kdfMemory":64,"kdfParallelism":4}
        """))

        let response = try await subject.preLogin(email: "user@example.com")

        XCTAssertEqual(response.kdf, .argon2id)
        XCTAssertEqual(response.kdfIterations, 3)
        XCTAssertEqual(response.kdfMemory, 64)
        XCTAssertEqual(response.kdfParallelism, 4)

        let request = try XCTUnwrap(client.requests.last)
        XCTAssertEqual(request.method, .post)
        XCTAssertEqual(request.url.host, "identity.example.com")
        XCTAssertTrue(request.url.absoluteString.hasSuffix("/accounts/prelogin"))
    }

    /// `login(email:passwordHash:)` sends a form-urlencoded POST to `/connect/token` with the
    /// desktop client identifier and decodes the token response.
    func test_login_success() async throws {
        client.sendResult = .success(MockHTTPClient.response(json: """
        {
          "access_token": "accessToken",
          "expires_in": 3600,
          "token_type": "Bearer",
          "refresh_token": "refreshToken",
          "ForcePasswordReset": false,
          "Key": "2.userKey|userKey==|userKey==",
          "PrivateKey": "2.privateKey|privateKey==|privateKey==",
          "Kdf": 0,
          "KdfIterations": 600000
        }
        """))

        let response = try await subject.login(email: "user@example.com", passwordHash: "hash")

        XCTAssertEqual(response.accessToken, "accessToken")
        XCTAssertEqual(response.refreshToken, "refreshToken")
        XCTAssertEqual(response.expiresIn, 3600)
        XCTAssertEqual(response.key, "2.userKey|userKey==|userKey==")
        XCTAssertEqual(response.privateKey, "2.privateKey|privateKey==|privateKey==")
        XCTAssertEqual(response.kdf, .pbkdf2sha256)
        XCTAssertEqual(response.kdfIterations, 600_000)

        let request = try XCTUnwrap(client.requests.last)
        XCTAssertEqual(request.method, .post)
        XCTAssertTrue(request.url.absoluteString.hasSuffix("/connect/token"))
        let body = String(data: request.body ?? Data(), encoding: .utf8) ?? ""
        XCTAssertTrue(body.contains("grant%5Ftype=password"))
        XCTAssertTrue(body.contains("username=user%40example%2Ecom"))
        XCTAssertTrue(body.contains("client%5Fid=desktop"))
        XCTAssertTrue(body.contains("deviceType=8"))
    }

    /// `login(email:passwordHash:)` throws `twoFactorRequired` when the server responds with the
    /// two-factor providers data.
    func test_login_twoFactorRequired() async {
        client.sendResult = .success(MockHTTPClient.response(statusCode: 400, json: """
        {
          "error": "invalid_grant",
          "error_description": "Two factor required.",
          "TwoFactorProviders2": {"0": true}
        }
        """))

        await assertAsyncThrows(error: IdentityTokenRequestError.twoFactorRequired) {
            try await self.subject.login(email: "user@example.com", passwordHash: "hash")
        }
    }

    /// `login(email:passwordHash:)` throws `newDeviceNotVerified` when the server responds with a
    /// device error.
    func test_login_newDeviceNotVerified() async {
        client.sendResult = .success(MockHTTPClient.response(statusCode: 400, json: """
        {"error": "device_error"}
        """))

        await assertAsyncThrows(error: IdentityTokenRequestError.newDeviceNotVerified) {
            try await self.subject.login(email: "user@example.com", passwordHash: "hash")
        }
    }

    /// `sync()` sends an authenticated GET to `/sync` and decodes the vault data.
    func test_sync_success() async throws {
        sessionStore.session = .fixture()
        client.sendResult = .success(MockHTTPClient.response(json: """
        {
          "ciphers": [
            {
              "id": "1",
              "name": "2.name|name==|name==",
              "type": 1,
              "favorite": false,
              "edit": true,
              "viewPassword": true,
              "organizationUseTotp": false,
              "creationDate": "2023-11-14T21:44:41.381Z",
              "revisionDate": "2023-11-14T21:44:41.381Z",
              "login": {
                "username": "2.username|username==|username==",
                "password": "2.password|password==|password==",
                "uris": [{"uri": "https://example.com", "match": 0}]
              }
            }
          ],
          "folders": [
            {"id": "folder-1", "name": "2.folder|folder==|folder==", "revisionDate": "2023-11-14T21:44:41.381Z"}
          ],
          "profile": {
            "email": "user@example.com",
            "premium": false,
            "securityStamp": "stamp",
            "id": "userId"
          }
        }
        """))

        let response = try await subject.sync()

        XCTAssertEqual(response.ciphers.count, 1)
        XCTAssertEqual(response.ciphers[0].id, "1")
        XCTAssertEqual(response.ciphers[0].login?.username, "2.username|username==|username==")
        XCTAssertEqual(response.folders.count, 1)
        XCTAssertEqual(response.profile?.email, "user@example.com")

        let request = try XCTUnwrap(client.requests.last)
        XCTAssertEqual(request.method, .get)
        XCTAssertTrue(request.url.absoluteString.hasSuffix("/sync"))
        XCTAssertEqual(request.headers["Authorization"], "Bearer accessToken")
    }

    /// `sync()` decodes a profile that only includes the identifier and premium status, as
    /// returned by servers that omit the email, security stamp, and a `userId` field.
    func test_sync_profileWithMinimalFields() async throws {
        sessionStore.session = .fixture()
        client.sendResult = .success(MockHTTPClient.response(json: """
        {"ciphers": [], "folders": [], "profile": {"id": "user-id", "premium": false}}
        """))

        let response = try await subject.sync()

        XCTAssertEqual(response.profile?.id, "user-id")
        XCTAssertNil(response.profile?.email)
        XCTAssertNil(response.profile?.securityStamp)
    }

    /// `sync()` decodes a secure note cipher whose secure note omits the type, as some servers do.
    func test_sync_secureNoteWithoutType() async throws {
        sessionStore.session = .fixture()
        client.sendResult = .success(MockHTTPClient.response(json: """
        {
          "ciphers": [
            {
              "id": "1",
              "name": "2.name|name==|name==",
              "type": 2,
              "favorite": false,
              "edit": true,
              "viewPassword": true,
              "organizationUseTotp": false,
              "creationDate": "2023-11-14T21:44:41.381Z",
              "revisionDate": "2023-11-14T21:44:41.381Z",
              "secureNote": {}
            }
          ],
          "folders": []
        }
        """))

        let response = try await subject.sync()

        XCTAssertEqual(response.ciphers.count, 1)
        XCTAssertNil(response.ciphers[0].secureNote?.type)
    }

    /// `accountRevisionDate()` sends a GET to `/accounts/revision-date` and parses the epoch
    /// milliseconds response body.
    func test_accountRevisionDate_success() async throws {
        sessionStore.session = .fixture()
        client.sendResult = .success(MockHTTPClient.response(json: "1700000000000"))

        let date = try await subject.accountRevisionDate()

        XCTAssertEqual(date, Date(timeIntervalSince1970: 1_700_000_000))
        let request = try XCTUnwrap(client.requests.last)
        XCTAssertEqual(request.method, .get)
        XCTAssertTrue(request.url.absoluteString.hasSuffix("/accounts/revision-date"))
    }

    /// `sync()` throws a `ServerError` when the server responds with an error model.
    func test_sync_serverError() async {
        sessionStore.session = .fixture()
        client.sendResult = .success(MockHTTPClient.response(statusCode: 500, json: """
        {"message": "An unexpected error has occurred."}
        """))

        do {
            _ = try await subject.sync()
            XCTFail("The request did not throw an error.")
        } catch let error as ServerError {
            XCTAssertEqual(error.message, "An unexpected error has occurred.")
        } catch {
            XCTFail("The error thrown was unexpected: \(error)")
        }
    }
}
