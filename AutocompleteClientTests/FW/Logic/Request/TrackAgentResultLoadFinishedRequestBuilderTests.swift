//
//  TrackAgentResultLoadFinishedRequestBuilderTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class TrackAgentResultLoadFinishedRequestBuilderTests: XCTestCase {

    fileprivate let testACKey = "asdf1213123"
    fileprivate let intent = "show me healthy snacks"
    fileprivate let searchResultCount = 25
    fileprivate let sectionName = "Products"
    fileprivate let intentResultID = "179b8a0e-3799-4a31-be87-127b06871de2"
    fileprivate let threadID = "a7c1e2d4-5b6f-4a80-9c3d-2e1f0a9b8c7d"

    fileprivate var builder: RequestBuilder!

    override func setUp() {
        super.setUp()
        self.builder = RequestBuilder(apiKey: testACKey, baseURL: Constants.Query.baseURLString)
    }

    func testTrackAgentResultLoadFinishedBuilder() {
        let tracker = CIOTrackAgentResultLoadFinishedData(intent: intent, searchResultCount: searchResultCount)
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertTrue(request.url!.absoluteString.hasPrefix("https://ac.cnstrc.com/v2/behavioral_action/assistant_result_load_finish?"))
        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertEqual(payload?["search_result_count"] as? Int, searchResultCount)
        XCTAssertNil(payload?["section"])
        XCTAssertNil(payload?["intent_result_id"])
        XCTAssertNil(payload?["thread_id"])
        XCTAssertEqual(payload?["beacon"] as? Bool, true)
    }

    func testTrackAgentResultLoadFinishedBuilder_WithOptionalParams() {
        let tracker = CIOTrackAgentResultLoadFinishedData(intent: intent, searchResultCount: searchResultCount, sectionName: sectionName, intentResultID: intentResultID, threadID: threadID)
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertEqual(payload?["search_result_count"] as? Int, searchResultCount)
        XCTAssertEqual(payload?["section"] as? String, sectionName)
        XCTAssertEqual(payload?["intent_result_id"] as? String, intentResultID)
        XCTAssertEqual(payload?["thread_id"] as? String, threadID)
    }

    func testTrackAgentResultLoadFinishedBuilder_WithEmptyThreadID() {
        let tracker = CIOTrackAgentResultLoadFinishedData(intent: intent, searchResultCount: searchResultCount, threadID: "")
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertNil(payload?["thread_id"], "an empty thread_id should be left out, because the API rejects it")
    }
}
