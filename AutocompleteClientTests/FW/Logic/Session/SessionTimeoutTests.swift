//
//  SessionTimeoutTests.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class SessionTimeoutTests: XCTestCase {

    /// Minutes since the start of the test. The tests move this clock by hand.
    private var minute: Double = 0
    private lazy var clock = ClosureDateProvider { [unowned self] in
        return Date(timeIntervalSince1970: 1_800_000_000 + self.minute * 60)
    }

    /// New for every test, because the SDK keeps the session of an API key as long as the app runs.
    private let apiKey = UUID().uuidString
    private let otherAPIKey = UUID().uuidString

    /// The numbers reported as new sessions. The SDK sends a `session_start` event for each of them.
    private var startedSessions: [Int] = []
    private lazy var delegate = ClosureSessionManagerDelegate { [unowned self] _, to in
        self.startedSessions.append(to)
    }

    private let networkClient = RecordingNetworkClient()

    override func setUp() {
        super.setUp()
        self.clearSavedSessions()

        // Every ConstructorIO object of a test gets the clock and the network client of the test
        let container = DependencyContainer.sharedInstance
        let original = (container.sessionManager, container.networkClient)
        self.addTeardownBlock { (container.sessionManager, container.networkClient) = original }
        container.sessionManager = { apiKey in
            CIOSessionManager(dateProvider: self.clock, timeout: 1800, store: .shared(for: apiKey, date: self.clock.provideDate()))
        }
        container.networkClient = { self.networkClient }
    }

    override func tearDown() {
        self.clearSavedSessions()
        super.tearDown()
    }

    func testSession_Stays_WhileItIsInUse() {
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: NoSessionLoader())
        manager.delegate = self.delegate

        for minute in stride(from: 0.0, through: 120, by: 10) {
            XCTAssertEqual(self.session(of: manager, at: minute), 1, "A call every 10 minutes should keep the session.")
        }
        XCTAssertEqual(self.startedSessions, [], "Using a session should not report a new one.")
    }

    func testSession_Increments_ThirtyMinutesAfterItsLastUse() {
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: NoSessionLoader())
        manager.delegate = self.delegate

        XCTAssertEqual(self.session(of: manager, at: 0), 1)
        XCTAssertEqual(self.session(of: manager, at: 29), 1)
        XCTAssertEqual(self.session(of: manager, at: 58), 1, "The session is 58 minutes old, but was used 29 minutes ago.")
        XCTAssertEqual(self.session(of: manager, at: 88), 2, "The session was last used 30 minutes ago.")
        XCTAssertEqual(self.startedSessions, [2])
    }

    func testSession_SetByTheApp_StaysForThirtyMinutes() {
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: NoSessionLoader())
        manager.delegate = self.delegate

        XCTAssertEqual(self.session(of: manager, at: 0), 1)
        self.minute = 20
        manager.setSessionID(id: 100)

        XCTAssertEqual(self.session(of: manager, at: 49), 100, "The app set the number 29 minutes ago.")
        XCTAssertEqual(self.session(of: manager, at: 79), 101, "The session was last used 30 minutes ago.")
        XCTAssertEqual(self.startedSessions, [100, 101])
    }

    func testSession_SetByTheApp_WhileANewOneIsReported_IsUsedAtOnce() {
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: NoSessionLoader())
        let delegate = ClosureSessionManagerDelegate { _, to in
            if to == 2 {
                manager.setSessionID(id: 100)
            }
        }
        manager.delegate = delegate

        XCTAssertEqual(self.session(of: manager, at: 30), 100)
    }

    func testSession_ReturningToTheApp_RestartsTheTimeout() {
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: NoSessionLoader())

        XCTAssertEqual(self.session(of: manager, at: 0), 1)
        self.minute = 25
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)

        XCTAssertEqual(self.session(of: manager, at: 50), 1, "The user came back to the app 25 minutes ago.")
    }

    func testSession_StartingTheApp_RestartsTheTimeout() {
        XCTAssertEqual(self.session(of: self.startApp(at: 0), at: 0), 1)
        let manager = self.startApp(at: 25)

        XCTAssertEqual(self.session(of: manager, at: 50), 1, "The app was started 25 minutes ago.")
    }

    func testSession_LastUse_SurvivesAppRestart() {
        XCTAssertEqual(self.session(of: self.startApp(at: 0), at: 20), 1)
        XCTAssertEqual(self.session(of: self.startApp(at: 45), at: 45), 1, "The session was last used 25 minutes ago.")
        XCTAssertEqual(self.session(of: self.startApp(at: 70), at: 70), 1, "The session was last used 25 minutes ago.")
        XCTAssertEqual(self.session(of: self.startApp(at: 100), at: 100), 2, "The session was last used 30 minutes ago.")
    }

    func testSession_SavedByAnOlderVersion_TimesOutThirtyMinutesAfterItsStart() {
        // What version 4.10.0 saved for session 41, started at minute 0. It has no time of the last use and no API key.
        let saved = Data(base64Encoded: "YnBsaXN0MDDUAQIDBAUGBwpYJHZlcnNpb25ZJGFyY2hpdmVyVCR0b3BYJG9iamVjdHMSAAGGoF8QD05TS2V5ZWRBcmNoaXZlctEICVRyb290gAGjCwwTVSRudWxs0w0ODxARElYkY2xhc3NfECBjb25zdHJ1Y3Rvci5pby9zZXNzaW9uL2NyZWF0ZWRBdF8QGWNvbnN0cnVjdG9yLmlvL3Nlc3Npb24vaWSAAiNB2tJ0gAAAABAp0hQVFhdaJGNsYXNzbmFtZVgkY2xhc3Nlc18QH0NvbnN0cnVjdG9yQXV0b2NvbXBsZXRlLlNlc3Npb26iGBlfEB9Db25zdHJ1Y3RvckF1dG9jb21wbGV0ZS5TZXNzaW9uWE5TT2JqZWN0AAgAEQAaACQAKQAyADcASQBMAFEAUwBXAF0AZABrAI4AqgCsALUAtwC8AMcA0ADyAPUBFwAAAAAAAAIBAAAAAAAAABoAAAAAAAAAAAAAAAAAAAEg")

        UserDefaults.standard.set(saved, forKey: "constructor.io/session")

        XCTAssertEqual(self.session(of: self.startApp(at: 29), at: 29), 41)
        XCTAssertEqual(self.session(of: self.startApp(at: 30, apiKey: self.otherAPIKey), at: 30), 42, "Every API key should go on from the saved session.")
        XCTAssertEqual(self.session(of: self.startApp(at: 58), at: 58), 41, "The first API key now has its own saved session, last used 29 minutes ago.")
    }

    func testConstructorIO_SendsSessionStart_OnlyAfterABreak() {
        let constructorIO = self.makeConstructorIO()

        for minute in [0.0, 20, 40, 60, 90] {
            self.minute = minute
            constructorIO.trackInputFocus(searchTerm: "")
        }
        // Like starting the app again
        self.minute = 120
        _ = self.makeConstructorIO()

        XCTAssertEqual(self.sentEvents(), ["event 1", "event 1", "event 1", "event 1", "session_start 2", "event 2", "session_start 3"])
    }

    // MARK: Saving

    func testSession_AppThatCallsTheSDKOnEveryDefaultsChange_DoesNotLoop() {
        let manager = self.startApp(at: 0)
        self.minute = 10
        var calls = 0
        let observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { _ in
            calls += 1
            if calls < 20 {
                _ = manager.getSessionWithIncrement()
            }
        }
        defer { NotificationCenter.default.removeObserver(observer) }

        _ = manager.getSessionWithIncrement()

        XCTAssertGreaterThan(calls, 0, "Saving the session should notify the app, or this test proves nothing.")
        XCTAssertLessThan(calls, 20, "The call of the app should not save the session and notify the app again.")
    }

    func testSession_SavedLastUse_IsLessThanAMinuteOld() {
        let manager = self.startApp(at: 0)

        for minute in stride(from: 0.0, through: 60, by: 1.0 / 6) {
            XCTAssertEqual(self.session(of: manager, at: minute), 1)
            let saved = self.savedSession?.lastAccessedAt ?? 0
            XCTAssertLessThan(self.clock.provideDate().timeIntervalSince1970 - saved, 60, "Minute \(minute)")
        }
    }

    func testSession_LastUse_IsSaved_AfterTheClockIsSetBack() {
        let manager = self.startApp(at: 600)
        XCTAssertEqual(self.session(of: manager, at: 0), 1, "The user set the clock back by ten hours.")

        XCTAssertEqual(self.session(of: self.startApp(at: 30), at: 30), 2, "The session was last used 30 minutes ago.")
    }

    // MARK: Several ConstructorIO objects in one app

    func testSession_OfEachAPIKey_SurvivesAppRestart() {
        self.startApp(at: 0).setSessionID(id: 100)
        self.startApp(at: 0, apiKey: self.otherAPIKey).setSessionID(id: 200)

        XCTAssertEqual(self.session(of: self.startApp(at: 10), at: 10), 100)
        XCTAssertEqual(self.session(of: self.startApp(at: 10, apiKey: self.otherAPIKey), at: 10), 200)
    }

    func testConstructorIO_TwoAPIKeysInOneApp_BothSendSessionStart() {
        let first = self.makeConstructorIO()
        let second = self.makeConstructorIO(apiKey: self.otherAPIKey)

        for minute in [0.0, 31] {
            self.minute = minute
            first.trackInputFocus(searchTerm: "")
            second.trackInputFocus(searchTerm: "")
        }

        XCTAssertEqual(self.sentEvents(), ["event 1", "session_start 2", "event 2"])
        XCTAssertEqual(self.sentEvents(apiKey: self.otherAPIKey), ["event 1", "session_start 2", "event 2"])
    }

    func testConstructorIO_GivenAnotherAPIKey_UsesTheSessionOfThatKey() {
        let constructorIO = self.makeConstructorIO()
        let sessionManager = constructorIO.sessionManager
        let other = self.makeConstructorIO(apiKey: self.otherAPIKey)
        other.sessionID = 200

        self.minute = 31
        constructorIO.config = ConstructorIOConfig(apiKey: self.otherAPIKey)
        constructorIO.trackInputFocus(searchTerm: "")
        other.trackInputFocus(searchTerm: "")

        XCTAssertEqual(self.sentEvents(apiKey: self.otherAPIKey), ["session_start 200", "session_start 201", "event 201", "event 201"])
        XCTAssertTrue(constructorIO.sessionManager === sessionManager, "The app may have set its own delegate there.")
    }

    func testConstructorIO_TwoObjectsInOneApp_ShareTheSession() {
        let app = self.makeConstructorIO()
        let searchScreen = self.makeConstructorIO()

        for (minute, constructorIO) in [(0.0, app), (20, app), (40, searchScreen), (60, searchScreen), (80, app)] {
            self.minute = minute
            constructorIO.trackInputFocus(searchTerm: "")
        }
        XCTAssertEqual(self.sentEvents(), Array(repeating: "event 1", count: 5), "The user was active the whole time.")

        self.minute = 110
        app.trackInputFocus(searchTerm: "")
        searchScreen.trackInputFocus(searchTerm: "")
        XCTAssertEqual(self.sentEvents().dropFirst(5), ["session_start 2", "event 2", "event 2"], "One break should start one session.")

        self.minute = 140
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)
        XCTAssertEqual(self.sentEvents().dropFirst(8), ["session_start 3"], "Both objects notice the return to the app, one should report it.")
    }

    // MARK: Calls from several threads

    func testSession_IncrementsOnce_IfThreadsCallAtTheSameTimeAfterABreak() {
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: NoSessionLoader())
        let reported = NSCountedSet()
        let lock = NSLock()
        let delegate = ClosureSessionManagerDelegate { _, to in
            lock.lock()
            reported.add(to)
            lock.unlock()
        }
        manager.delegate = delegate

        for round in 1...5000 {
            self.minute += 31
            self.runOnThreads(4) {
                _ = manager.getSessionWithIncrement()
            }

            XCTAssertEqual(manager.getSessionWithoutIncrement(), round + 1, "One break should raise the number once.")
            XCTAssertEqual(reported.count(for: round + 1), 1, "One break should be reported once.")
        }
    }

    func testSession_IsNotLocked_WhileItIsSavedAndReported() {
        // Both can run code of the app, and that code can wait for another thread that uses the SDK.
        let manager = self.startApp(at: 0)
        var answers: [DispatchTimeoutResult] = []
        let useTheSDKOnAnotherThread = {
            guard Thread.isMainThread else { return }
            answers.append(self.waitForBackgroundUse(of: manager))
        }
        let observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { _ in
            useTheSDKOnAnotherThread()
        }
        defer { NotificationCenter.default.removeObserver(observer) }
        let delegate = ClosureSessionManagerDelegate { _, _ in useTheSDKOnAnotherThread() }
        manager.delegate = delegate

        XCTAssertEqual(self.session(of: manager, at: 31), 2)

        XCTAssertGreaterThanOrEqual(answers.count, 2, "Saving and reporting should both run code of the app, or this test proves nothing.")
        XCTAssertFalse(answers.contains(.timedOut), "The other thread should not have to wait for the save or for the report.")
    }

    func testSession_SavedFromABackgroundThread_DoesNotWaitForTheMainThread() {
        // Every save calls this observer on the main thread, which is busy waiting for the SDK.
        let observer = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { _ in }
        defer { NotificationCenter.default.removeObserver(observer) }
        let manager = self.startApp(at: 0)
        self.minute = 10

        XCTAssertEqual(self.waitForBackgroundUse(of: manager), .success, "The app would hang.")

        self.finishWorkOnMainThread()
        XCTAssertEqual(self.savedSession?.lastAccessedAt, self.clock.provideDate().timeIntervalSince1970, "The last use should still be saved.")
    }

    func testSession_SavedLate_KeepsTheNumberSetMeanwhile() {
        let manager = self.startApp(at: 0)
        self.minute = 30
        XCTAssertEqual(self.waitForBackgroundUse(of: manager), .success)
        XCTAssertEqual(manager.getSessionWithoutIncrement(), 2)

        // The save of session 2 still waits for the main thread.
        manager.setSessionID(id: 100)
        self.finishWorkOnMainThread()

        XCTAssertEqual(self.savedSession?.id, 100)
    }
}

