//
//  SessionManagerTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class SessionManagerTests: XCTestCase {

    override func setUp() {
        super.setUp()
        // Every new API key goes on from the session that the tests of an older version left in the simulator
        UserDefaults.standard.removeObject(forKey: Constants.Session.key)
    }

    func testSession_StartsAtOne() {
        let manager = CIOSessionManager(dateProvider: CurrentTimeDateProvider(), timeout: 30, sessionLoader: NoSessionLoader())
        XCTAssertEqual(manager.getSessionWithIncrement(), 1, "Initial session should be 1.")
    }

    func testSession_Stays_IfTimeoutIsNotReached() {
        let manager = CIOSessionManager(dateProvider: CurrentTimeDateProvider(), timeout: 30, sessionLoader: NoSessionLoader())
        let first = manager.getSessionWithIncrement()
        let second = manager.getSessionWithIncrement()
        XCTAssertEqual(first, second, "Calling getSessionWithIncrement multiple times before timing out should not increment the session.")
    }

    func testSession_Increments_IfTimeoutIsReached() {
        let initialDate = Date()
        let initialTimeout: TimeInterval = 30
        let dateProvider = ClosureDateProvider { () -> Date in
            return initialDate
        }
        let manager = CIOSessionManager(dateProvider: dateProvider, timeout: initialTimeout, sessionLoader: NoSessionLoader())
        let initialSession = manager.getSessionWithIncrement()

        dateProvider.provideDateClosure = {
            return initialDate.addingTimeInterval(initialTimeout)
        }

        let nextSession = manager.getSessionWithIncrement()

        XCTAssertEqual(nextSession, initialSession + 1, "After reaching timeout, getSessionWithIncrement() should return incremented value.")
    }

    func testSession_Increments_IfTimeoutIsZero() {
        let dateProvider = CurrentTimeDateProvider()

        let manager = CIOSessionManager(dateProvider: dateProvider, timeout: 0, sessionLoader: NoSessionLoader())

        var lastSession = manager.getSessionWithIncrement()

        for _ in 1...1000 {
            let newSession = manager.getSessionWithIncrement()
            XCTAssertEqual(lastSession + 1, newSession, "Session value should increment each time if timeout is zero.")
            lastSession = newSession
        }
    }

    func testSession_IsLoaded_WhenManagerIsInitialized() {
        let sessionLoader = CIOSessionLoader(apiKey: TestConstants.testApiKey)
        let id = 19483
        let session = Session(id: id, createdAt: Date().timeIntervalSince1970)

        sessionLoader.clearSession()
        sessionLoader.saveSession(session)

        let manager = CIOSessionManager(dateProvider: CurrentTimeDateProvider(), timeout: 1800, sessionLoader: sessionLoader)

        XCTAssertEqual(session.id, manager.session.id, "Existing session should load when manager is initialized.")
    }

    func testContainer_LoadsAndSavesTheSession_AndTimesOutAfterThirtyMinutes() throws {
        for (minutesAgo, expected) in [(29.0, 7), (31, 8)] {
            let apiKey = UUID().uuidString
            let loader = CIOSessionLoader(apiKey: apiKey)
            defer { loader.clearSession() }
            loader.saveSession(Session(id: 7, createdAt: Date().timeIntervalSince1970 - minutesAgo * 60))

            XCTAssertEqual(DependencyContainer.sharedInstance.sessionManager(apiKey).getSessionWithIncrement(), expected)
            XCTAssertEqual(try XCTUnwrap(loader.loadSession()).lastAccessedAt, Date().timeIntervalSince1970, accuracy: 60)
            XCTAssertNotNil(UserDefaults.standard.data(forKey: "constructor.io/session/apiKey/" + apiKey), "Later versions of the SDK look for this entry.")
        }
    }

    func testContainer_SharesTheSession_BetweenObjectsWithTheSameAPIKey() {
        let (apiKey, otherAPIKey) = (UUID().uuidString, UUID().uuidString)
        defer { [apiKey, otherAPIKey].forEach { CIOSessionLoader(apiKey: $0).clearSession() } }
        let sessionManager = DependencyContainer.sharedInstance.sessionManager
        let first = sessionManager(apiKey)
        let second = sessionManager(apiKey)
        let other = sessionManager(otherAPIKey)

        first.setSessionID(id: 100)

        XCTAssertEqual(second.getSessionWithoutIncrement(), 100)
        XCTAssertEqual(other.getSessionWithIncrement(), 1, "Another API key has its own session.")
    }

    func testSession_Increments_IfAppEntersForegroundAndTimesOut() {
        let expectation = self.expectation(description: "Invalid session should increment after application comes to foreground.")

        let timeout: TimeInterval = 0.05
        let sessionManager = CIOSessionManager(dateProvider: CurrentTimeDateProvider(), timeout: timeout, sessionLoader: NoSessionLoader())
        let delegate = ClosureSessionManagerDelegate { from, to in
            XCTAssertEqual(from, 1)
            XCTAssertEqual(to, 2)
            expectation.fulfill()
        }
        sessionManager.delegate = delegate

        // delay posting the notification so the session can time out
        sleep(1)

        NotificationCenter.default.post(Notification(name: UIApplication.willEnterForegroundNotification))

        self.wait(for: [expectation], timeout: 5.0)
    }

    func testSession_IsStoredSuccessfully_AfterCallingSave() {
        let loader = CIOSessionLoader(apiKey: TestConstants.testApiKey)

        let id = Int(arc4random()) % Int.max
        let session = Session(id: id, createdAt: Date().timeIntervalSince1970)

        loader.saveSession(session)

        let loadedSession = loader.loadSession()
        XCTAssertNotNil(loadedSession, "After calling save, session should be loadable.")
        XCTAssertEqual(session.id, loadedSession!.id, "Loaded session should have the same id.")
    }

    func testSession_IsCleared_AfterCallingClearSession() {
        let loader = CIOSessionLoader(apiKey: TestConstants.testApiKey)

        let id = Int(arc4random()) % Int.max
        let session = Session(id: id, createdAt: Date().timeIntervalSince1970)

        loader.saveSession(session)

        let loadedSession = loader.loadSession()
        XCTAssertNotNil(loadedSession, "After calling save, session should be loadable.")

        loader.clearSession()

        let loadedSessionAfterClear = loader.loadSession()
        XCTAssertNil(loadedSessionAfterClear, "After calling clear, session should be nil.")
    }

    func testStore_IsTheSame_IfThreadsAskForItAtTheSameTime() {
        self.continueAfterFailure = false
        let lock = NSLock()
        for _ in 1...500 {
            let apiKey = UUID().uuidString
            var stores: [CIOSessionManager.Store] = []
            self.runOnThreads(4) {
                let store = CIOSessionManager.Store.shared(for: apiKey)
                lock.lock()
                stores.append(store)
                lock.unlock()
            }
            XCTAssertTrue(stores.allSatisfy { $0 === stores[0] }, "With two stores, one API key would have two sessions.")
        }
    }
}
