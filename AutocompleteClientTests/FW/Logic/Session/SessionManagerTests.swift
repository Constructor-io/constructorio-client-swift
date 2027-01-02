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

    func testContainer_SavesTheLastUse_WhenTheAppEntersTheBackground_EvenIfTheObjectIsGone() throws {
        let apiKey = UUID().uuidString
        let loader = CIOSessionLoader(apiKey: apiKey)
        defer { loader.clearSession() }

        DependencyContainer.sharedInstance.sessionManager(apiKey).setup()
        let firstUse = try XCTUnwrap(loader.loadSession()).lastAccessedAt
        DependencyContainer.sharedInstance.sessionManager(apiKey).setup()
        XCTAssertEqual(try XCTUnwrap(loader.loadSession()).lastAccessedAt, firstUse, "The SDK should save at most once a minute, or this test proves nothing.")
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)

        XCTAssertGreaterThan(try XCTUnwrap(loader.loadSession()).lastAccessedAt, firstUse, "A screen can have an object of its own, which is gone when the user leaves the app.")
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

    func testSession_LastUse_IsSaved_WhenTheAppEntersTheBackground() {
        var now = Date(timeIntervalSince1970: 1_800_000_000)
        let clock = ClosureDateProvider { now }
        let loader = RecordingSessionLoader()
        let store = CIOSessionManager.Store(loader: loader, date: now)
        let managers = (1...2).map { _ in CIOSessionManager(dateProvider: clock, timeout: 1800, store: store) }

        managers[0].setup()
        now.addTimeInterval(59)
        managers[1].setup()
        XCTAssertEqual(loader.savedSessions.count, 1, "The SDK should save at most once a minute, or this test proves nothing.")
        withExtendedLifetime(managers) {
            for _ in 1...2 {
                now.addTimeInterval(600)
                NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
            }
        }

        XCTAssertEqual(loader.savedSessions.map { $0.lastAccessedAt }, [1_800_000_000, 1_800_000_059], "The second use should be saved once. Entering the background is not a use.")
    }

    func testSession_WaitingSave_IsDone_ByTheNextCallOnTheMainThread() {
        let loader = RecordingSessionLoader()
        let manager = self.managerWithWaitingSaves(1, loader: loader)

        _ = manager.getSessionWithIncrement()

        XCTAssertEqual(loader.savedSessions.map { $0.id }, [1, 2], "iOS can end the app before the main thread gets to the waiting save.")
    }

    func testSession_WaitingSave_IsDone_WhenTheAppEntersTheBackground() {
        let loader = RecordingSessionLoader()
        let manager = self.managerWithWaitingSaves(1, loader: loader)

        withExtendedLifetime(manager) {
            NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        }

        XCTAssertEqual(loader.savedSessions.map { $0.id }, [1, 2], "iOS can end the app before the main thread gets to the waiting save.")
    }

    func testSession_WaitingSave_IsDone_IfTheObjectIsGone() {
        let loader = RecordingSessionLoader()
        _ = self.managerWithWaitingSaves(1, loader: loader)

        self.finishWorkOnMainThread()

        XCTAssertEqual(loader.savedSessions.map { $0.id }, [1, 2], "An app may create an object for a single call.")
    }

    func testSession_SeveralWaitingSaves_SaveOnce() {
        let loader = RecordingSessionLoader()
        let manager = self.managerWithWaitingSaves(3, loader: loader)
        // Like an app that answers every save with an SDK call, so the next waiting save finds a later use
        loader.onSave = { [unowned manager] in _ = manager.getSessionWithIncrement() }

        self.finishWorkOnMainThread()

        XCTAssertEqual(loader.savedSessions.map { $0.id }, [1, 2])
    }

    func testSession_New_IsReported_IfTheAppReplacesItsObjectDuringTheSave() {
        let loader = RecordingSessionLoader()
        let manager = CIOSessionManager(dateProvider: CurrentTimeDateProvider(), timeout: 1800, sessionLoader: loader)
        var reported: [Int] = []
        var delegate: ClosureSessionManagerDelegate? = ClosureSessionManagerDelegate { _, to in reported.append(to) }
        manager.delegate = delegate
        // Like an app that creates a new ConstructorIO object whenever UserDefaults changes
        loader.onSave = { delegate = nil }

        manager.setSessionID(id: 200)

        XCTAssertEqual(reported, [200], "After the save, nobody is left to send session_start.")
    }

    func testSession_SwitchedDuringACall_FinishesTheCallWithTheFirstAPIKey() {
        let clock = ClosureDateProvider { Date() }
        let loader = RecordingSessionLoader()
        let manager = CIOSessionManager(dateProvider: clock, timeout: 1800, sessionLoader: loader)
        manager.setSessionID(id: 200)
        // 31 minutes later, like another thread that gives the object another API key while this call runs
        clock.provideDateClosure = {
            clock.provideDateClosure = { Date() }
            manager.switchSession(to: TestConstants.testApiKey)
            return Date().addingTimeInterval(1860)
        }

        XCTAssertEqual(manager.getSessionWithIncrement(), 201, "The request already has the first API key.")
        XCTAssertEqual(loader.savedSessions.map { $0.id }, [200, 201])
    }

    func testStore_IsTheSame_IfThreadsAskForItAtTheSameTime() {
        self.continueAfterFailure = false
        let lock = NSLock()
        let apiKeys = (1...500).map { _ in UUID().uuidString }
        for apiKey in apiKeys {
            var stores: [CIOSessionManager.Store] = []
            self.runOnThreads(4) {
                let store = CIOSessionManager.Store.shared(for: apiKey)
                lock.lock()
                stores.append(store)
                lock.unlock()
            }
            XCTAssertTrue(stores.allSatisfy { $0 === stores[0] }, "With two stores, one API key would have two sessions.")
        }

        // The stores stay in memory and save themselves when a test enters the background. Do it now, so nothing is left in the saved data.
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        apiKeys.forEach { CIOSessionLoader(apiKey: $0).clearSession() }
    }

    /// Uses session 1 on the main thread. 30 minutes later, other threads use session 2, and each of them leaves its save to the main thread.
    private func managerWithWaitingSaves(_ count: Int, loader: RecordingSessionLoader) -> SessionManager {
        var now = Date()
        let manager = CIOSessionManager(dateProvider: ClosureDateProvider { now }, timeout: 1800, sessionLoader: loader)
        manager.setup()
        now.addTimeInterval(1800)
        for _ in 1...count {
            XCTAssertEqual(self.waitForBackgroundUse(of: manager), .success)
        }
        XCTAssertEqual(manager.getSessionWithoutIncrement(), 2)
        XCTAssertEqual(loader.savedSessions.map { $0.id }, [1], "The save of session 2 should still wait, or this test proves nothing.")
        return manager
    }
}

private class RecordingSessionLoader: NoSessionLoader {
    private(set) var savedSessions: [Session] = []
    var onSave: () -> Void = {}

    override func saveSession(_ session: Session) {
        self.savedSessions.append(session)
        self.onSave()
    }
}
