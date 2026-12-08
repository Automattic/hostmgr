import XCTest
@testable import tinys3

final class AWSCredentialsTests: XCTestCase {

    func testThatSingleFileContainsValidCredentials() throws {
        let profiles = try R.AWSCredentialsFixture.single.profiles
        let defaultConfig = try XCTUnwrap(profiles[.default])
        XCTAssertEqual(
            try AWSCredentials.from(configs: [defaultConfig]),
            AWSCredentials.testDefault
        )
    }

    func testThatMultipleFileContainsValidDefaultCredentials() throws {
        let profiles = try R.AWSCredentialsFixture.multiple.profiles
        let defaultConfig = try XCTUnwrap(profiles[.default])
        XCTAssertEqual(
            try AWSCredentials.from(configs: [defaultConfig]),
            AWSCredentials.testDefault
        )
    }

    func testThatMultipleFileContainsValidMinioCredentials() throws {
        let profiles = try R.AWSCredentialsFixture.multiple.profiles
        let config = try XCTUnwrap(profiles["minio"])
        XCTAssertEqual(
            try AWSCredentials.from(configs: [config]),
            AWSCredentials(accessKeyId: "minioadmin", secretKey: "minioadmin", region: "us-east-1")
        )
    }

    func testThatFileWithoutRegionThrows() throws {
        let profiles = try R.AWSCredentialsFixture.withoutRegion.profiles
        let defaultConfig = try XCTUnwrap(profiles[.default])
        XCTAssertThrowsError(
            try AWSCredentials.from(configs: [defaultConfig])
        )
    }

    func testThatCombinedProfilesContainsValidCredentials() throws {
        let credsProfiles = try R.AWSCredentialsFixture.withoutRegion.profiles
        let defaultFromCreds = try XCTUnwrap(credsProfiles[.default])

        let confProfiles = try R.AWSUserConfigFixture.single.profiles
        let defaultFromConfig = try XCTUnwrap(confProfiles[.default])

        let creds = try AWSCredentials.from(configs: [defaultFromConfig, defaultFromCreds])

        XCTAssertEqual(creds.accessKeyId, AWSCredentials.testDefault.accessKeyId)
        XCTAssertEqual(creds.secretKey, AWSCredentials.testDefault.secretKey)
        XCTAssertEqual(creds.region, "us-east-2")
    }

    // MARK: Environment variables and session tokens

    func testThatEnvironmentConfigReadsAllValues() throws {
        let config = AWSProfileConfig.fromEnvironment([
            "AWS_ACCESS_KEY_ID": "ENVKEY",
            "AWS_SECRET_ACCESS_KEY": "ENVSECRET",
            "AWS_SESSION_TOKEN": "ENVTOKEN",
            "AWS_REGION": "eu-west-1"
        ])
        XCTAssertEqual(
            try AWSCredentials.from(configs: [config]),
            AWSCredentials(accessKeyId: "ENVKEY", secretKey: "ENVSECRET", region: "eu-west-1", sessionToken: "ENVTOKEN")
        )
    }

    func testThatEnvironmentConfigFallsBackToDefaultRegionAndIgnoresEmptyValues() throws {
        let config = AWSProfileConfig.fromEnvironment([
            "AWS_SESSION_TOKEN": "",
            "AWS_REGION": "",
            "AWS_DEFAULT_REGION": "ap-southeast-2"
        ])
        XCTAssertEqual(config[.region], "ap-southeast-2")
        XCTAssertNil(config[.sessionToken])
    }

    func testThatEnvironmentConfigIsEmptyWithoutAWSVariables() {
        XCTAssertTrue(AWSProfileConfig.fromEnvironment(["PATH": "/usr/bin"]).values.isEmpty)
    }

    func testThatEnvironmentTakesPrecedenceOverFilesAndFilesFillInMissingValues() throws {
        let fileConfig = try XCTUnwrap(R.AWSCredentialsFixture.single.profiles[.default])
        let envConfig = AWSProfileConfig.fromEnvironment([
            "AWS_ACCESS_KEY_ID": "ENVKEY", "AWS_SECRET_ACCESS_KEY": "ENVSECRET"
        ])

        let creds = try AWSCredentials.from(configs: [envConfig, fileConfig])

        XCTAssertEqual(creds.accessKeyId, "ENVKEY")
        XCTAssertEqual(creds.secretKey, "ENVSECRET")
        XCTAssertEqual(creds.region, AWSCredentials.testDefault.region)
    }

    func testThatSessionTokenIsNeverPairedWithAKeyFromAnotherSource() throws {
        let envConfig = AWSProfileConfig(values: ["aws_access_key_id": "ENVKEY", "aws_secret_access_key": "ENVSECRET"])
        let fileConfig = AWSProfileConfig(values: [
            "aws_access_key_id": "FILEKEY", "aws_session_token": "FILETOKEN", "region": "us-east-1"
        ])

        let creds = try AWSCredentials.from(configs: [envConfig, fileConfig])

        XCTAssertEqual(creds.accessKeyId, "ENVKEY")
        XCTAssertNil(creds.sessionToken)
    }

    func testThatSessionTokenIsReadFromConfig() throws {
        let config = AWSProfileConfig(values: [
            "aws_access_key_id": "KEY", "aws_secret_access_key": "SECRET",
            "aws_session_token": "TOKEN", "region": "us-east-1"
        ])
        XCTAssertEqual(try AWSCredentials.from(configs: [config]).sessionToken, "TOKEN")
    }

    func testThatValuesFromFirstConfigsTakePrecedence() throws {
        let credsProfiles = try R.AWSCredentialsFixture.single.profiles
        let defaultFromCreds = try XCTUnwrap(credsProfiles[.default])

        let confProfiles = try R.AWSUserConfigFixture.single.profiles
        let defaultFromConfig = try XCTUnwrap(confProfiles[.default])

        let creds = try AWSCredentials.from(configs: [defaultFromConfig, defaultFromCreds])

        XCTAssertEqual(creds.accessKeyId, AWSCredentials.testDefault.accessKeyId)
        XCTAssertEqual(creds.secretKey, AWSCredentials.testDefault.secretKey)
        // Ensure that, when a region is specified in *both* files, the first one takes precedence
        XCTAssertEqual(creds.region, defaultFromConfig["region"])
        XCTAssertNotEqual(creds.region, defaultFromCreds["region"])
    }
}
