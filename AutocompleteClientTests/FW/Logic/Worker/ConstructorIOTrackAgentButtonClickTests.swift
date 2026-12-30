//
//  ConstructorIOTrackAgentButtonClickTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import ConstructorAutocomplete
import OHHTTPStubs
import XCTest

class ConstructorIOTrackAgentButtonClickTests: XCTestCase {

    var constructor: ConstructorIO!
    let agentDomain = "explorer"
    let positionOnPage = "search_bar"
    let instanceID = 2

    override func setUp() {
        super.setUp()
        self.constructor = TestConstants.testConstructor()
    }

    override func tearDown() {
        super.tearDown()
        OHHTTPStubs.removeAllStubs()
    }

    func testTrackAgentButtonClick() {
        let builder = CIOBuilder(expectation: "Calling trackAgentButtonClick should send a valid request with the default section name.", builder: http(200))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=Products&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackAgentButtonClick(mode: .chat)
        self.wait(for: builder.expectation)
    }

    func testTrackAgentButtonClick_WithAllFields() {
        let builder = CIOBuilder(expectation: "Calling trackAgentButtonClick with all fields should send them all.", builder: http(200))
        var capturedRequest: URLRequest?
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=Search%20Suggestions&\(TestConstants.defaultSegments)")) { request in
            capturedRequest = request
            return builder.create()(request)
        }
        self.constructor.trackAgentButtonClick(mode: .queryRefinement, agentDomain: agentDomain, positionOnPage: positionOnPage, pageType: .emailCampaign, instanceID: instanceID, sectionName: "Search Suggestions")
        self.wait(for: builder.expectation)

        let payload = capturedRequest?.ohhttpStubs_httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0, options: []) as? [String: Any] }
        XCTAssertNotNil(payload, "Request body should contain valid JSON")
        XCTAssertEqual(payload?["mode"] as? String, "query_refinement")
        XCTAssertEqual(payload?["agent_domain"] as? String, agentDomain)
        XCTAssertEqual(payload?["position_on_page"] as? String, positionOnPage)
        XCTAssertEqual(payload?["page_type"] as? String, "email_campaign")
        XCTAssertEqual(payload?["instance_id"] as? Int, instanceID)
    }

    func testTrackAgentButtonClick_WithSectionFromConfig() {
        let builder = CIOBuilder(expectation: "Calling trackAgentButtonClick should send a valid request with a section name from config.", builder: http(200))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=section321&\(TestConstants.defaultSegments)"), builder.create())
        let config = ConstructorIOConfig(apiKey: TestConstants.testApiKey, defaultItemSectionName: "section321")
        let constructor = TestConstants.testConstructor(config)
        constructor.trackAgentButtonClick(mode: .chat)
        self.wait(for: builder.expectation)
    }

    func testTrackAgentButtonClick_SectionOverridesConfig() {
        let builder = CIOBuilder(expectation: "Calling trackAgentButtonClick should prefer the given section name over the config default.", builder: http(200))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=Search%20Suggestions&\(TestConstants.defaultSegments)"), builder.create())
        let config = ConstructorIOConfig(apiKey: TestConstants.testApiKey, defaultItemSectionName: "section321")
        let constructor = TestConstants.testConstructor(config)
        constructor.trackAgentButtonClick(mode: .chat, sectionName: "Search Suggestions")
        self.wait(for: builder.expectation)
    }

    func testTrackAgentButtonClick_With400() {
        let expectation = self.expectation(description: "Calling trackAgentButtonClick with 400 should return badRequest CIOError.")
        let builder = CIOBuilder(expectation: "Calling trackAgentButtonClick should send a valid request", builder: http(400))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=Products&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackAgentButtonClick(mode: .chat, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .badRequest, "If tracking call returns status code 400, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackAgentButtonClick_With500() {
        let expectation = self.expectation(description: "Calling trackAgentButtonClick with 500 should return internalServerError CIOError.")
        let builder = CIOBuilder(expectation: "Calling trackAgentButtonClick should send a valid request", builder: http(500))
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=Products&\(TestConstants.defaultSegments)"), builder.create())
        self.constructor.trackAgentButtonClick(mode: .chat, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .internalServerError, "If tracking call returns status code 500, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }

    func testTrackAgentButtonClick_WithNoConnectivity() {
        let expectation = self.expectation(description: "Calling trackAgentButtonClick with no connectivity should return noConnectivity CIOError.")
        stub(regex("https://ac.cnstrc.com/v2/behavioral_action/ai_agent_button_click?_dt=\(kRegexTimestamp)&c=\(kRegexVersion)&i=\(kRegexClientID)&key=\(kRegexAutocompleteKey)&s=\(kRegexSession)&section=Products&\(TestConstants.defaultSegments)"), noConnectivity())
        self.constructor.trackAgentButtonClick(mode: .chat, completionHandler: { response in
            if let cioError = response.error as? CIOError {
                XCTAssertEqual(cioError.errorType, .noConnection, "If tracking call returns no connectivity, the error should be delegated to the completion handler")
                expectation.fulfill()
            }
        })
        self.wait(for: expectation)
    }
}
