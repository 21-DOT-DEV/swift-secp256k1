---
adr: 0011
title: ENABLE_* flags are the module contract for every build
status: Accepted
date: 2026-12-25
supersedes: []
superseded_by: null
---

# 0011 — ENABLE_* flags are the module contract for every build

## Context

The package is mixed-language: package traits select optional libsecp256k1 C
modules as well as the Swift API that wraps them. SE-0450 automatically emits
trait-named compilation conditions such as `ecdh` for Swift code, but those
names do not configure the C target; libsecp256k1 requires `ENABLE_MODULE_ECDH`
and its siblings regardless. The first trait implementation compounded two
separate ideas by treating Xcode's automatic `Xcode` compilation condition as
a full-feature fallback. That made sense only for the Tuist-generated
framework target, which compiles the Swift sources outside SwiftPM, but the
same condition is also present in ordinary Xcode consumer builds and in Swift
6.4 command-line builds. Narrowed-trait consumers therefore compiled Swift
wrappers without the matching C functions and failed at link time (issue
#1274). Xcode 26.0–26.2 have the opposite integration defect: app projects
can drop default traits entirely, as previously reported in issue #1159 and
independently worked around by Firebase.

## Decision

The uppercase `ENABLE_*` names are the single module contract for every build
of this package. `Package.swift` maps each package trait to the same uppercase
name in both the C and Swift targets; Swift source guards test only that
uppercase name. No production source guard may use `Xcode` as a substitute for
a feature set, and no feature-selecting guard may combine the automatic
lowercase trait name with the uppercase name using `or`, because divergence
between the two compiles Swift API without its C implementation. The test
target's compile-time oracle is the deliberate diagnostic exception: it
compares the vocabularies only to fail the build when they diverge, never to
select API. Build systems that compile `Sources/P256K`
outside SwiftPM must state the intended module set explicitly in
`SWIFT_ACTIVE_COMPILATION_CONDITIONS`; the prebuilt `P256K.xcframework`
therefore defines ECDH, MuSig, recovery, Schnorr, and `UInt256` deliberately.
As a bounded compatibility exception, Swift 6.2.0–6.2.3
(`compiler(>=6.2) && compiler(<6.2.4)`) makes the four default C modules
unconditional in both C and Swift settings because Xcode 26.0–26.2 can drop
default traits in app projects. Narrowing those four traits is inert on the
affected compilers; correct default linking takes precedence.

## Alternatives considered and rejected

- **Use only SwiftPM's automatic trait-named flags**: rejected — they are
  Swift-only, while the C library needs the uppercase module macros either
  way; two vocabularies invite exactly the divergence this decision removes.
  This package's mixed C/Swift shape distinguishes it from pure-Swift packages,
  where `#if MyTrait` is the right default.
- **Test both vocabularies with `or`**: rejected — either flag can become
  stale or be supplied without the other, reintroducing Swift-without-C link
  failures instead of preventing them.
- **Always compile every C module**: rejected — it would make linking robust
  by erasing the package's supported narrow-module feature and needlessly
  growing constrained binaries.
- **Raise the minimum Xcode version to 26.4**: rejected on current evidence —
  Xcode 26.4 added trait selection UI, but package-manifest trait evaluation
  predates it; the support floor remains Swift 6.1 / Xcode 16.3 unless the
  required real-toolchain validation fails.

## Consequences

`UInt256` is visible to source consumers only when they enable the `uint256`
trait; consumers who relied on the accidental Xcode exposure must update
their dependency. The manually distributed XCFramework intentionally keeps
`UInt256` because its binary interface cannot be trait-selected and has
already exposed it. The benchmark package can keep its narrow `uint256`
dependency because pure-Swift arithmetic now compiles without dragging in
unrelated C modules. Documentation, tests, verification scripts, and future
build-system integrations must preserve the same invariant: a module is on or
off everywhere together. When Swift 6.2.0–6.2.3 leaves the supported matrix,
the unconditional-default fallback should be removed; the uppercase module
contract itself remains.
