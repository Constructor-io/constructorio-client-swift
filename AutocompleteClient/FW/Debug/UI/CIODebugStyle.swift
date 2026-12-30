//
//  CIODebugStyle.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 The colors, fonts and icons shared by the debug mode screens. The colors adapt to dark mode where the system supports it.
 */
enum CIODebugStyle {

    static var background: UIColor {
        if #available(iOS 13.0, *) {
            return .systemGroupedBackground
        }
        return .groupTableViewBackground
    }

    static var secondaryText: UIColor {
        if #available(iOS 13.0, *) {
            return .secondaryLabel
        }
        return .gray
    }

    static var bodyFont: UIFont {
        return .preferredFont(forTextStyle: .body)
    }

    /**
     An SF Symbol, or nil where the system does not have it. A tab without an icon still shows its title.
     */
    static func icon(named name: String) -> UIImage? {
        if #available(iOS 13.0, *) {
            return UIImage(systemName: name)
        }
        return nil
    }
}