// MARK: - Helpers

private extension SessionTimeoutTests {

    func session(of manager: SessionManager, at minute: Double) -> Int {
        self.minute = minute
        return manager.getSessionWithIncrement()
    }

    /// Does what the SDK does when an app starts: it loads the saved session.
    func startApp(at minute: Double, apiKey: String? = nil) -> SessionManager {
        self.minute = minute
        let manager = CIOSessionManager(dateProvider: self.clock, timeout: 1800, sessionLoader: CIOSessionLoader(apiKey: apiKey ?? self.apiKey))
        manager.setup()
        return manager
    }

    var savedSession: Session? {
        return CIOSessionLoader(apiKey: self.apiKey).loadSession()
    }

    func clearSavedSessions() {
        CIOSessionLoader(apiKey: self.apiKey).clearSession()
        CIOSessionLoader(apiKey: self.otherAPIKey).clearSession()
    }

    /// Every request sent with the API key so far, as its kind and its session number.
    func sentEvents(apiKey: String? = nil) -> [String] {
        return self.networkClient.requests.compactMap { request in
            let items = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
            guard items.contains(URLQueryItem(name: "key", value: apiKey ?? self.apiKey)) else { return nil }
            return (request.url!.absoluteString.contains("session_start") ? "session_start " : "event ") + items.first { $0.name == "s" }!.value!
        }
    }

