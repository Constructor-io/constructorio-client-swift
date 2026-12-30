//
//  TrackAgentSubmitRequestBuilderTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class TrackAgentSubmitRequestBuilderTests: XCTestCase {

    fileprivate let testACKey = "asdf1213123"
    fileprivate let intent = "show me healthy snacks"
    fileprivate let sectionName = "Products"
    fileprivate let source = "suggestion"
    fileprivate let threadID = "a7c1e2d4-5b6f-4a80-9c3d-2e1f0a9b8c7d"

    fileprivate var builder: RequestBuilder!

    override func setUp() {
        super.setUp()
        self.builder = RequestBuilder(apiKey: testACKey, baseURL: Constants.Query.baseURLString)
    }

    func testTrackAgentSubmitBuilder() {
        let tracker = CIOTrackAgentSubmitData(intent: intent)
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertTrue(request.url!.absoluteString.hasPrefix("https://ac.cnstrc.com/v2/behavioral_action/assistant_submit?"))
        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertNil(payload?["section"])
        XCTAssertNil(payload?["source"])
        XCTAssertNil(payload?["thread_id"])
        XCTAssertEqual(payload?["beacon"] as? Bool, true)
        XCTAssertEqual(payload?["key"] as? String, testACKey)
        XCTAssertTrue((payload?["c"] as? String)!.contains("cioios-"))
    }

    func testTrackAgentSubmitBuilder_WithSection() {
        let tracker = CIOTrackAgentSubmitData(intent: intent, sectionName: sectionName)
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertEqual(payload?["section"] as? String, sectionName)
    }

    func testTrackAgentSubmitBuilder_WithSource() {
        let tracker = CIOTrackAgentSubmitData(intent: intent, source: source)
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(payload?["source"] as? String, source)
        XCTAssertNil(payload?["thread_id"])
    }

    func testTrackAgentSubmitBuilder_WithThreadID() {
        let tracker = CIOTrackAgentSubmitData(intent: intent, threadID: threadID)
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(payload?["thread_id"] as? String, threadID)
        XCTAssertNil(payload?["source"])
    }

    func testTrackAgentSubmitBuilder_WithEmptySource() {
        let tracker = CIOTrackAgentSubmitData(intent: intent, source: "")
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertNil(payload?["source"], "an empty source should be left out, because the API rejects it")
    }

    func testTrackAgentSubmitBuilder_WithEmptyThreadID() {
        let tracker = CIOTrackAgentSubmitData(intent: intent, threadID: "")
        builder.build(trackData: tracker)
        let request = builder.getRequest()
        let payload = try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]

        XCTAssertEqual(payload?["intent"] as? String, intent)
        XCTAssertNil(payload?["thread_id"], "an empty thread_id should be left out, because the API rejects it")
    }
}
