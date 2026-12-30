//
//  CIODebugOverlay.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 Shows the floating debug button above the host app for as long as at least one client is in debug mode. It has to be used on the main queue, except for `setDebugMode(_:for:)`.
 */
final class CIODebugOverlay {

    static let shared = CIODebugOverlay()

    /**
     The running application, or nil where there is none, such as in an app extension or in a unit test without a host app.

     `UIApplication.shared` cannot be used directly, as the SDK would then no longer compile for app extensions.
     */
    static var application: UIApplication? {
        let selector = NSSelectorFromString("sharedApplication")
        guard !Bundle.main.bundlePath.hasSuffix(".appex"), UIApplication.responds(to: selector) else {
            return nil
        }
        return UIApplication.perform(selector)?.takeUnretainedValue() as? UIApplication
    }

    private(set) var window: CIODebugOverlayWindow?

    private let makeWindow: () -> CIODebugOverlayWindow?
    private var clients: Set<ObjectIdentifier> = []
    private var isObserving = false

    /**
     - Parameters:
        - makeWindow: Creates the overlay window, or returns nil when the app has no active scene yet
     */
    init(makeWindow: @escaping () -> CIODebugOverlayWindow? = CIODebugOverlay.makeWindowInActiveScene) {
        self.makeWindow = makeWindow
    }

    /**
     Tell the overlay that a client turned debug mode on or off, or that it is gone. This can be called from any thread.

     Several clients can exist at once, for example the one of the app and the one of a `CIOAutocompleteViewController`. The button stays until none of them is in debug mode anymore.
     */
    func setDebugMode(_ isEnabled: Bool, for client: ObjectIdentifier) {
        DispatchQueue.main.async {
            if isEnabled {
                self.clients.insert(client)
            } else {
                self.clients.remove(client)
            }
            self.update()
        }
    }

    private func update() {
        if self.clients.isEmpty {
            self.stopObserving()
            self.removeWindow()
        } else {
            self.startObserving()
            self.attachWindow()
        }
    }

    // MARK: Window

    private func attachWindow() {
        if #available(iOS 13.0, *), let window = self.window, window.windowScene?.activationState == .background || window.windowScene?.activationState == .unattached {
            // The scene of the button is not on screen anymore. Move on to the active one, if there is one.
            guard let newWindow = self.makeWindow() else {
                return
            }
            self.removeWindow()
            self.show(newWindow)
        } else if self.window == nil, let window = self.makeWindow() {
            self.show(window)
        }
    }

    private func show(_ window: CIODebugOverlayWindow) {
        self.window = window
        window.windowLevel = .alert + 1
        window.backgroundColor = .clear
        window.rootViewController = CIODebugOverlayViewController()
        // Not `makeKeyAndVisible()`, as the window of the host app has to stay the key window
        window.isHidden = false
        window.followHostSize()
    }

    private func removeWindow() {
        guard let window = self.window else {
            return
        }
        self.window = nil
        window.returnKeyStatus()
        window.isHidden = true
        window.rootViewController = nil
        if #available(iOS 13.0, *) {
            window.windowScene = nil
        }
    }

    private static func makeWindowInActiveScene() -> CIODebugOverlayWindow? {
        guard let application = CIODebugOverlay.application else {
            return nil
        }
        if #available(iOS 13.0, *) {
            // An app that has not adopted scenes is given one by UIKit, so this covers both kinds of apps
            return application.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive && $0.session.role == .windowApplication }
                .map { CIODebugOverlayWindow(windowScene: $0) }
        }
        return application.applicationState == .active ? CIODebugOverlayWindow(frame: UIScreen.main.bounds) : nil
    }

    // MARK: Scene and app changes

    private func startObserving() {
        guard !self.isObserving else {
            return
        }
        self.isObserving = true
        NotificationCenter.default.addObserver(self, selector: #selector(self.didActivate), name: UIApplication.didBecomeActiveNotification, object: nil)
        if #available(iOS 13.0, *) {
            NotificationCenter.default.addObserver(self, selector: #selector(self.didActivate), name: UIScene.didActivateNotification, object: nil)
            NotificationCenter.default.addObserver(self, selector: #selector(self.sceneDidDisconnect(_:)), name: UIScene.didDisconnectNotification, object: nil)
        }
    }

    private func stopObserving() {
        self.isObserving = false
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func didActivate() {
        self.attachWindow()
    }

    @available(iOS 13.0, *)
    @objc private func sceneDidDisconnect(_ notification: Notification) {
        guard let window = self.window, window.windowScene == nil || window.windowScene === notification.object as? UIScene else {
            return
        }
        self.removeWindow()
        self.attachWindow()
    }
}