    func makeConstructorIO(apiKey: String? = nil) -> ConstructorIO {
        return ConstructorIO(config: ConstructorIOConfig(apiKey: apiKey ?? self.apiKey))
    }
}

extension XCTestCase {

    /// Runs the block on several threads at once and waits for all of them.
    func runOnThreads(_ count: Int, _ block: @escaping () -> Void) {
        let start = DispatchGroup()
        let end = DispatchGroup()
        for _ in 0..<count {
            start.enter()
            end.enter()
        }
        for _ in 0..<count {
            Thread.detachNewThread {
                start.leave()
                start.wait()
                block()
                end.leave()
            }
        }
        XCTAssertEqual(end.wait(timeout: .now() + 5), .success, "The threads did not finish.")
    }

    /// Uses the session on a background thread, while the main thread waits for it.
    func waitForBackgroundUse(of manager: SessionManager) -> DispatchTimeoutResult {
        let done = DispatchSemaphore(value: 0)
        Thread.detachNewThread {
            _ = manager.getSessionWithIncrement()
            done.signal()
        }
        return done.wait(timeout: .now() + 2)
    }

    /// Runs everything that waits for the main thread.
    func finishWorkOnMainThread() {
        let done = self.expectation(description: "The main thread has nothing left to do")
        DispatchQueue.main.async { done.fulfill() }
        self.wait(for: [done], timeout: 2)
    }
}

private class RecordingNetworkClient: NetworkClient {
    private(set) var requests: [URLRequest] = []

    func execute(_ request: URLRequest, completionHandler: @escaping (_ response: NetworkResponse) -> Void) {
        self.requests.append(request)
    }
}
