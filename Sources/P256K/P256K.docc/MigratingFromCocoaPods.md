# Migrating from CocoaPods

@Metadata {
    @TitleHeading("How-to Guide")
}

Move an Xcode project from `pod 'swift-secp256k1'` to Swift Package Manager or to the verified manual `P256K.xcframework.zip` binary distribution.

## Overview

`0.25.1` is the final version of `swift-secp256k1` published to CocoaPods. New features, bug fixes, and security fixes are published only through Swift Package Manager — Apple's package system integrated with Xcode — and through the manually downloadable `P256K.xcframework.zip` release asset.

This retirement does not delete already-published CocoaPods versions. They remain frozen: while CocoaPods infrastructure continues to serve them, they receive no new versions or security fixes. An old installation that already works is not forcibly broken, but it should not be the target for active development.

In the normal CocoaPods integration the pod's module name was already `P256K`, so existing `import P256K` statements normally remain unchanged; what changes is how the module reaches the build.

> Warning: Exactly version `0.24.0` is defective for a fresh CocoaPods download. Its published CocoaPods package description expects SHA-256 `5fce64971370cc5f2da118b72300ab836935498e6db7f8c301beef5f29603e72`, but the archive bytes currently served for that release hash to `bb551ea29ae7ec98948748a05182e75b6ae900a1b7eaef0e36b3d5a365cae151`. CocoaPods correctly rejects the mismatched download with `Verification checksum was incorrect`. Do not work around that integrity failure; migrate away from `0.24.0`.

### Choose the replacement path

Use **Swift Package Manager** whenever possible. It is the primary distribution path, builds from source, supports Linux and visionOS, receives every security fix, and lets package traits select optional modules and lookup-table profiles.

Use the **manual XCFramework** only when an Xcode project cannot use Swift Package Manager. An XCFramework is an Apple binary package containing platform-specific frameworks. This binary path is secondary: it ships device and simulator slices for iOS, tvOS, and watchOS plus a macOS slice, but not visionOS or Mac Catalyst; it requires Swift 6.3 / Xcode 26.4 or newer to consume; package traits cannot change the already-compiled binary, whose fixed interface intentionally includes ECDH, MuSig, recovery, Schnorr, and `UInt256` but not ElligatorSwift; and its lookup-table profile is fixed to the small profile.

Staying on a frozen CocoaPods version is a temporary compatibility state, not a supported way to receive fixes. If you cannot migrate immediately, pin the exact newest legacy version compatible with your toolchain as a short-lived bridge, then plan the migration.

### Before you begin

Work on a branch or with a committed working tree so the migration is reviewable and reversible. Then decide which removal path applies:

- Use **partial removal** when other dependencies in the same project still require CocoaPods. The project keeps its `.xcworkspace` — the Xcode workspace CocoaPods generated or updated — and only `swift-secp256k1` leaves the CocoaPods dependency graph.
- Use **complete removal** when no dependency in the project still requires CocoaPods. CocoaPods' build integration, generated workspace, dependency manifest, and lockfile can all leave the project.

Do not leave the same target consuming both the CocoaPods copy and its replacement. Two copies can expose the same `P256K` module or underlying C symbols to one build, producing duplicate-symbol or ambiguous-module failures.

### Partial removal: other pods remain

Use this path when `swift-secp256k1` is the only dependency you are migrating now.

1. Open the project's `Podfile` — the Ruby dependency manifest CocoaPods reads — and remove every `swift-secp256k1` dependency line, often only one, while leaving every other dependency unchanged:

   ```diff
   - pod 'swift-secp256k1', '0.25.1'
   ```

   Remove those lines even if your copy carries a different version pin or no version pin.

2. From the directory containing the `Podfile`, run:

   ```sh
   pod install
   ```

   Use `pod install`, not `pod update`: `install` applies the edited manifest, while `update` can intentionally move other dependencies to newer versions.

3. Inspect the resulting `Podfile.lock` diff — the lockfile records the exact versions CocoaPods installed. `swift-secp256k1` should be gone, and unrelated pods should remain at their previously locked versions unless you deliberately changed them. Stop and review before continuing if an unrelated dependency moved unexpectedly. If `swift-secp256k1` remains because another remaining pod depends on it, do not add the replacement yet; migrate or remove that dependent pod first, or keep the CocoaPods copy until it can leave as well.

4. Keep opening the `.xcworkspace`; the remaining pods still need the CocoaPods-generated Pods project inside that workspace.

