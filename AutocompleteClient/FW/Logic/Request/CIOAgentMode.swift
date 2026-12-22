//
//  CIOAgentMode.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

/**
 Enum representing the agent mode that a button opens or starts
 */
public enum CIOAgentMode: String {

    /**
     A full conversation with the agent
     */
    case chat

    /**
     The search bar experience: a short AI overview for a query, not the full conversation
     */
    case search

    /**
     Answers to questions about a product
     */
    case qna

    /**
     Personalized product recommendations
     */
    case recommendations

    /**
     Suggested refinements on a product listing page
     */
    case queryRefinement = "query_refinement"
}
