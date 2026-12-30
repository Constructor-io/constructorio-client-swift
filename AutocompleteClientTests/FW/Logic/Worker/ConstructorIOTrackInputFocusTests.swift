//
//  ConstructorIOTrackInputFocusTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import ConstructorAutocomplete
import OHHTTPStubs
import OHHTTPStubsSwift
import XCTest

class ConstructorIOTrackInputFocusTests: XCTestCase {

    var constructor: ConstructorIO!

    override func setUp() {
        super.setUp()
        self.constructor = TestConstants.testConstructor()
    }

    override func tearDown() {
        super.tearDown()
        HTTPStubs.removeAllStubs()
    }

    func testTrackInputFocus() {
        let searchTerm = "corn"
        let builder = CIOBuilder(expectation: "Calling trackInputFocus should send a valid request.", builder: http(200))
        stub(regex("https://ac.cnstrc.com/behavior?_dt=\(kRegexTimestamp)&action=focus&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&term=corn&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackInputFocus(searchTerm: searchTerm)
        self.wait(for: builder.expectation)
    }

    func testTrackInputFocus_With400() {
        let expectation = self.expectation(description: "Calling trackInputFocus with 400 should return badRequest CIOError.")
        let searchTerm = "corn"
        stub(regex("https://ac.cnstrc.com/behavior?_dt=\(kRegexTimestamp)&action=focus&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&term=corn&\(TestConstants.defaultSegments)"), http(400))
        self.constructor.trackInputFocus(searchTerm: searchTerm, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .badRequest, "If tracking call returns status code 400, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackInputFocus_With500() {
        let expectation = self.expectation(description: "Calling trackInputFocus with 500 should return internalServerError CIOError.")
        let searchTerm = "corn"
        stub(regex("https://ac.cnstrc.com/behavior?_dt=\(kRegexTimestamp)&action=focus&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&term=corn&\(TestConstants.defaultSegments)"), http(500))
        self.constructor.trackInputFocus(searchTerm: searchTerm, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .internalServerError, "If tracking call returns status code 500, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackInputFocus_WithUnlistedStatusCodes_ReturnsUnknownError() {
        // A 301 only gets here when it has no Location header to follow
        for statusCode: Int32 in [300, 301, 422, 502, 504] {
            let response = self.trackInputFocus(with: statusCode)
            XCTAssertEqual(response?.error as? CIOError, CIOError(errorType: .unknownError), "Status code \(statusCode) has no error type of its own, so it should reach the completion handler as an unknownError.")
        }
    }

    func testTrackInputFocus_WithListedStatusCodes_KeepsErrorType() {
        let errorTypes: [(statusCode: Int32, errorType: CIOErrorType)] = [
            (400, .badRequest),
            (401, .unauthorized),
            (403, .forbidden),
            (404, .notFound),
            (405, .methodNotAllowed),
            (429, .tooManyRequests),
            (500, .internalServerError),
            (503, .serviceUnavailable)
        ]
        for (statusCode, errorType) in errorTypes {
            let response = self.trackInputFocus(with: statusCode)
            XCTAssertEqual(response?.error as? CIOError, CIOError(errorType: errorType), "Status code \(statusCode) should keep its own error type.")
        }
    }

    func testTrackInputFocus_With2xxStatusCodes_ReturnsNoError() {
        for statusCode: Int32 in [200, 204, 299] {
            let response = self.trackInputFocus(with: statusCode)
            XCTAssertNil(response?.error, "Status code \(statusCode) should be a success.")
            XCTAssertNotNil(response?.data, "Status code \(statusCode) should be a success, also without a body.")
        }
    }

    func testTrackInputFocus_WithNoConnectivity() {
        let expectation = self.expectation(description: "Calling trackInputFocus with no connectvity should return noConnectivity CIOError.")
        let searchTerm = "corn"
        stub(regex("https://ac.cnstrc.com/behavior?_dt=\(kRegexTimestamp)&action=focus&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&term=corn&\(TestConstants.defaultSegments)"), noConnectivity())
        self.constructor.trackInputFocus(searchTerm: searchTerm, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .noConnection, "If tracking call returns no connectivity, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    private func trackInputFocus(with statusCode: Int32) -> TrackingTaskResponse? {
        let expectation = self.expectation(description: "Calling trackInputFocus with \(statusCode) should call the completion handler.")
        stub(regex("https://ac.cnstrc.com/behavior?_dt=\(kRegexTimestamp)&action=focus&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&term=corn&\(TestConstants.defaultSegments)"), http(statusCode))
        var trackingResponse: TrackingTaskResponse?
        self.constructor.trackInputFocus(searchTerm: "corn", completionHandler: { response in
            trackingResponse = response
            expectation.fulfill()
        })
        self.wait(for: expectation)
        return trackingResponse
    }
}
