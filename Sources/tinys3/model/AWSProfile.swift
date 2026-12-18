import Foundation

/// The name of an AWS profile name, wrapped in a strong type just for nicer type-safety
public struct AWSProfile: ExpressibleByStringLiteral, Hashable {
    let name: String

    public init(name: String) {
        self.name = name
    }

    public init(stringLiteral value: StringLiteralType) {
        self.init(name: value)
    }

    public static let `default` = AWSProfile(name: "default")
}

/// A list of key-value pairs representing AWS configuration values for a given (single) profile
struct AWSProfileConfig {
    let values: [String: String]

    enum Key: String {
        case accessKeyId  = "aws_access_key_id"
        case secretKey    = "aws_secret_access_key"
        case sessionToken = "aws_session_token"
        case region       = "region"
    }

    /// The `AWS_*` environment variables, mapped to the same keys as in the `~/.aws` files (empty ones are ignored)
    static func fromEnvironment(
        _ environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> AWSProfileConfig {
        let variables: [(Key, [String])] = [
            (.accessKeyId, ["AWS_ACCESS_KEY_ID"]),
            (.secretKey, ["AWS_SECRET_ACCESS_KEY"]),
            (.sessionToken, ["AWS_SESSION_TOKEN"]),
            (.region, ["AWS_REGION", "AWS_DEFAULT_REGION"])
        ]
        var values: [String: String] = [:]
        for (key, names) in variables {
            values[key.rawValue] = names.lazy.compactMap { environment[$0] }.first { !$0.isEmpty }
        }
        return AWSProfileConfig(values: values)
    }

    subscript(key: String) -> String? {
        return self.values[key]
    }

    subscript(key: Key) -> String? {
        return self[key.rawValue]
    }
}
