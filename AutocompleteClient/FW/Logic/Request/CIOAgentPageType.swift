//
//  CIOAgentPageType.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

/**
 Enum representing the type of page where a button that opens the agent was clicked
 */
public enum CIOAgentPageType: String {

    /**
     Home page
     */
    case home

    /**
     Product listing page
     */
    case plp

    /**
     Product detail page
     */
    case pdp

    /**
     Search results page
     */
    case search

    /**
     Collection page
     */
    case collection

    /**
     Email campaign
     */
    case emailCampaign = "email_campaign"

    /**
     Cart page
     */
    case cart
}
