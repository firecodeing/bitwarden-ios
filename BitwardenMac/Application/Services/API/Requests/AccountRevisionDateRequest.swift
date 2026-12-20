import Foundation
import Networking

// MARK: - AccountRevisionDateRequest

/// A request to get the account's last revision date, used to skip unnecessary full syncs,
/// mirroring the iOS app's `AccountRevisionDateRequest`.
struct AccountRevisionDateRequest: Request {
    // MARK: Types

    typealias Response = AccountRevisionDateResponseModel

    // MARK: Properties

    /// The HTTP method for this request.
    let method = HTTPMethod.get

    /// The URL path for this request.
    let path = "/accounts/revision-date"
}

// MARK: - AccountRevisionDateResponseModel

/// API response model for the account revision date request. The response body is a plain string
/// of epoch milliseconds rather than JSON, mirroring the iOS app's response model.
struct AccountRevisionDateResponseModel: Response {
    // MARK: Properties

    /// The account's last revision date, or `nil` when the body cannot be parsed.
    let date: Date?

    // MARK: Initialization

    init(response: HTTPResponse) throws {
        let bodyString = String(data: response.body, encoding: .utf8)
        guard let bodyString, let epochMilliseconds = TimeInterval(bodyString) else {
            date = nil
            return
        }
        date = Date(timeIntervalSince1970: epochMilliseconds / 1000)
    }
}
