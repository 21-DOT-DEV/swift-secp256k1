# Research — 010 · trait module contract

Evidence for [the plan](./plan.md). Entries marked **maintainer probe** are
the maintainer's controlled pre-review measurements; entries marked **local
replication** were run again in this working tree. Neither is aspirational.

## Failure reproduction

- Issue #1274 reports 23 undefined symbols for a consumer depending on the
  package with `traits: ["ecdh"]`: 16 MuSig symbols, 5 recovery symbols, and
  2 Schnorr symbols. The reporter reproduced the failure through `swift build`
  and `xcodebuild`, on macOS and for the iOS Simulator, on 0.25.1 and main.
- **Local replication:** a scratch executable consumer with only
  `traits: ["ecdh"]` failed at link time with the same module-symbol shape
  (exit 65 through `xcodebuild`); the default trait set linked.
- **Local replication:** after removing `Xcode ||` but before guarding the
  low-level binding tests, `swift test --traits ecdh` failed to link
  `libsecp256k1BindingsTests` because `BindingsTests.swift` referenced
  `_secp256k1_ecdsa_sign_recoverable` unconditionally.

## Toolchain behavior

**Maintainer probe** — current main versus a copy with `Xcode ||` removed:

| Consumer | Xcode | Today | Guard removed |
|---|---:|---|---|
| `Package.swift`, `["ecdh"]` | 26.1, 26.3, 26.4, 27.3 | link error | works |
| `Package.swift`, defaults | 26.1, 26.3, 26.4, 27.3 | works | works |
| `.xcodeproj`, defaults | 26.3, 26.4, 27.3 | works | works |
| `.xcodeproj`, `["ecdh"]` | 26.4, 27.3 | link error | works |
| `.xcodeproj`, defaults | 26.1, 26.2 | link error | compile error |

The final row is the separate default-trait integration bug, not narrowed
selection: Xcode 26.1–26.2 can drop default traits when an app project adds
the package directly. The compile-error cell is expected once the fallback
stopgap compiles no module API at all; the manifest workaround exists to make
those toolchains compile the four default modules consistently instead.

Additional measurements from the same probe:

- The fallback boundary `compiler(>=6.2) && compiler(<6.2.4)` activated for
  Xcode 26.1 and 26.2 and not for 26.3, 26.4, or 27.3.
- Uppercase flags allowed one shared manifest rule for C and Swift. With only
  automatic lowercase trait flags, a C-only workaround did not compile the
  matching Schnorr Swift API on Xcode 26.1; a second Swift-only rule was
  required.
- SwiftPM 6.1 source already filters `.when(traits:)` settings, maps Swift
  defines into `SWIFT_ACTIVE_COMPILATION_CONDITIONS`, and emits one lowercase
  define per enabled trait. Xcode integration remains closed-source, hence
  the required real Xcode 16.3 build before merge.
- Xcode 26.4's release-note entry concerns choosing traits in the Package
  Dependencies view; it is not evidence that manifest-declared traits first
  started working in 26.4.

## Framework-interface measurement

**Maintainer probe** — direct compilation of the framework sources:

| Framework source compiled with | Public declaration lines | Result |
|---|---:|---|
| Today's `Xcode` compilation condition | 392 | Schnorr, MuSig, recovery, ECDH, and `UInt256` present |
| Guards removed, `Projects/Project.swift` unchanged | 106 | all five feature families missing, with no build error |
| Guards removed, five uppercase flags set | 392 | interface identical to today |

This is why the framework slice lands before guard removal and why the
consumer artifact test must execute one symbol per module rather than merely
create a basic key pair.

**Local replication, 2026-12-25** — real Tuist generation plus `xcodebuild
archive`/`xcodebuild -create-xcframework` for a macOS slice on Xcode 27.3:

| Framework artifact | `public ` lines in the arm64 Swift interface | Consumer verdict |
|---|---:|---|
| Explicit five-module flags present | 392 | PASS — exports allowlisted, consumer build passed, 6/6 tests passed |
| Explicit flags omitted in the final no-`Xcode` configuration (negative control) | 106 | FAIL — the new suite could not compile: `KeyAgreement`, `Schnorr`, `MuSig`, `Recovery`, and `UInt256` were all missing |

The positive count matches the maintainer probe's 392-line interface exactly;
the negative control reproduces its 106-line hollow interface and proves the
expanded artifact test cannot pass silently in the final no-`Xcode`
configuration. It is not evidence that omitting an uppercase flag is visible
while `Xcode` remains: the temporary compatibility condition compiles the same
modules and masks such an omission. The first positive consumer run also
caught a test-authoring error rather than a product error: BIP-340 signing
requires a 32-byte message, so the fixture now uses one.

## Narrow-trait test matrix

**Local replication** — after the source and test guards in this working
tree, on Xcode 27.3 / Swift 6.4-era command-line builds:

| Command | Result |
|---|---|
| `swift test --traits ecdh` | PASS — 77 tests, 15 suites |
| `swift test --traits recovery` | PASS — 82 tests, 13 suites |
| `swift test --traits schnorrsig` | PASS — 85 tests, 14 suites |
| `swift test --traits musig` | PASS — 131 tests, 18 suites |
| `swift test --traits uint256` | PASS — 103 tests, 15 suites |

The first `schnorrsig` attempt exposed a real contract mismatch in
`Utility.swift`: the file used the Schnorr guard for `P256K.Schnorr.Nonce`
and `P256K.Schnorr.PartialSignature`, but those types live in
`Schnorr+Nonces.swift`, which is MuSig-gated because the nonce types serve
MuSig. The conformances moved to the MuSig gate; the rerun passed.

