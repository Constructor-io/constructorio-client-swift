//
//  AutocompleteViewControllerMemoryTests.swift
//  AutocompleteClientTests
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class AutocompleteViewControllerMemoryTests: XCTestCase {

    // The view controller creates its own ConstructorIO, which can send a session start event. This keeps it off the network.
    private class NoNetworkClient: NetworkClient {
        func execute(_ request: URLRequest, completionHandler: @escaping (_ response: NetworkResponse) -> Void) {}
    }

    private var networkClient: (() -> NetworkClient)!

    override func setUp() {
        super.setUp()
        self.networkClient = DependencyContainer.sharedInstance.networkClient
        DependencyContainer.sharedInstance.networkClient = { NoNetworkClient() }
    }

    override func tearDown() {
        DependencyContainer.sharedInstance.networkClient = self.networkClient
        super.tearDown()
    }

    func testAutocompleteViewController_IsReleased_AfterItsViewWasLoaded() {
        weak var weakViewController: CIOAutocompleteViewController?

        autoreleasepool {
            let viewController = CIOAutocompleteViewController(config: TestConstants.testConfig)
            viewController.loadViewIfNeeded()
            weakViewController = viewController

            XCTAssertTrue(viewController.constructorIO.autocompleteParser.delegate === viewController, "The parser should ask the view controller which results to show.")
        }

        XCTAssertNil(weakViewController, "The view controller should be released when nothing else refers to it.")
    }
}
