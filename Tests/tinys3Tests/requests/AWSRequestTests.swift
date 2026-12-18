import XCTest
@testable import tinys3

final class AWSRequestTests: XCTestCase {

    let defaultRequest = AWSRequest(
        verb: .head,
        bucket: testBucketName,
        path: testObjectKey,
        credentials: .testDefault,
        date: .testDefault
    )

    func testThatDateHeaderIsSetByInit() {
        XCTAssertEqual("20130524T000000Z", defaultRequest.headers[.xAmzDate])
    }

    func testThatContentHashHeaderIsSetByInit() {
        XCTAssertEqual(sha256Hash(data: Data()), defaultRequest.headers[.xAmxContentSha256])
    }

    // MARK: URLRequest Validation
    func testThatUrlRequestConversionUsesCorrectScheme() throws {
        XCTAssertEqual(
            "https",
            try XCTUnwrap(defaultRequest.urlRequest.url).scheme
        )
    }

    func testThatUrlRequestConversionUsesCorrectHost() throws {
        XCTAssertEqual(
            "my-test-bucket.s3.amazonaws.com",
            try XCTUnwrap(defaultRequest.urlRequest.url).host
        )
    }

    func testThatUrlRequestConversionHasSha256Header() throws {
        XCTAssertEqual(
            "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
            try XCTUnwrap(defaultRequest.urlRequest.value(forHTTPHeaderField: "x-amz-content-sha256"))
        )
    }

    func testThatUrlRequestConversionHasAMZDateHeader() throws {
        XCTAssertEqual(
            "20130524T000000Z",
            try XCTUnwrap(defaultRequest.urlRequest.value(forHTTPHeaderField: "x-amz-date"))
        )
    }

    func testThatSessionTokenIsSignedAndSentAsSecurityTokenHeader() throws {
        let credentials = AWSCredentials(
            accessKeyId: AWSCredentials.testDefault.accessKeyId,
            secretKey: AWSCredentials.testDefault.secretKey,
            region: AWSCredentials.testDefault.region,
            sessionToken: "test-session-token"
        )
        let request = AWSRequest(
            verb: .head, bucket: testBucketName, path: testObjectKey, credentials: credentials, date: .testDefault
        )

        XCTAssertEqual("test-session-token", request.urlRequest.value(forHTTPHeaderField: "x-amz-security-token"))
        XCTAssertTrue(request.signedHeaderString.contains("x-amz-security-token"))
        XCTAssertNotEqual(defaultRequest.signature, request.signature)
    }

    func testThatNoSecurityTokenHeaderIsSentWithoutSessionToken() throws {
        XCTAssertNil(defaultRequest.urlRequest.value(forHTTPHeaderField: "x-amz-security-token"))
        XCTAssertFalse(defaultRequest.signedHeaderString.contains("x-amz-security-token"))
    }

    func testThatUrlRequestConversionHasAuthorizationHeader() throws {
//        XCTAssertEqual(
//            defaultRequest.authorizationHeaderValue,
//            try XCTUnwrap(defaultRequest.urlRequest.value(forHTTPHeaderField: "Authorization"))
//        )
    }
}
