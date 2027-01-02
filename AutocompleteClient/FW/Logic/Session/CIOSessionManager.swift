//
//  CIOSessionManager.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import Foundation
import UIKit

class CIOSessionManager: SessionManager {

    /**
     Holds the session of an API key and saves it. All `ConstructorIO` objects with this key share one store, so they send the same session number and one `session_start` event per session.
     */
    class Store {
        private static let storesLock = NSLock()
        private static var stores: [String: Store] = [:]

        private let loader: SessionLoader
        fileprivate let lock = NSLock()
        fileprivate var session: Session
        /// The session as it was saved last. Only the main thread uses it.
        private var savedSession: Session?

        /// Reads the session with the lock, because another thread can replace it at the same time.
        fileprivate var currentSession: Session {
            self.lock.lock()
            defer { self.lock.unlock() }
            return self.session
        }

        init(loader: SessionLoader, date: Date) {
            self.loader = loader
            self.session = loader.loadSession() ?? Session(id: 1, createdAt: date.timeIntervalSince1970)

            NotificationCenter.default.addObserver(self, selector: #selector(applicationDidEnterBackground(_:)), name: UIApplication.didEnterBackgroundNotification, object: nil)
        }

        static func shared(for apiKey: String, date: Date = Date()) -> Store {
            self.storesLock.lock()
            defer { self.storesLock.unlock() }
            if let store = self.stores[apiKey] {
                return store
            }
            let store = Store(loader: CIOSessionLoader(apiKey: apiKey), date: date)
            self.stores[apiKey] = store
            return store
        }

        @objc
        private func applicationDidEnterBackground(_ notification: Notification) {
            // iOS can end the app from now on, so nothing should be left for a later save
            self.saveSession(interval: 0)
        }

        /**
         Saves the session, unless it is saved already, or the saved one has the same number and its last use is less than the interval away. Every save sends `UserDefaults.didChangeNotification`, and an app that answers it with an SDK call would loop if every use was saved.

         Only the main thread saves. On another thread, `UserDefaults` waits for the app's observers on the main thread, which may itself be waiting for the SDK. A save that has to wait writes the session that is current by then, so it can't bring an old number back.
         */
        fileprivate func saveSession(interval: TimeInterval = Constants.Query.sessionSaveIntervalInSeconds) {
            guard Thread.isMainThread else {
                DispatchQueue.main.async { self.saveSession(interval: interval) }
                return
            }
            let session = self.currentSession
            if let saved = self.savedSession, saved === session || (saved.id == session.id && abs(session.lastAccessedAt - saved.lastAccessedAt) < interval) {
                return
            }
            // Set before the save, because the save runs the app's observers, and an SDK call in one of them would save again
            self.savedSession = session
            self.loader.saveSession(session)
        }
    }

    weak var delegate: CIOSessionManagerDelegate?

    let timeout: TimeInterval
    let dateProvider: DateProvider
    /// Another thread can switch it during a call. So a call copies it first and uses only the copy.
    private var store: Store

    var session: Session {
        return self.store.currentSession
    }

    init(dateProvider: DateProvider, timeout: TimeInterval, store: Store) {
        self.dateProvider = dateProvider
        self.timeout = timeout
        self.store = store

        NotificationCenter.default.addObserver(self, selector: #selector(applicationDidEnterForeground(_:)), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    convenience init(dateProvider: DateProvider, timeout: TimeInterval, sessionLoader: SessionLoader) {
        self.init(dateProvider: dateProvider, timeout: timeout, store: Store(loader: sessionLoader, date: dateProvider.provideDate()))
    }

    func setup() {
        self.useSession()
    }

    @objc
    func applicationDidEnterForeground(_ notification: Notification) {
        self.useSession()
    }

    func getSessionWithIncrement() -> Int {
        return self.useSession()
    }

    func getSessionWithoutIncrement() -> Int {
        return self.session.id
    }

    func setSessionID(id: Int) {
        self.useSession(newID: id)
    }

    /// From now on, the manager uses the session of this API key.
    func switchSession(to apiKey: String) {
        self.store = .shared(for: apiKey, date: self.dateProvider.provideDate())
    }

    /**
     Restarts the timeout. Starts a new session if the last use was too long ago, or if there is a `newID`.

     - Returns: The number of the session
     */
    @discardableResult
    private func useSession(newID: Int? = nil) -> Int {
        let store = self.store
        store.lock.lock()
        let now = self.dateProvider.provideDate().timeIntervalSince1970
        let previous = store.session
        let isNew = newID != nil || now - previous.lastAccessedAt >= self.timeout
        let session = isNew
            ? Session(id: newID ?? previous.id + 1, createdAt: now)
            : Session(id: previous.id, createdAt: previous.createdAt, lastAccessedAt: now)
        store.session = session
        store.lock.unlock()

        // Both can run code of the app that waits for another SDK call, so the store must not be locked anymore. The save comes second, because the app can replace its ConstructorIO object or set another API key there, and session_start would be lost or wrong.
        if isNew {
            self.delegate?.sessionDidChange(from: previous.id, to: session.id)
        }
        store.saveSession()
        // Not session.id, because the app may have set another number during the report or the save. Not self.session.id, because it may also have switched the API key, and the request still has the first one.
        return store.currentSession.id
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