5. Add the replacement using either [Swift Package Manager](#Add-P256K-with-Swift-Package-Manager) or the [manual XCFramework](#Add-the-manual-XCFramework), then build and test every target that used the pod.

### Complete removal: CocoaPods leaves the project

Use this path only after every remaining CocoaPods dependency has been migrated or deliberately removed.

1. Close Xcode so it does not rewrite project files while CocoaPods edits them.

2. From the directory containing the `Podfile`, run `pod deintegrate` when exactly one `.xcodeproj` sits beside that `Podfile`. If the project is nested or more than one `.xcodeproj` is present, pass the project explicitly:

   ```sh
   pod deintegrate path/to/YourApp.xcodeproj
   ```

   The explicit path matters because the command otherwise searches only the current directory; `--project-directory` selects the installation root used to locate `Pods/` but does not widen that project search. The command cleans only the project passed to it, so if several integrated projects share one `Podfile`, run it once for each project. Still run it from the directory containing the `Podfile` — or pass that directory with `--project-directory` — so CocoaPods removes the corresponding `Pods/` sandbox as well as the build integration. In the standard layout, `pod deintegrate` removes the `Pods/` directory itself. It intentionally leaves the `Podfile`, `Podfile.lock`, and generated `.xcworkspace` behind.

3. For a project that no longer uses CocoaPods at all, delete those remaining CocoaPods files: `Podfile`, `Podfile.lock`, and the CocoaPods-generated `.xcworkspace`. If your project had a custom workspace before CocoaPods, do not delete that workspace; remove only the stale Pods project reference. `Pods/` is intentionally absent from that residue list because standard deintegration already removes it. If a customized or independently preserved sandbox remains, remove it only after confirming that no other project still uses it.

4. Open the `.xcodeproj` — or your pre-existing custom workspace — rather than the deleted CocoaPods-generated workspace.

5. Add the replacement using either [Swift Package Manager](#Add-P256K-with-Swift-Package-Manager) or the [manual XCFramework](#Add-the-manual-XCFramework), then clean, build, and test the project.

### Add P256K with Swift Package Manager

In Xcode, choose **File → Add Package Dependencies…**, enter the repository URL `https://github.com/21-DOT-DEV/swift-secp256k1`, and select the newest release compatible with your project. While the package is pre-1.0, use an up-to-next-minor rule so patch fixes arrive without silently crossing a minor boundary that may contain breaking changes.

For a `Package.swift` manifest, declare the same dependency directly:

```swift
dependencies: [
    .package(url: "https://github.com/21-DOT-DEV/swift-secp256k1", .upToNextMinor(from: "0.25.1")),
],
```

`0.25.1` is only the example lower bound because it is the final CocoaPods version. Substitute the newest release available when you migrate; do not treat the final CocoaPods version as a reason to remain on the `0.25.x` line.

Then add the product to the target that uses it:

```swift
.target(
    name: "MyTarget",
    dependencies: [
        .product(name: "P256K", package: "swift-secp256k1"),
    ]
),
```

Commit the resulting `Package.resolved` — the file recording the exact resolved package versions — when your project uses Xcode or continuous integration. Rebuilding from that file keeps dependency resolution reproducible.

### Add the manual XCFramework

1. Download `P256K.xcframework.zip` from the desired [GitHub release][releases].

2. Verify the downloaded bytes before integrating them. On macOS, run:

   ```sh
   shasum -a 256 P256K.xcframework.zip
   ```

   Compare the full 64-character value with the `sha256:` digest GitHub displays beside the same release asset. They must match exactly. If they do not, delete the download and do not integrate it. This comparison detects corrupted or substituted bytes; it is not by itself proof of how the binary was built.

3. Unzip the archive. It contains `P256K.xcframework` plus the license and notice files for the code compiled into the binary.

4. Drag `P256K.xcframework` into the Xcode project navigator. In the target's **General → Frameworks, Libraries, and Embedded Content** section, set the framework to **Do Not Embed**. The framework binary is a static archive: Xcode links its object code into the application binary, so the framework does not need to be copied into the application bundle as a runtime shared library.

5. Confirm the framework is assigned to every target that imports `P256K`, then build. The consuming toolchain must be Swift 6.3 / Xcode 26.4 or newer because the emitted Swift interface uses module-selector syntax older compilers cannot parse.

6. Use Swift Package Manager instead if the target is visionOS or Mac Catalyst. The current manual artifact ships device and simulator slices for iOS, tvOS, and watchOS plus a macOS slice — seven slices in total — but no visionOS or Mac Catalyst slice.

### Verify the migration

Build every target that previously used the pod, then run the smallest signing round-trip in application or test code:

```swift
import Foundation
import P256K

let privateKey = try P256K.Signing.PrivateKey()
let message = "migration check".data(using: .utf8)!
let signature = privateKey.signature(for: message)
print(privateKey.publicKey.isValidSignature(signature, for: message))  // true
```

A `true` result proves that the module is visible, linked, and able to complete its basic cryptographic path. It does not replace the project's own test suite.

### Troubleshooting

**CocoaPods reports `Verification checksum was incorrect` for `0.24.0`.** This is the known archive mismatch described above. Migrate; the published `0.24.0` artifact is not repaired or re-uploaded.

**The build reports duplicate `P256K` modules or duplicate `secp256k1_*` symbols.** The target is still linking both the CocoaPods copy and the replacement. Re-check the target's linked-framework list, the `Podfile`, and the `Podfile.lock` diff, then remove the stale copy.

**`No such module 'P256K'` appears after manual installation.** The XCFramework is not assigned to the failing target, the target is visionOS, or the consuming toolchain is older than Swift 6.3 / Xcode 26.4.

**A project using partial removal no longer sees its other pods.** Open the `.xcworkspace`, not the `.xcodeproj`; the remaining CocoaPods dependencies are integrated through that workspace.

## See Also

- <doc:GettingStarted>
- <doc:MigratingToP256K>
- <doc:SecurityConsiderations>

[releases]: https://github.com/21-DOT-DEV/swift-secp256k1/releases
