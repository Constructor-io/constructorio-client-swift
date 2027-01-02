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
     Holds the session of an API key. All `ConstructorIO` objects with this key share one store, so they send the same session number and one `session_start` event per session.
     */
    class Store {
        private static let storesLock = NSLock()
        private static var stores: [String: Store] = [:]

        fileprivate let loader: SessionLoader
        fileprivate let lock = NSLock()
        fileprivate var session: Session
        fileprivate var savedAt: TimeInterval = 0

        init(loader: SessionLoader, date: Date) {
            self.loader = loader
            self.session = loader.loadSession() ?? Session(id: 1, createdAt: date.timeIntervalSince1970)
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
    }

    weak var delegate: CIOSessionManagerDelegate?

    let timeout: TimeInterval
    let dateProvider: DateProvider
    private let store: Store

    var session: Session {
        self.store.lock.lock()
        defer { self.store.lock.unlock() }
        return self.store.session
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

    /**
     Restarts the timeout. Starts a new session if the last use was too long ago, or if there is a `newID`.

     - Returns: The number of the session
     */
    @discardableResult
    private func useSession(newID: Int? = nil) -> Int {
        self.store.lock.lock()
        let now = self.dateProvider.provideDate().timeIntervalSince1970
        let previous = self.store.session
        let isNew = newID != nil || now - previous.lastAccessedAt >= self.timeout
        let session = isNew
            ? Session(id: newID ?? previous.id + 1, createdAt: now)
            : Session(id: previous.id, createdAt: previous.createdAt, lastAccessedAt: now)
        // Every save sends UserDefaults.didChangeNotification. An app that answers it with an SDK call would loop if every use was saved.
        let shouldSave = isNew || abs(now - self.store.savedAt) >= Constants.Query.sessionSaveIntervalInSeconds
        self.store.session = session
        if shouldSave {
            self.store.savedAt = now
        }
        self.store.lock.unlock()

        // Both can run code of the app that waits for another SDK call, so the store must not be locked anymore
        if shouldSave {
            self.saveSession()
        }
        if isNew {
            self.delegate?.sessionDidChange(from: previous.id, to: session.id)
        }
        // Not session.id, because the app may have set another number during the save or the report
        return self.session.id
    }

    /**
     Saves the current session on the main thread. On another thread, `UserDefaults` waits for the app's observers on the main thread, which may itself be waiting for the SDK.
     A save that has to wait writes the session that is current by then, so it can't bring an old number back.
     */
    private func saveSession() {
        if Thread.isMainThread {
            self.store.loader.saveSession(self.session)
        } else {
            DispatchQueue.main.async { self.saveSession() }
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
