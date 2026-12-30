//
//  CIODebugPlaceholderViewController.swift
//  Constructor.io
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

import UIKit

/**
 The content of a tab that is not implemented yet. Remove it once no tab uses it anymore.
 */
class CIODebugPlaceholderViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = CIODebugStyle.background

        let label = UILabel()
        label.text = "Nothing to show yet."
        label.font = CIODebugStyle.bodyFont
        label.adjustsFontForContentSizeCategory = true
        label.textColor = CIODebugStyle.secondaryText
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: self.view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: self.view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: self.view.layoutMarginsGuide.trailingAnchor)
        ])
    }
}
