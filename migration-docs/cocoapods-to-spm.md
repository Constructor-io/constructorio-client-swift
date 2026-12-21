# Migrate from CocoaPods 

CocoaPods has announced that [its Trunk registry became read-only in December 2026](https://blog.cocoapods.org/), so new pod versions can no longer be published. This page explains what that means for the Constructor iOS SDK (`ConstructorAutocomplete`) and how to move your app to another installation method.

## Overview
- **What's changing?** Version 4.10.0 is the final version of the SDK published to CocoaPods. Version 5.0 and later are distributed through Swift Package Manager (SPM). If your app can't use SPM, you can build the SDK as an XCFramework and add it manually.
- **Will my app break?** No. Existing versions remain available on CocoaPods, and existing installations keep working. You just won't get new versions through CocoaPods. See the [FAQ](#faq).
- **Why migrate?** To continue receiving new features and updates in v5.0 and later, we highly encourage you to use the SDK via [Swift Package Manager](#swift-package-manager-spm) (recommended) or [Manual installation](#manual-installation).

Version 5.0 also raises the minimum iOS version to **15.0**. **The public API has not changed**: your code keeps using `import ConstructorAutocomplete` and the same classes and methods.

Affected pod:

| Pod | Final CocoaPods version |
|---|---|
| `ConstructorAutocomplete` | 4.10.0 |

## Migrate your app
If you're migrating other dependencies away from CocoaPods, note that it's industry best practice to use a single installation method for your entire project. Mixing CocoaPods and Swift Package Manager (SPM) within the same target can lead to complex dependency cycles and build errors. 

* If your other dependencies all support SPM, use [Swift Package Manager](#swift-package-manager-spm).
* If some of them only support CocoaPods, you can keep CocoaPods for those and add the SDK with [manual installation](#manual-installation).

### Before you start: raise your deployment target to iOS 15.0
In Xcode, go to **General → Minimum Deployments**, and set iOS to **15.0** or higher. Do the same for any app extension or framework target that uses the SDK. With a lower deployment target, your app won't build with SDK's latest version: v5.0.0.

## 1. Swift Package Manager (SPM)

1. **Check your other dependencies.** Verify that each of your app's dependencies support Swift Package Manager in their GitHub repositories or product pages. If some of your dependencies don't support SPM, then using [manual installation](#manual-installation) instead of SPM is the most stable migration path away from CocoaPods.
2. **Remove the SDK's pod.** Close Xcode first.
- In your project directory, run
```bash
pod deintegrate
```
- Delete the `.xcworkspace` that CocoaPods generated
3. **Add the package.**
- Open your project in Xcode via `.xcodeproj`.
- Select **File → Add Package Dependencies…**, enter the URL below, and set the dependency rule to **Up to Next Major Version** from **5.0.0** (or any latest version):
```
https://github.com/Constructor-io/constructorio-client-swift
```
4. **Add the library to your target.** When Xcode asks, add the **ConstructorAutocomplete** library to your app target. Check that it's listed under your target's **General → Frameworks, Libraries, and Embedded Content**.
5. **Verify.** You should see `ConstructorIO` listed as one of the **Package Dependencies**
5. **Build and run.** Your code doesn't need to change.

For more about using packages in Xcode, see Apple's guide [Adding package dependencies to your app](https://developer.apple.com/documentation/xcode/adding-package-dependencies-to-your-app).

### Already using SPM
SPM doesn't move you to 5.0 on its own. A dependency rule like **Exact Version** or **Up to Next Major Version** from 4.x won't update the package to it's latest version (v5.0.0).

To upgrade, first [raise your deployment target to iOS 15.0](#before-you-start-raise-your-deployment-target-to-ios-150). Then:
- **In Xcode:** select your project, open **Package Dependencies**, double-click `constructorio-client-swift`, and change the rule to **Up to Next Major Version** from **5.0.0**.
- **In a `Package.swift`:** change the rule to `from: "5.0.0"`.

Finally, choose **File → Packages → Update to Latest Package Versions**.

## 2. Manual installation

You build the SDK as `ConstructorAutocomplete.xcframework`, a prebuilt framework for iOS devices and the iOS Simulator, and add it to your Xcode project yourself. Use this if your app can't use SPM.

1. **Clone the SDK.** Clone the tag version you want from Github
```
git clone --branch <version_number> https://github.com/Constructor-io/constructorio-client-swift.git
```
2. **Build the XCFramework.** Run the script from project root
```
scripts/build-xcframework.sh
```
   - `build/ConstructorAutocomplete.xcframework`, the framework to add to your app;
   - `build/ConstructorAutocomplete.xcframework.zip`, the same framework zipped, if you want to store it somewhere.

3. **Remove the SDK's pod.** Close Xcode, delete `pod 'ConstructorAutocomplete'` from your `Podfile`, and run `pod install`. If it was your only pod, you can remove CocoaPods completely instead, as described in [step 2 of the SPM migration](#migrate-to-swift-package-manager).
3. **Add the framework.** Drag `ConstructorAutocomplete.xcframework` into your Xcode project. Keep it somewhere stable in your repository (for example a `Frameworks/` folder).
4. **Embed it.** Select your app target, go to **General → Frameworks, Libraries, and Embedded Content**, and set `ConstructorAutocomplete.xcframework` to **Embed & Sign**. It's a dynamic framework, so if it isn't embedded, the app crashes at launch.
5. **Build and run.** Your code doesn't need to change.

To update the XCFramework later, repeat step 1 with the new version's tag and replace the framework in your project.

## FAQ

#### 1. Will my app stop working if I don't migrate?
No. Only future releases are affected. Version 4.10.0 and earlier stay installable from CocoaPods, and apps that use them keep working. You won't receive fixes or new features, which ship in 5.0 and later.

#### 2. Will this break my CI/CD pipelines?
No. Existing pipelines that run `pod install` or `pod update` keep working and keep installing 4.10.0. They won't pick up 5.0 or later until you migrate.

#### 3. Can I keep using CocoaPods?
Yes, but only with version 4.10.0 or earlier. Version 5.0 and later aren't published to CocoaPods. We recommend migrating as soon as you can.

#### 4. After migrating, Xcode says "No such module 'ConstructorAutocomplete'". How do I fix this?
The library isn't linked to the target that imports it. Check that the **ConstructorAutocomplete** library (or the XCFramework) is listed under that target's **General → Frameworks, Libraries, and Embedded Content**.

#### 5. I get a build error that a module "requires minimum platform version 15.0".
Your deployment target is lower than iOS 15.0. [Raise it to 15.0 or higher](#before-you-start-raise-your-deployment-target-to-ios-150).

#### 6. The app crashes at launch with "Library not loaded: …ConstructorAutocomplete".
The XCFramework isn't embedded. Set it to **Embed & Sign** ([manual installation, step 4](#migrate-to-manual-installation)).
