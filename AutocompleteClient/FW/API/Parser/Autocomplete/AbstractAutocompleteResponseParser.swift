//
//  AbstractAutocompleteResponseParser.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation

public protocol AbstractAutocompleteResponseParser {

    /**
     The object that acts as the delegate of the autocomplete response parser.
     The SDK's parser does not retain the delegate, so keep a reference to it.
     */
    var delegate: ResponseParserDelegate? { get set }
    var maxGroups: Int? { get set }
    func parse(autocompleteResponseData: Data) throws -> CIOAutocompleteResponse
}
