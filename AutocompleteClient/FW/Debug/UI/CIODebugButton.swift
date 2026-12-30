//
//  CIODebugButton.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 The round floating button that opens the debug screen
 */
final class CIODebugButton: UIButton {

    static let diameter: CGFloat = 56

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: CIODebugButton.diameter, height: CIODebugButton.diameter))

        // The button itself does not clip, as that would cut off its shadow
        self.layer.shadowPath = UIBezierPath(ovalIn: self.bounds).cgPath
        self.layer.shadowColor = UIColor.black.cgColor
        self.layer.shadowOpacity = 0.3
        self.layer.shadowRadius = 6
        self.layer.shadowOffset = CGSize(width: 0, height: 3)

        let logoView = UIImageView(image: CIODebugButtonImage.image)
        logoView.frame = self.bounds
        logoView.layer.cornerRadius = CIODebugButton.diameter / 2
        logoView.layer.masksToBounds = true
        self.addSubview(logoView)

        self.isAccessibilityElement = true
        self.accessibilityIdentifier = "cio-debug-button"
        self.accessibilityLabel = "Constructor debug"
        self.accessibilityHint = "Opens the debug screen"
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
