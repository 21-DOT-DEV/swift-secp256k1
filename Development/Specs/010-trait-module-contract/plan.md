---
feature: 010
title: One ENABLE_* module contract across package traits and Xcode builds
phase: null
status: In Progress
updated: 2026-12-26
adrs: [0011]
---

# One ENABLE_* module contract across package traits and Xcode builds

A source consumer who narrows the package traits to `ecdh` currently compiles
the Swift wrappers for every module but the C functions only for `ecdh`, so
the executable fails at link time ([issue #1274](https://github.com/21-DOT-DEV/swift-secp256k1/issues/1274)).
This feature makes one rule true on every build path: a module is on or off in
the C code, Swift code, tests, benchmark package, and prebuilt framework
together. Tooling work, no roadmap phase. Produces
[ADR 0011](../../ADRs/0011-enable-module-flags-are-the-module-contract.md).

## 1. Goal & success criteria

- `traits: ["ecdh"]` consumers build and link through both `swift build` and
  `xcodebuild`; default-trait consumers keep working.
- Xcode 26.0–26.2 app projects that consume the package with default traits
  link correctly even though those toolchains can drop default traits; the
  workaround is confined to Swift 6.2.0–6.2.3 (`compiler(>=6.2) &&
  compiler(<6.2.4)`).
- Swift 6.1 / Xcode 16.3 remains the documented minimum source-build
  toolchain, validated by real hosted consumer builds before pull requests 2
  and 3 merge. Pull request 1 may merge independently because it protects a
  binary framework built by the pinned current Xcode rather than by an old
  consumer toolchain. Xcode 16.4 and 26.0.1 are sampled in the same run
  because they were untested locally.
- The manually distributed `P256K.xcframework` preserves today's public
  interface exactly: ECDH, MuSig, recovery, Schnorr, and `UInt256` are all
  present, with `UInt256` included intentionally even though it remains an
  opt-in trait for source builds.
- The benchmark package builds and runs unchanged under Swift 6.3 and 6.4;
  its narrow `uint256` dependency is correct once Swift and C agree.
- The author of issue #1274 is asked to test the third pull request, which is
  the slice that fixes their narrowed-trait consumer; they already offered
  macOS `swift build`/`xcodebuild` and iOS Simulator coverage.

## 2. Scope

**In scope:** `Package.swift` trait-to-module mapping; Swift compile-time
guards; module-aware tests; `Projects/Project.swift` and the framework
consumer test; benchmark verification; README, DocC, changelog, agent guidance,
and the backlog item that records the benchmark linker failure.

**Out of scope (with owners):** raising the minimum Xcode version (rejected
unless the Xcode 16.3 probe fails); benchmark regression-gate methodology
(separate backlog infrastructure item); the tvOS simulator work in #1263;
moving the C library into its own package; editing vendored C sources.

## 3. Design

The durable rule is that the uppercase `ENABLE_*` names are the module
contract. SwiftPM's automatic trait names (`#if ecdh`, for example) reach only
Swift code, while libsecp256k1 needs `ENABLE_MODULE_ECDH` and its siblings in
C regardless. A mixed C/Swift package therefore uses the uppercase names in
both languages rather than maintaining two parallel vocabularies. Combining
them (`#if ecdh || ENABLE_MODULE_ECDH`) is explicitly rejected: a flag present
on only one side can compile Swift API without the C implementation, recreating
this issue.

```mermaid
flowchart TD
    subgraph selection["Trait selection and fallback"]
        T["consumer trait set<br/>defaults, ecdh, uint256, …"]
        W["Swift 6.2.0–6.2.3 fallback<br/>four default modules unconditional"]
    end
    M["Package.swift<br/>one trait → one ENABLE_* flag"]
    C["libsecp256k1 target<br/>C compile definitions"]
    S["P256K target and tests<br/>Swift compilation conditions"]
    F["Projects/Project.swift<br/>explicit five ENABLE_* flags"]
    X["P256K.xcframework<br/>fixed binary interface"]
    B["Projects benchmark package<br/>traits: uint256"]
    R{"invariant:<br/>module on/off everywhere together"}

    T --> M
    W -. widens only affected toolchains .-> M
    M --> C
    M --> S
    B --> T
    F --> X
    C --> R
    S --> R
    X --> R
```

`Projects/Project.swift` is not a SwiftPM consumer of the `P256K` target: it
compiles `Sources/P256K` directly into the framework it ships. It therefore
states the fixed binary feature set explicitly (`ENABLE_MODULE_ECDH`,
`ENABLE_MODULE_MUSIG`, `ENABLE_MODULE_RECOVERY`,
`ENABLE_MODULE_SCHNORRSIG`, and `ENABLE_UINT256`) instead of using the
catch-all `Xcode` flag. This preserves the current binary interface;
`UInt256` remains opt-in for source consumers, and the release notes call out
that Xcode users who relied on the accidental exposure must enable `uint256`.

The Swift 6.2 fallback is deliberately blunt. Firebase hit the same Xcode
integration defect and used the same manifest technique: when the affected
compiler is detected, the four default module defines become unconditional in
both C and Swift settings. Narrowing those four traits has no effect on Swift
6.2.0–6.2.3, but ordinary default-trait app projects link; Swift 6.2.4 and
newer use the real trait conditions.

The implementation ships as three small pull requests in fixed order. Each is
self-contained and keeps the tree working; the order is expand-then-contract
so the binary framework is never silently stripped between slices.

| Pull request | Contents | Required result |
|---|---|---|
| 1. Protect the framework | Add the five `ENABLE_*` flags beside `Xcode` in `Projects/Project.swift`; expand the shipped-artifact test to use all five modules | Public framework interface identical to today; the new test fails when the flags are omitted |
| 2. Swift 6.2 workaround | Add the compiler-bounded unconditional-default rule in `Package.swift` plus regression coverage | Default app projects work on Xcode 26.1–26.2; Xcode 26.3 and 27.x retain real narrowing |
| 3. Remove the `Xcode` fallback | Change `#if Xcode \|\| ENABLE_*` to `#if ENABLE_*`, remove the leftover `Xcode` flag, update tests, benchmark evidence, docs, changelog, and backlog | `traits: ["ecdh"]` links; framework interface remains identical |

## 4. Implementation steps

1. Validate the version floor before consumer-facing slices merge: run real
   consumer builds on Xcode 16.3, 16.4, and 26.0.1 before pull requests 2 and
   3 merge. If Xcode 16.3 cannot pass trait-derived settings even with the
   fallback design, stop and re-open the support-floor decision rather than
   widening this spec silently.
2. Pull request 1: add explicit framework module flags while leaving `Xcode`
   temporarily present; extend `Tests/XCFrameworkTests` with one executable
   use of ECDH, Schnorr, MuSig, recovery, and `UInt256`. Demonstrate the test
   failing once with the explicit flags removed and record that evidence in
   the pull request.
3. Pull request 2: bound the fallback with `#if compiler(>=6.2) &&
   compiler(<6.2.4)` and share `unconditionalModuleTraits` between the C and
   Swift setting construction. Regression coverage must prove that a narrow
   trait still receives the four default defines on affected compilers and
   does not on unaffected compilers.
4. Pull request 3: remove `Xcode ||` from every production and test guard,
   remove the temporary `Xcode` flag from the framework target, keep wholly
   module-gated imports inside the same conditional so narrow consumer builds
   do not emit unused-import warnings, guard the module-specific low-level
   binding tests, update documentation and the changelog, verify the
   benchmark package builds and runs on Swift 6.3 and 6.4, and close the
   benchmark trait/linker backlog item.
5. Before pull request 3 merges, ping the issue #1274 author for the consumer
   matrix they offered: `["ecdh"]` and defaults under `swift build` and
   `xcodebuild` on macOS, plus an iOS Simulator build.

## 5. Verification

- [ ] Xcode 16.3, 16.4, and 26.0.1 real consumer builds pass before pull requests 2 and 3 merge, or the support-floor decision is explicitly reopened
- [x] Direct framework-source compilation has the same public declaration count before and after the guard removal
- [x] The expanded `Tests/XCFrameworkTests` suite fails when the explicit framework flags are omitted and passes when they are present
- [x] Swift 6.4 narrowed test runs pass for `ecdh`, `recovery`, `schnorrsig`, `musig`, and `uint256`
- [x] Swift 6.2.1/6.2.3 default app-project consumers link with the fallback; Swift 6.2.4 and 6.4.x retain narrowed-trait behavior
- [x] A scratch `traits: ["ecdh"]` executable builds and runs through `swift build` and `xcodebuild` on macOS, and links for the iOS Simulator
- [x] `swift test` passes with default traits and with `ecdh`, `musig`, `recovery`, `schnorrsig`, and `uint256` trait selections used in CI
- [x] `swift test --traits ecdh` no longer needs unconditional references to recovery-only C symbols
- [x] `swift package benchmark` in `Projects/` builds and runs on Swift 6.3 and 6.4
- [x] `Scripts/verify-table-profiles.sh`, documentation checks, and the normal package test suite remain green

## 6. Risks and mitigations

- **The Xcode 16.3 integration may differ from SwiftPM 6.1 source behavior.**
  Mitigation: the first task is a real Xcode build; failure reopens the
  minimum-version decision instead of being papered over.
- **The Swift 6.2 fallback widens narrow trait sets on affected compilers.**
  This is intentional and documented: a larger but linked default build is
  better than a narrowed build whose Swift and C halves disagree. It is
  compiler-bounded and removed when those toolchains leave support.
- **The framework test can compile while covering too little.** Mitigation:
  use one executable symbol from each module and require the negative
  no-flags demonstration in pull request 1.
- **`UInt256` visibility changes for source consumers who never enabled its
  trait.** This is a real breaking correction, not a regression: the changelog
  and migration documentation instruct users to add `uint256`; the prebuilt
  framework intentionally preserves the existing binary API.
- **Xcode 27 documentation generation may fail in some local repository
  states.** Mitigation: `docc-release.yml` — the workflow that builds release
  documentation — stays pinned to Xcode 26.4 in this spec; the follow-up
  comparison decides whether the failure is a general toolchain regression or
  a local-state artifact. This spec does not alter vendored C sources or
  multiplication-table settings to chase it.

## 7. Out of scope (follow-ups)

- A comprehensive Xcode-project fixture matrix covering every supported Xcode
  version. The three targeted macOS 15 consumer lanes are retained as
  regression coverage; broader app-project fixture expansion remains out of
  scope.
- Removing the Swift 6.2 fallback. That is mechanical once Swift 6.2.0–6.2.3
  leaves the supported matrix.
- Benchmark regression-gate enforcement and same-runner methodology, which
  remain the separate backlog infrastructure item.
- Root-causing the Xcode 27 documentation-generation failure observed in the
  original local repository. The controlled comparison of that repository and
  a byte-identical temporary copy across Xcode 26.4, 26.6, and 27.3 is a
  separate backlog item by scope; the release documentation workflow remains
  green on Xcode 26.4.

## 8. Division of labor

Single-author feature; review slices are the three pull requests in
[tasks.md](./tasks.md). Measured evidence in [research.md](./research.md).
