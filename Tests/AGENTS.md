# AGENTS.md (Tests)

This directory contains SwiftPM test targets using **Swift Testing** (`import Testing`, `@Test`, `@Suite`, `#expect`).

## Non-obvious patterns

- Some test files also `import XCTest` alongside Swift Testing for APIs not yet available in Swift Testing — preserve both imports.
- Test files use the same uppercase trait guards as production code (for example, `UInt256Tests.swift` uses `#if ENABLE_UINT256`); module-specific suites compile away when their trait is off. `CorruptionSeamTests.swift` guards only its module-dependent dispatcher arms and exit tests that way, keeping module-independent seam and core ECDSA coverage unconditional. `TraitModuleContractOracle.swift` is the opposite kind of exception: it intentionally compares SwiftPM's lowercase automatic trait conditions with the uppercase contract as compile-time diagnostics, never to select API.
- `XCFrameworkTests/` has no target in the root manifest by design — it compiles only via `Scripts/XCFrameworkTest/Package.swift`, which `Scripts/verify-p256k-xcframework.sh` stages to test the prebuilt `P256K.xcframework` binary target. Keep its `moduleDefines`/target settings in sync with the root `Package.swift`.

## Conventions

- Bug fixes should include a regression test.
- Keep test vectors and fixtures minimal and well-sourced.
- For Tuist/Xcode-based test targets, see `Projects/README.md`.
