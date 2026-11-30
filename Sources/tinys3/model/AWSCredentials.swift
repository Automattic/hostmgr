import Foundation

public struct AWSCredentials: Equatable {
    let accessKeyId: String
    let secretKey: String
    let region: String
    /// Set for temporary credentials (e.g. from `sts assume-role`); sent as the `x-amz-security-token`
    let sessionToken: String?

    enum Error: Swift.Error, LocalizedError {
        case noProfileNamed(name: String)
        case missingRequiredKey(name: String)

        var errorDescription: String? {
            let msgSuffix = "in neither the AWS_* environment variables, ~/.aws/config nor ~/.aws/credentials file"
            switch self {
            case .noProfileNamed(let name):
                return "No profile named `\(name)` \(msgSuffix)"
            case .missingRequiredKey(let name):
                return "Coundn't find key \(name) for requested profile \(msgSuffix)"
            }
        }
    }

    public init(accessKeyId: String, secretKey: String, region: String, sessionToken: String? = nil) {
        self.accessKeyId = accessKeyId
        self.secretKey = secretKey
        self.region = region
        self.sessionToken = sessionToken
    }
}

extension AWSCredentials {
    /// Build `AWSCredentials` from the `AWS_*` environment variables and the `~/.aws/config` and `~/.aws/credentials`
    /// user config files
    /// - Parameter profile: The name of the profile to get the credentials of.
    ///                      The environment variables only apply to the default profile (like `--profile` in the AWS CLI)
    /// - Returns: Credentials from combining the values from the environment and the user config files
    public static func fromUserConfiguration(profile: AWSProfile = .default) throws -> AWSCredentials {
        let fileConfigs: [AWSProfileConfig] = [
            // Note: values in ~/.aws/config takes precedence over values in `~/.aws/credentials`
            try? AWSProfileConfigFileParser.profilesFromConfigUserFile(),
            try? AWSProfileConfigFileParser.profilesFromCredentialsUserFile()
        ].compactMap({ $0?[profile] })
        let envConfig = AWSProfileConfig.fromEnvironment()
        let configs = (profile == .default && !envConfig.values.isEmpty ? [envConfig] : []) + fileConfigs

        if configs.isEmpty {
            throw Error.noProfileNamed(name: profile.name)
        }

        return try AWSCredentials.from(configs: configs)
    }

    /// Build `AWSCredentials` from a list of `AWSProfileConfig`, each representing a parsed profile from user config
    /// - Parameter configs: The list of profile configurations to search the credentials in.
    ///                      First ones take precedence over next ones
    /// - Returns: Credentials from combining the values from the provided profile configs
    static func from(configs: [AWSProfileConfig]) throws -> AWSCredentials {
        func value(key: AWSProfileConfig.Key) throws -> String {
            guard let value = configs.lazy.compactMap({ $0[key] }).first else {
                throw Error.missingRequiredKey(name: key.rawValue)
            }
            return value
        }

        let accessKeyId = try value(key: .accessKeyId)
        return AWSCredentials(
            accessKeyId: accessKeyId,
            secretKey: try value(key: .secretKey),
            region: try value(key: .region),
            // Only take the token from the config that provided the key ID, to never pair it with another source's key
            sessionToken: configs.first { $0[.accessKeyId] == accessKeyId }?[.sessionToken]
        )
    }
}
