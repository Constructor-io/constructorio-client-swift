//
//  CIODebugOverlayWindow.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 The window of the debug overlay. It lies above the host app and lets every touch through that is not meant for the button or the debug screen.
 */
final class CIODebugOverlayWindow: UIWindow {

    private weak var previousKeyWindow: UIWindow?
    private weak var followedWindow: UIWindow?
    private var sizeObservation: NSKeyValueObservation?

    private var overlayController: CIODebugOverlayViewController? {
        return self.rootViewController as? CIODebugOverlayViewController
    }

    /**
     The visible windows of the host app in the same scene
     */
    private var hostWindows: [UIWindow] {
        let windows: [UIWindow]
        if #available(iOS 13.0, *) {
            windows = self.windowScene?.windows ?? []
        } else {
            windows = CIODebugOverlay.application?.windows ?? []
        }
        return windows.filter { !($0 is CIODebugOverlayWindow) && !$0.isHidden }
    }

    /**
     The main window of the host app in the same scene
     */
    var hostWindow: UIWindow? {
        let hostWindows = self.hostWindows.filter { $0.windowLevel == .normal }
        return hostWindows.first { $0.isKeyWindow } ?? hostWindows.last
    }

    /**
     Fit the window to the screen, leaving out the last point of its height while only the button is shown.

     UIKit lets the topmost window that covers the whole screen decide on the status bar. The overlay would take it over from the host app, and the changes the host app makes to it later on would have no effect.
     */
    func fitToScreen(leavingStatusBarToHost: Bool) {
        var bounds = UIScreen.main.bounds
        if #available(iOS 13.0, *), let scene = self.windowScene {
            bounds = scene.coordinateSpace.bounds
        }
        if leavingStatusBarToHost {
            bounds.size.height -= 1
        }
        if self.frame != bounds {
            self.frame = bounds
        }
    }

    private func fitToScreen() {
        self.fitToScreen(leavingStatusBarToHost: !(self.overlayController?.isDebugScreenOpen ?? false))
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        self.fitToScreen()
    }

    /**
     Follow the size of the host app, for example when its window is resized on an iPad. UIKit only does this for windows that cover the whole scene, which this one does not.
     */
    func followHostSize() {
        // The host app can replace its window at any time
        for name in [UIWindow.didBecomeVisibleNotification, UIWindow.didBecomeKeyNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(self.observeHostWindow), name: name, object: nil)
        }
        self.observeHostWindow()
    }

    @objc private func observeHostWindow() {
        guard let hostWindow = self.hostWindow, hostWindow !== self.followedWindow else {
            return
        }
        self.followedWindow = hostWindow
        self.sizeObservation = hostWindow.layer.observe(\.bounds) { [weak self] _, _ in
            // The size of the scene may not be up to date yet
            DispatchQueue.main.async { self?.fitToScreen() }
        }
        self.fitToScreen()
    }

    // Touching the button must not take the key status from the host app, as that would dismiss its keyboard
    override var canBecomeKey: Bool {
        return self.overlayController?.isDebugScreenOpen ?? false
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hitView = super.hitTest(point, with: event), let controller = self.overlayController else {
            return nil
        }
        return controller.isDebugScreenOpen || hitView.isDescendant(of: controller.button) ? hitView : nil
    }

    /**
     Take the key status from the host app while the debug screen is open. This puts its keyboard away, which would otherwise cover the debug screen.
     */
    func takeKeyStatus() {
        self.previousKeyWindow = self.hostWindows.first { $0.isKeyWindow }
        self.makeKey()
    }

    /**
     Hand the key status back to the window of the host app that had it, which also brings back its keyboard
     */
    func returnKeyStatus() {
        guard self.isKeyWindow else {
            return
        }
        let previousKeyWindow = self.hostWindows.first { $0 === self.previousKeyWindow }
        (previousKeyWindow ?? self.hostWindow)?.makeKey()
    }
}