**Regression-script replication** — the final
`Scripts/verify-trait-module-contract.sh`, run in an isolated temporary
scratch path so no prior compiler or trait selection can contaminate the
measurement:

| Local toolchain | Compiler probe | Result |
|---|---|---|
| Xcode 26.2 / Swift 6.2.3 | affected | PASS, 8/8 cases — the four default modules were present even for narrowed selections |
| Xcode 26.3 / Swift 6.2.4 | unaffected | PASS, 8/8 cases — every narrowed C object matched exactly its selected module set |
| Xcode 27.3 / Swift 6.4.4 | unaffected | PASS, 8/8 cases — every narrowed C object matched exactly its selected module set |

The script also rejects `Xcode` textually in Swift compilation guards,
rejects feature-selecting lowercase automatic trait guards outside the single
compile-time oracle, builds the `libsecp256k1` target before measuring
externally defined object symbols, and link-runs the test suite for every
selection. CI repeats it on macOS 26 with Xcode 26.2 / Swift 6.2.3 as the
affected leg and Xcode 26.3 / Swift 6.2.4 as the boundary leg.

## Consumer and benchmark replication

**Local replication** — scratch consumers in `/tmp/p256k-trait-probe.RlWRgp`
on Xcode 27.3 / Swift 6.4.4:

| Consumer | Result |
|---|---|
| `traits: ["ecdh"]` executable, `swift build` then `swift run` | PASS — built, linked, printed `true` |
| `traits: ["ecdh"]` executable, `xcodebuild` macOS | PASS |
| default-trait executable, `swift build` then `swift run` | PASS — built, linked, printed `true` |
| default-trait executable, `xcodebuild` macOS | PASS |
| `traits: ["ecdh"]` package test target, `xcodebuild build-for-testing` for iOS Simulator | PASS |

`Scripts/verify-consumer-trait-contract.sh` automates the macOS downstream
check with one narrowed `ecdh` executable and one default-trait control.
Locally it passed all four assertions — `swift run` execution and an
`xcodebuild` macOS link for both consumers — on Xcode 27.3 / Swift 6.4.4 and
again on Xcode 26.2 / Swift 6.2.3. The same script is wired to the macOS 15
matrix for the still-required Xcode 16.3, 16.4, and 26.0.1 hosted runs.

The first narrowed consumer build exposed noisy `public import Foundation`
warnings from source files whose entire contents had compiled away. Wholly
module-gated imports now sit inside the same guards; the rebuilt consumer had
zero such warnings. Ordinary vendored-C integer-precision warnings are
unchanged and out of scope.

**Local replication** — `swift package benchmark --no-progress` in
`Projects/` built and ran all seven UInt256 benchmarks (`add`, `addMod`,
`dividingFullWidth`, `mul`, `mulMod`, `multipliedFullWidth`, `sub`) under
both Xcode 26.6 / Swift 6.3.3 and Xcode 27.3 / Swift 6.4.4. The manifest
keeps its intentional narrow `traits: ["uint256"]` dependency.

## External precedent

- Firebase hit the same Xcode 26.1–26.2 default-trait integration failure and
  shipped a manifest workaround because requiring Xcode 26.4 was not yet
  viable.
- swift-yyjson, another mixed C/Swift wrapper, uses the same uppercase flag
  vocabulary in its C and Swift targets. Pure-Swift packages such as
  swift-configuration are the contrasting case: automatic lowercase trait
  flags are sufficient when no C target needs the same signal.
- Point-Free's reported experience was that package traits work in Xcode
  26.4; their later move away from trait-gated modules was for unrelated
  dependency-UX reasons, not evidence of the underlying mechanism failing.

## Formatting boundary

SwiftFormat — the project's automatic Swift layout tool — was applied only to
files already modified for this trait work. Of the 47 modified or newly added
Swift files, only `AsymmetricTests.swift`, `InvariantTests.swift`, and
`MusigTests.swift` required changes; the tool removed four provably redundant
`throws` keywords from test methods and made no other edits. The targeted lint
pass then reported 0 of 47 files requiring formatting. Pre-existing violations
in untouched files remain outside this spec under the existing strict-lint
backlog item.

## Documentation-generation disposition

A release-style documentation build in the original local repository failed on
Xcode 27.3 when SwiftPM tried to create a machine-readable API inventory for
the C `libsecp256k1` target. The clang `-extract-api` input combined mutually
exclusive private implementation headers, including both native and structured
128-bit integer implementations. Byte-identical temporary copies and fresh
clones passed on the same Xcode 27.3 toolchain, while moving the original
repository's 12 GB `.build` directory aside and building fresh did not fix the
original copy. The evidence therefore does not establish either a product
source regression or a general Xcode 27 documentation regression.

The disposition for this spec is deliberately narrow: treat the failure as an
Xcode 27 documentation risk, keep `docc-release.yml` — the workflow that
builds release documentation — pinned to Xcode 26.4, and defer the controlled
original-copy versus clean-copy comparison across Xcode 26.4, 26.6, and 27.3
to the backlog. No vendored C source or multiplication-table setting is
changed to chase the failure.

## Open evidence obligations

- Real consumer builds on Xcode 16.3, 16.4, and 26.0.1 remain mandatory
  before pull requests 2 and 3 merge. The exact downstream probe is
  `Scripts/verify-consumer-trait-contract.sh`; `apple-builds.yml` now runs it
  in those three macOS 15 toolchain lanes, but the unpushed working tree has
  no hosted pass/fail evidence yet. If Xcode 16.3 fails even with the manifest
  design, the minimum-version decision is reopened rather than silently
  extended.
