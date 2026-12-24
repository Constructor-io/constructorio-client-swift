//
//  MockCommons.swift
//  AutocompleteClientTests
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import OHHTTPStubs
import OHHTTPStubsSwift
import XCTest

public typealias Matcher = HTTPStubsTestBlock
public typealias Builder = HTTPStubsResponseBlock

public func http(_ statusCode: Int32, data: Data = "".data(using: String.Encoding.utf8)!) -> HTTPStubsResponseBlock {
    return { _ in
        return HTTPStubsResponse(data: data, statusCode: statusCode, headers: nil)
    }
}

public func noConnectivity() -> HTTPStubsResponseBlock {
    return { _ in
        let error = NSError(domain: NSURLErrorDomain, code: URLError.notConnectedToInternet.rawValue, userInfo: nil)
        return HTTPStubsResponse(error: error)
    }
}

@discardableResult
public func stub(_ matcher: @escaping Matcher, _ builder: @escaping Builder) -> HTTPStubsDescriptor {
    return stub(condition: matcher, response: builder)
}
