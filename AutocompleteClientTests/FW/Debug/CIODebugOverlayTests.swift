//
//  CIODebugOverlayTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class CIODebugOverlayTests: XCTestCase {

    private let screen = CGRect(x: 0, y: 0, width: 390, height: 844)

    private var overlay: CIODebugOverlay!
    private var isAppActive = true
    private var createdWindows = 0

    // Stand in for two clients, which the overlay only knows by their identifiers
    private let firstClient = NSObject()
    private let secondClient = NSObject()

    override func setUp() {
        super.setUp()
        self.isAppActive = true
        self.createdWindows = 0
        self.overlay = CIODebugOverlay(makeWindow: { [unowned self] in
            guard self.isAppActive else {
                return nil
            }
            self.createdWindows += 1
            return CIODebugOverlayWindow(frame: self.screen)
        })
    }

    override func tearDown() {
        self.setDebugMode(false, for: self.firstClient)
        self.setDebugMode(false, for: self.secondClient)
        self.overlay = nil
        super.tearDown()
    }

    private func setDebugMode(_ isEnabled: Bool, for client: NSObject) {
        self.overlay.setDebugMode(isEnabled, for: ObjectIdentifier(client))
        self.waitForMainQueue()
    }

    private func waitForMainQueue() {
        let expectation = self.expectation(description: "The main queue should run the blocks added so far.")
        DispatchQueue.main.async { expectation.fulfill() }
        self.wait(for: [expectation], timeout: 5)
    }

    // MARK: Show and hide

    func testOverlay_WithoutDebugMode_CreatesNoWindow() {
        self.setDebugMode(false, for: self.firstClient)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

        XCTAssertNil(self.overlay.window)
        XCTAssertEqual(self.createdWindows, 0)
    }

    func testOverlay_FollowsDebugMode() throws {
        self.setDebugMode(true, for: self.firstClient)
        let window = try XCTUnwrap(self.overlay.window)
        XCTAssertFalse(window.isHidden)
        XCTAssertGreaterThan(window.windowLevel, .alert)

        self.setDebugMode(false, for: self.firstClient)
        XCTAssertNil(self.overlay.window)
        XCTAssertTrue(window.isHidden)
    }

    func testOverlay_StaysUntilTheLastClientLeavesDebugMode() {
        self.setDebugMode(true, for: self.firstClient)
        self.setDebugMode(true, for: self.secondClient)
        XCTAssertEqual(self.createdWindows, 1)

        self.setDebugMode(false, for: self.firstClient)
        XCTAssertNotNil(self.overlay.window)

        self.setDebugMode(false, for: self.secondClient)
        XCTAssertNil(self.overlay.window)
    }

    func testOverlay_BeforeTheAppIsActive_WaitsForIt() {
        self.isAppActive = false
        self.setDebugMode(true, for: self.firstClient)
        XCTAssertNil(self.overlay.window)

        self.isAppActive = true
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        XCTAssertNotNil(self.overlay.window)
    }

    func testOverlay_WhenTurnedOffBeforeTheAppIsActive_StaysHidden() {
        self.isAppActive = false
        self.setDebugMode(true, for: self.firstClient)
        self.setDebugMode(false, for: self.firstClient)

        self.isAppActive = true
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        XCTAssertNil(self.overlay.window)
    }

    func testOverlay_FromABackgroundThread_CreatesTheWindowOnTheMainThread() {
        let created = self.expectation(description: "The window should be created.")
        let overlay = CIODebugOverlay(makeWindow: {
            XCTAssertTrue(Thread.isMainThread)
            created.fulfill()
            return nil
        })
        let client = ObjectIdentifier(self.firstClient)

        DispatchQueue.global().async { overlay.setDebugMode(true, for: client) }

        self.wait(for: [created], timeout: 5)
        overlay.setDebugMode(false, for: client)
        self.waitForMainQueue()
    }

    // MARK: Touches

    func testWindow_OnlyTakesTouchesOnTheButton() throws {
        self.setDebugMode(true, for: self.firstClient)
        let window = try XCTUnwrap(self.overlay.window)
        let controller = try XCTUnwrap(window.rootViewController as? CIODebugOverlayViewController)
        window.layoutIfNeeded()

        XCTAssertTrue(window.hitTest(controller.button.center, with: nil) === controller.button)
        XCTAssertNil(window.hitTest(CGPoint(x: 100, y: 100), with: nil))
        XCTAssertFalse(window.canBecomeKey, "The button should not take the keyboard from the host app.")
    }

    // MARK: Button

    func testButton_HasSizeAndAccessibility() {
        let button = CIODebugButton()

        XCTAssertEqual(button.bounds.size, CGSize(width: 56, height: 56))
        XCTAssertEqual(button.accessibilityIdentifier, "cio-debug-button")
        XCTAssertEqual(button.accessibilityLabel, "Constructor debug")
        XCTAssertNotNil(CIODebugButtonImage.image)
    }

    func testButton_StaysInBoundsWhenDroppedOutsideAndResized() {
        let controller = CIODebugOverlayViewController()
        controller.view.frame = self.screen
        controller.view.layoutIfNeeded()
        XCTAssertGreaterThan(controller.button.center.x, self.screen.midX)
        XCTAssertGreaterThan(controller.button.center.y, self.screen.midY)

        controller.dropButton(at: CGPoint(x: 1000, y: 1000))
        let droppedCenter = controller.button.center
        XCTAssertTrue(self.screen.contains(controller.button.frame))

        controller.view.frame = CGRect(x: 0, y: 0, width: 844, height: 390)
        controller.view.layoutIfNeeded()
        XCTAssertTrue(controller.view.bounds.contains(controller.button.frame))

        controller.view.frame = self.screen
        controller.view.layoutIfNeeded()
        XCTAssertEqual(controller.button.center, droppedCenter, "Rotating back should return the button to where it was dropped.")
    }

    func testClamp_KeepsTheButtonInsideOfTheSafeArea() {
        let safeBounds = CGRect(x: 10, y: 50, width: 300, height: 600)

        XCTAssertEqual(CIODebugOverlayViewController.clamp(CGPoint(x: -50, y: 0), to: safeBounds), CGPoint(x: 46, y: 86))
        XCTAssertEqual(CIODebugOverlayViewController.clamp(CGPoint(x: 900, y: 900), to: safeBounds), CGPoint(x: 274, y: 614))
        XCTAssertEqual(CIODebugOverlayViewController.clamp(CGPoint(x: 100, y: 200), to: safeBounds), CGPoint(x: 100, y: 200))
        XCTAssertEqual(CIODebugOverlayViewController.clamp(.zero, to: CGRect(x: 0, y: 0, width: 40, height: 40)), CGPoint(x: 20, y: 20))
    }

    // MARK: Debug screen

    func testDebugScreen_HasTheTabsAndOpensWithTheEvents() throws {
        let debugScreen = CIODebugViewController()
        let tabs = try XCTUnwrap(debugScreen.viewControllers)

        XCTAssertEqual(tabs.map { $0.tabBarItem.title }, ["Events", "Tracking Journeys"])
        XCTAssertTrue(tabs.allSatisfy { $0.tabBarItem.image != nil }, "Every tab should have an icon.")
        let contents = tabs.map { ($0 as? UINavigationController)?.viewControllers.first }
        XCTAssertTrue(contents.first is CIODebugEventsViewController)
        XCTAssertTrue(contents.last is CIODebugJourneysViewController)
        XCTAssertEqual(debugScreen.openTab, .events)
        XCTAssertEqual(debugScreen.modalPresentationStyle, .fullScreen)
    }

    func testDebugScreen_OpensWithTheGivenTab() {
        XCTAssertEqual(CIODebugViewController(openTab: .journeys).selectedIndex, 1)
    }

    func testDebugScreen_CanBeClosedFromEveryTab() throws {
        let debugScreen = CIODebugViewController()
        var closeCount = 0
        debugScreen.onClose = { closeCount += 1 }

        for tab in try XCTUnwrap(debugScreen.viewControllers) {
            let content = try XCTUnwrap((tab as? UINavigationController)?.viewControllers.first)
            let closeButton = try XCTUnwrap(content.navigationItem.leftBarButtonItem)
            XCTAssertEqual(closeButton.title, "Close")
            _ = closeButton.target?.perform(closeButton.action)
        }
        XCTAssertEqual(closeCount, 2)
    }
}
