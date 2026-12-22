//
//  CIOTrackAgentButtonClickData.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

/**
 Struct encapsulating the parameters that must/can be set in order to track an agent button click
 */
struct CIOTrackAgentButtonClickData: CIORequestData {

    let mode: CIOAgentMode
    let agentDomain: String?
    let positionOnPage: String?
    let pageType: CIOAgentPageType?
    let instanceID: Int?
    let sectionName: String?

    func url(with baseURL: String) -> String {
        return String(format: Constants.TrackAgentButtonClick.format, baseURL)
    }

    init(mode: CIOAgentMode, agentDomain: String? = nil, positionOnPage: String? = nil, pageType: CIOAgentPageType? = nil, instanceID: Int? = nil, sectionName: String? = nil) {
        self.mode = mode
        self.agentDomain = agentDomain
        self.positionOnPage = positionOnPage
        self.pageType = pageType
        self.instanceID = instanceID
        self.sectionName = sectionName
    }

    // The API declares `section` as a query parameter, so it is set here. `baseParams` repeats it in the body.
    // The older `trackAgent*` events send it only in the body. The API accepts both.
    func decorateRequest(requestBuilder: RequestBuilder) {
        requestBuilder.set(autocompleteSection: self.sectionName)
    }

    func httpMethod() -> String {
        return "POST"
    }

    func httpBody(baseParams: [String: Any]) -> Data? {
        var dict = [
            "mode": self.mode.rawValue
        ] as [String: Any]

        if let agentDomain = self.agentDomain, !agentDomain.isEmpty {
            dict["agent_domain"] = agentDomain
        }
        if let positionOnPage = self.positionOnPage, !positionOnPage.isEmpty {
            dict["position_on_page"] = positionOnPage
        }
        if let pageType = self.pageType {
            dict["page_type"] = pageType.rawValue
        }
        if let instanceID = self.instanceID {
            dict["instance_id"] = instanceID
        }

        dict["beacon"] = true
        dict.merge(baseParams) { current, _ in current }

        return try? JSONSerialization.data(withJSONObject: dict)
    }
}
