// swift-tools-version:5.5
import PackageDescription

let package = Package(
    name: "ConstructorIO",

    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(name: "ConstructorAutocomplete", targets: ["ConstructorAutocomplete"])
    ],
    targets: [
        .target(name: "ConstructorAutocomplete",
                path: "AutocompleteClient/",
                exclude: [
                    "Info.plist",
                    "ConstructorAutocomplete-Swift.h"
                ],
                resources: [
                    .process("Resources"),
                    .process("FW/UI/DefaultSearchItemCell.xib"),
                    .process("FW/UI/Empty/EmptyScreenView.xib"),
                    .process("PrivacyInfo.xcprivacy")
                ])
    ]
)
