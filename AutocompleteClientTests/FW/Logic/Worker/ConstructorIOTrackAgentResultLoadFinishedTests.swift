//
//  ConstructorIOTrackAgentResultLoadFinishedTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import ConstructorAutocomplete
import OHHTTPStubs
import OHHTTPStubsSwift
import XCTest

class ConstructorIOTrackAgentResultLoadFinishedTests: XCTestCase {

    var constructor: ConstructorIO!
    let intent = "show me healthy snacks"
    let searchResultCount = 25
    let intentResultID = "179b8a0e-3799-4a31-be87-127b06871de2"
    let threadID = "a7c1e2d4-5b6f-4a80-9c3d-2e1f0a9b8c7d"

    override func setUp() {
        super.setUp()
        self.constructor = TestConstants.testConstructor()
    }

    override func tearDown() {
        super.tearDown()
        HTTPStubs.removeAllStubs()
    }

    func testTrackAgentResultLoadFinished() {
        let builder = CIOBuilder(expectation: "Calling trackAgentResultLoadFinished should send a valid request", builder: http(200))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackAgentResultLoadFinished(intent: intent, searchResultCount: searchResultCount, intentResultID: intentResultID)
        self.wait(for: builder.expectation)
    }

    func testTrackAgentResultLoadFinished_WithSectionFromConfig() {
        let sectionName = "section321"
        let builder = CIOBuilder(expectation: "Calling trackAgentResultLoadFinished should send a valid request with a section name from config.", builder: http(200))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), builder.create())
        let config = ConstructorIOConfig(apiKey: TestConstants.testApiKey, defaultItemSectionName: sectionName)
        let constructor = TestConstants.testConstructor(config)
        constructor.trackAgentResultLoadFinished(intent: intent, searchResultCount: searchResultCount, intentResultID: intentResultID)
        self.wait(for: builder.expectation)
    }

    func testTrackAgentResultLoadFinished_With400() {
        let expectation = self.expectation(description: "Calling trackAgentResultLoadFinished with 400 should return badRequest CIOError.")
        let builder = CIOBuilder(expectation: "Calling trackAgentResultLoadFinished should send a valid request", builder: http(400))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackAgentResultLoadFinished(intent: intent, searchResultCount: searchResultCount, intentResultID: intentResultID, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .badRequest, "If tracking call returns status code 400, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackAgentResultLoadFinished_With500() {
        let expectation = self.expectation(description: "Calling trackAgentResultLoadFinished with 500 should return internalServerError CIOError.")
        let builder = CIOBuilder(expectation: "Calling trackAgentResultLoadFinished should send a valid request", builder: http(500))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackAgentResultLoadFinished(intent: intent, searchResultCount: searchResultCount, intentResultID: intentResultID, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .internalServerError, "If tracking call returns status code 500, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackAgentResultLoadFinished_WithNoConnectivity() {
        let expectation = self.expectation(description: "Calling trackAgentResultLoadFinished with no connectivity should return noConnectivity CIOError.")
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&\(TestConstants.defaultSegments)"), noConnectivity())
        self.constructor.trackAgentResultLoadFinished(intent: intent, searchResultCount: searchResultCount, intentResultID: intentResultID, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .noConnection, "If tracking call returns no connectivity, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackAgentResultLoadFinished_WithThreadID() {
        let builder = CIOBuilder(expectation: "Calling trackAgentResultLoadFinished with a thread ID should send it in the body.", builder: http(200))
        var capturedRequest: URLRequest?
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&\(TestConstants.defaultSegments)")) { request in
            capturedRequest = request
            return builder.create()(request)
        }
        self.constructor.trackAgentResultLoadFinished(intent: intent, searchResultCount: searchResultCount, threadID: threadID)
        self.wait(for: builder.expectation)

        let payload = capturedRequest?.ohhttpStubs_httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0, options: []) as? [String: Any] }
        XCTAssertNotNil(payload, "Request body should contain valid JSON")
        XCTAssertEqual(payload?["thread_id"] as? String, threadID)
    }
}
