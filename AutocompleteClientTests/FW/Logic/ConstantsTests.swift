//
//  ConstantsTests.swift
//  AutocompleteClientTests
//
//  Copyright (c) Constructor.io Corporation. All rights reserved.
//  http://constructor.io/
//

@testable import ConstructorAutocomplete
import XCTest

class ConstantsTests: XCTestCase {

    /// Walks up from this file until it finds the SDK's Info.plist in the checkout.
    private func sdkInfoPlistVersion() throws -> String {
        var directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        for _ in 0..<10 {
            let candidate = directory.appendingPathComponent("AutocompleteClient/Info.plist")
            if FileManager.default.fileExists(atPath: candidate.path) {
                let data = try Data(contentsOf: candidate)
                let plist = try XCTUnwrap(
                    try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any]
                )
                return try XCTUnwrap(plist["CFBundleShortVersionString"] as? String)
            }
            directory = directory.deletingLastPathComponent()
        }
        throw XCTSkip("AutocompleteClient/Info.plist not found relative to \(#filePath)")
    }

    func testSDKVersionIsASemanticVersion() {
        XCTAssertNotNil(
            Constants.sdkVersion.range(of: "^\\d+\\.\\d+\\.\\d+$", options: .regularExpression),
            "Constants.sdkVersion should look like 1.2.3, got '\(Constants.sdkVersion)'"
        )
    }

    func testSDKVersionMatchesInfoPlistVersion() throws {
        let infoPlistVersion = try sdkInfoPlistVersion()

        XCTAssertEqual(
            Constants.sdkVersion,
            infoPlistVersion,
            "Constants.sdkVersion and AutocompleteClient/Info.plist CFBundleShortVersionString must match. Use scripts/set-version.sh to change them."
        )
    }

    func testGetConstructorSDKVersionReturnsHardcodedVersion() {
        XCTAssertEqual(Constants.getConstructorSDKVersion(), Constants.sdkVersion)
    }

    func testVersionStringContainsSDKVersionAndAppVersion() {
        let appVersion = Constants.getCustomerAppVersion()

        XCTAssertEqual(Constants.versionString(), "cioios-\(Constants.sdkVersion)::\(appVersion)")
    }

    func testVersionStringUsesStubbedSDKVersion() {
        let original = Constants.getConstructorSDKVersion
        defer { Constants.getConstructorSDKVersion = original }

        Constants.getConstructorSDKVersion = { "9.9.9" }

        XCTAssertTrue(Constants.versionString().hasPrefix("cioios-9.9.9::"))
    }
}
