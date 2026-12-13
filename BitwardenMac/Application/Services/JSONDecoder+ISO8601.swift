import Foundation

extension JSONDecoder {
    /// A shared decoder which uses ISO-8601 date encoding to match `DateTime` in the SDK.
    static let iso8601: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
