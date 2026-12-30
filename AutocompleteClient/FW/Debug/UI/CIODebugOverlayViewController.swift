//
//  CIODebugOverlayViewController.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 The transparent root of the overlay window. It holds the floating button and presents the debug screen.
 */
final class CIODebugOverlayViewController: UIViewController {

    let button = CIODebugButton()

    /**
     Where the button was dropped, or nil as long as it was not dragged. It is kept as it is when the size changes, so that rotating back and forth returns the button to its place.
     */
    private var droppedCenter: CGPoint?

    private var isDragging = false

    /**
     The tab that was open when the debug screen was closed, which it opens with the next time
     */
    private var lastOpenedTab = CIODebugViewController.Tab.events

    var isDebugScreenOpen: Bool {
        return self.presentedViewController != nil
    }

    private var overlayWindow: CIODebugOverlayWindow? {
        return self.viewIfLoaded?.window as? CIODebugOverlayWindow
    }

    private var hostRootViewController: UIViewController? {
        return self.overlayWindow?.hostWindow?.rootViewController
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .clear
        self.button.addTarget(self, action: #selector(self.openDebugScreen), for: .touchUpInside)
        self.button.addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(self.dragButton(_:))))
        self.view.addSubview(self.button)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if !self.isDragging {
            self.placeButton()
        }
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        self.view.setNeedsLayout()
    }

    // MARK: Host app appearance

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return self.hostRootViewController?.cioTopFullScreenController.supportedInterfaceOrientations ?? .all
    }

    override var prefersStatusBarHidden: Bool {
        return self.hostRootViewController?.cioStatusBarController(child: { $0.childForStatusBarHidden }).prefersStatusBarHidden ?? false
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return self.hostRootViewController?.cioStatusBarController(child: { $0.childForStatusBarStyle }).preferredStatusBarStyle ?? .default
    }

    // MARK: Debug screen

    @objc func openDebugScreen() {
        guard !self.isDebugScreenOpen else {
            return
        }
        let debugScreen = CIODebugViewController(openTab: self.lastOpenedTab)
        debugScreen.hostOrientations = { [weak self] in self?.supportedInterfaceOrientations ?? .all }
        debugScreen.onClose = { [weak self] in self?.closeDebugScreen() }
        self.overlayWindow?.fitToScreen(leavingStatusBarToHost: false)
        self.present(debugScreen, animated: true)
        self.overlayWindow?.takeKeyStatus()
    }

    private func closeDebugScreen() {
        if let debugScreen = self.presentedViewController as? CIODebugViewController {
            self.lastOpenedTab = debugScreen.openTab
        }
        self.dismiss(animated: true) { [weak self] in
            self?.overlayWindow?.fitToScreen(leavingStatusBarToHost: true)
            self?.overlayWindow?.returnKeyStatus()
            // Nothing else makes UIKit ask the host app for its status bar again
            self?.hostRootViewController?.setNeedsStatusBarAppearanceUpdate()
        }
    }

    // MARK: Button position

    @objc private func dragButton(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began, .changed:
            self.isDragging = true
            let translation = gesture.translation(in: self.view)
            self.button.center = CGPoint(x: self.button.center.x + translation.x, y: self.button.center.y + translation.y)
            gesture.setTranslation(.zero, in: self.view)
        case .ended, .cancelled, .failed:
            self.isDragging = false
            self.dropButton(at: self.button.center)
        default:
            break
        }
    }

    func dropButton(at center: CGPoint) {
        self.droppedCenter = CIODebugOverlayViewController.clamp(center, to: self.safeBounds)
        UIView.animate(withDuration: 0.2, delay: 0, options: .allowUserInteraction, animations: {
            self.placeButton()
        })
    }

    private var safeBounds: CGRect {
        return self.view.bounds.inset(by: self.view.safeAreaInsets)
    }

    private func placeButton() {
        let bounds = self.safeBounds
        self.button.center = CIODebugOverlayViewController.clamp(self.droppedCenter ?? CIODebugOverlayViewController.defaultCenter(in: bounds), to: bounds)
    }

    /**
     The bottom right corner, above where a tab bar usually sits
     */
    static func defaultCenter(in safeBounds: CGRect) -> CGPoint {
        let radius = CIODebugButton.diameter / 2
        return CGPoint(x: safeBounds.maxX - radius - 16, y: safeBounds.maxY - radius - 72)
    }

    /**
     The closest center to the given one with which the whole button is inside of the bounds. When the bounds are too small for the button, it is centered in them.
     */
    static func clamp(_ center: CGPoint, to safeBounds: CGRect) -> CGPoint {
        let inset = CIODebugButton.diameter / 2 + 8

        func clamp(_ value: CGFloat, _ lower: CGFloat, _ upper: CGFloat) -> CGFloat {
            return lower <= upper ? min(max(value, lower), upper) : (lower + upper) / 2
        }

        return CGPoint(x: clamp(center.x, safeBounds.minX + inset, safeBounds.maxX - inset),
                       y: clamp(center.y, safeBounds.minY + inset, safeBounds.maxY - inset))
    }
}

private extension UIViewController {

    /**
     The view controller that decides on the orientations, which is the last one presented over the full screen
     */
    var cioTopFullScreenController: UIViewController {
        guard let presented = self.presentedViewController, !presented.isBeingDismissed, presented.modalPresentationStyle == .fullScreen else {
            return self
        }
        return presented.cioTopFullScreenController
    }

    /**
     The view controller that decides on the status bar, found the way UIKit does it: through the presented view controllers that take over the status bar, and then through the children they defer to
     */
    func cioStatusBarController(child: (UIViewController) -> UIViewController?) -> UIViewController {
        if let presented = self.presentedViewController, !presented.isBeingDismissed, presented.modalPresentationStyle == .fullScreen || presented.modalPresentationCapturesStatusBarAppearance {
            return presented.cioStatusBarController(child: child)
        }
        return child(self)?.cioStatusBarController(child: child) ?? self
    }
}
