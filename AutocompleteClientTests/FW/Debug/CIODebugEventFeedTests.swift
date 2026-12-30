//
//  CIODebugEventFeedTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import OHHTTPStubs
import XCTest

class CIODebugEventFeedTests: XCTestCase {

    final class Listener: CIODebugEventListener {
        var urls: [URL?] = []
        var onEvent: () -> Void = {}

        func didTrack(event: CIODebugEvent) {
            self.urls.append(event.url)
            self.onEvent()
        }
    }

    private var listener: Listener!

    override func setUp() {
        super.setUp()
        stub({ _ in true }, http(200))
        self.listener = Listener()
        CIODebugEventFeed.shared.addListener(self.listener)
    }

    override func tearDown() {
        CIODebugEventFeed.shared.removeListener(self.listener)
        OHHTTPStubs.removeAllStubs()
        super.tearDown()
    }

    private func track(with client: ConstructorIO) {
        let completed = self.expectation(description: "The tracking call should complete.")
        client.trackInputFocus(searchTerm: "corn") { _ in completed.fulfill() }
        self.wait(for: [completed], timeout: 5)
    }

    private func focusEventKeys() -> [String] {
        return self.listener.urls.compactMap { $0 }
            .filter { $0.query?.contains("action=focus") ?? false }
            .compactMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "key" }?.value }
    }

    func testFeed_DeliversTheEventsOfAllClientsInDebugMode() {
        let first = ConstructorIO(config: ConstructorIOConfig(apiKey: "first", debugMode: true))
        let second = ConstructorIO(config: ConstructorIOConfig(apiKey: "second", debugMode: true))
        let silent = ConstructorIO(config: ConstructorIOConfig(apiKey: "silent"))

        self.track(with: first)
        self.track(with: silent)
        self.track(with: second)

        XCTAssertEqual(self.focusEventKeys(), ["first", "second"])
    }

    func testFeed_AfterRemovingTheListener_DeliversNothing() {
        CIODebugEventFeed.shared.removeListener(self.listener)
        self.track(with: ConstructorIO(config: ConstructorIOConfig(apiKey: "first", debugMode: true)))

        XCTAssertTrue(self.listener.urls.isEmpty)
    }

    func testFeed_DoesNotRetainItsListeners() {
        weak var weakListener: Listener?
        autoreleasepool {
            let listener = Listener()
            weakListener = listener
            CIODebugEventFeed.shared.addListener(listener)
        }
        XCTAssertNil(weakListener)
    }
}
