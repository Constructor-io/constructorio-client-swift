//
//  TrackAgentButtonClickRequestBuilderTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class TrackAgentButtonClickRequestBuilderTests: XCTestCase {

    fileprivate let testACKey = "asdf1213123"
    fileprivate let agentDomain = "explorer"
    fileprivate let positionOnPage = "search_bar"
    fileprivate let instanceID = 2
    fileprivate let sectionName = "Search Suggestions"

    fileprivate func request(for tracker: CIOTrackAgentButtonClickData) -> URLRequest {
        let builder = RequestBuilder(apiKey: testACKey, baseURL: Constants.Query.baseURLString)
        builder.build(trackData: tracker)
        return builder.getRequest()
    }

    fileprivate func payload(of request: URLRequest) -> [String: Any]? {
        return try? JSONSerialization.jsonObject(with: request.httpBody!, options: []) as? [String: Any]
    }

    func testTrackAgentButtonClickBuilder() {
        let request = self.request(for: CIOTrackAgentButtonClickData(mode: .chat))
        let payload = self.payload(of: request)

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertTrue(request.url!.absoluteString.hasPrefix("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?"))
        XCTAssertFalse(request.url!.absoluteString.contains("section="))
        XCTAssertEqual(payload?["mode"] as? String, "chat")
        XCTAssertEqual(payload?["beacon"] as? Bool, true)
        XCTAssertEqual(payload.map { Set($0.keys) }, ["_dt", "beacon", "c", "key", "mode"], "optional fields that are not set should be left out")
    }

    func testTrackAgentButtonClickBuilder_WithAllFields() {
        let request = self.request(for: CIOTrackAgentButtonClickData(mode: .recommendations, agentDomain: agentDomain, positionOnPage: positionOnPage, pageType: .pdp, instanceID: instanceID, sectionName: sectionName))
        let payload = self.payload(of: request)

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertTrue(request.url!.absoluteString.contains("section=Search%20Suggestions"))
        XCTAssertEqual(payload?["mode"] as? String, "recommendations")
        XCTAssertEqual(payload?["agent_domain"] as? String, agentDomain)
        XCTAssertEqual(payload?["position_on_page"] as? String, positionOnPage)
        XCTAssertEqual(payload?["page_type"] as? String, "pdp")
        XCTAssertEqual(payload?["instance_id"] as? Int, instanceID)
        XCTAssertEqual(payload?["beacon"] as? Bool, true)
        XCTAssertEqual(payload.map { Set($0.keys) }, ["_dt", "agent_domain", "beacon", "c", "instance_id", "key", "mode", "page_type", "position_on_page", "section"], "the body should only contain keys accepted by the API")
    }

    func testTrackAgentButtonClickBuilder_SendsEveryModeAsItsAPIValue() {
        let apiValues: [CIOAgentMode: String] = [
            .chat: "chat",
            .search: "search",
            .qna: "qna",
            .recommendations: "recommendations",
            .queryRefinement: "query_refinement"
        ]

        for (mode, apiValue) in apiValues {
            let payload = self.payload(of: self.request(for: CIOTrackAgentButtonClickData(mode: mode)))
            XCTAssertEqual(payload?["mode"] as? String, apiValue)
        }
    }

    func testTrackAgentButtonClickBuilder_SendsEveryPageTypeAsItsAPIValue() {
        let apiValues: [CIOAgentPageType: String] = [
            .home: "home",
            .plp: "plp",
            .pdp: "pdp",
            .search: "search",
            .collection: "collection",
            .emailCampaign: "email_campaign",
            .cart: "cart"
        ]

        for (pageType, apiValue) in apiValues {
            let payload = self.payload(of: self.request(for: CIOTrackAgentButtonClickData(mode: .chat, pageType: pageType)))
            XCTAssertEqual(payload?["page_type"] as? String, apiValue)
        }
    }

    func testTrackAgentButtonClickBuilder_WithEmptyStrings() {
        let payload = self.payload(of: self.request(for: CIOTrackAgentButtonClickData(mode: .chat, agentDomain: "", positionOnPage: "")))

        XCTAssertEqual(payload?["mode"] as? String, "chat")
        XCTAssertNil(payload?["agent_domain"], "an empty agent_domain should be left out, because the API rejects it")
        XCTAssertNil(payload?["position_on_page"], "an empty position_on_page should be left out, because the API rejects it")
    }

    func testTrackAgentButtonClickBuilder_WithInstanceIDBelowOne() {
        let payload = self.payload(of: self.request(for: CIOTrackAgentButtonClickData(mode: .chat, instanceID: 0)))

        XCTAssertEqual(payload?["instance_id"] as? Int, 0, "an instance_id below 1 should be sent as it is, so that the caller gets the API's error")
    }
}
