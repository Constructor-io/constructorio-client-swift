//
//  CIODebugViewController.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 The debug screen that the floating button opens. It is a tab bar controller, with one tab for each debug feature. Each tab has a view controller of its own, which can change everything but the Close button on the left of its navigation bar.
 */
final class CIODebugViewController: UITabBarController {

    /**
     The tabs, in the order in which they are shown
     */
    enum Tab: Int, CaseIterable {
        case events
        case journeys
    }

    /**
     Tells the orientations of the host app, which this screen keeps to as well
     */
    var hostOrientations: () -> UIInterfaceOrientationMask = { .all }

    var onClose: () -> Void = {}

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        return self.hostOrientations()
    }

    var openTab: Tab {
        return Tab(rawValue: self.selectedIndex) ?? .events
    }

    init(openTab: Tab = .events) {
        super.init(nibName: nil, bundle: nil)

        self.viewControllers = Tab.allCases.map { self.makeViewController(for: $0) }
        self.selectedIndex = openTab.rawValue
        self.modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeViewController(for tab: Tab) -> UIViewController {
        switch tab {
        case .events:
            return self.makeTab(CIODebugEventsViewController(), title: "Events", iconName: "list.bullet", identifier: "cio-debug-tab-events")
        case .journeys:
            return self.makeTab(CIODebugJourneysViewController(), title: "Tracking Journeys", iconName: "point.topleft.down.curvedto.point.bottomright.up", identifier: "cio-debug-tab-journeys")
        }
    }

    private func makeTab(_ content: UIViewController, title: String, iconName: String, identifier: String) -> UIViewController {
        content.title = title
        let closeButton = UIBarButtonItem(title: "Close", style: .plain, target: self, action: #selector(self.close))
        closeButton.accessibilityIdentifier = "cio-debug-close"
        content.navigationItem.leftBarButtonItem = closeButton

        let navigation = UINavigationController(rootViewController: content)
        navigation.tabBarItem = UITabBarItem(title: title, image: CIODebugStyle.icon(named: iconName), selectedImage: nil)
        navigation.tabBarItem.accessibilityIdentifier = identifier
        return navigation
    }

    @objc private func close() {
        self.onClose()
    }
}
