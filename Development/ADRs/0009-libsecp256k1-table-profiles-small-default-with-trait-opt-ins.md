---
adr: 0009
title: libsecp256k1 lookup tables default to the small mobile profile, with performance and lite profiles as opt-in package traits
status: Accepted
date: 2026-11-28
supersedes: []
superseded_by: null
---

# 0009 — libsecp256k1 lookup tables default to the small mobile profile, with performance and lite profiles as opt-in package traits

## Context

The vendored C library compiles multiplication lookup tables sized by three
compile-time values: `ECMULT_WINDOW_SIZE` (signature-checking tables) and
`COMB_BLOCKS`/`COMB_TEETH` (key-creation and signing table). `Package.swift`
never chose them: `ECMULT_GEN_PREC_BITS=4` is ignored by upstream v0.7.1, so
every consumer binary carried roughly 1,046 KiB of tables — window 15 plus the
22 KiB comb layout that upstream's header falls back to when a build defines
nothing. bitchat's mobile deployment showed the supported small configuration
(window 8, comb 2/5) cuts that to ~10 KiB at a measured cost of roughly 7–10%
per operation. Upstream pregenerates exactly three comb layouts and endorses
no mobile configuration; `rust-secp256k1`, facing the identical constraint
that features cannot carry numbers, shipped exactly one coarse `lowmemory`
switch; `curve25519-dalek` demonstrated in production that mutually exclusive
backend features break dependency graphs, and converged on
explicit-overrides-default precedence. SwiftPM enables every trait when
extracting symbol graphs for documentation (swiftlang/swift-package-manager#8177,
merged with the rationale that a package should support enabling all traits at
once), and the plugin API offers no trait selection.

## Decision

One uniform default on every platform — window 8, comb 2/5 — baked into
unconditional base compile settings, not expressed as a trait. Exactly two
opt-in package traits: `performanceTables` (window 15, comb 43/6 — the upstream
desktop point) and `liteTables` (window 4, comb 2/5 — the Rust `lowmemory`
point). Profile traits append their compile definitions after the base
definitions, exploiting last-wins command-line macro semantics so an explicit
choice silently beats the default even when transitive dependencies re-enable
default traits — no consumer ever disables or restates anything. When both
profiles are enabled together, `liteTables` wins by documented precedence: its
defines are emitted last, and macro redefinition is last-wins. Size is the
harder constraint of the pair — an oversized binary can make a product
undeployable, where slower verification is only degradation. No compile-time error
marks the combination: documentation symbol-graph extraction enables every
trait with no trait-selection escape hatch, so an error would make the package
undocumentable by the standard toolchain — including this repository's own
DocC CI. No warning either: it would fire on every documentation build and
every all-trait consumer even with zero conflicting intent — noise without an
actionable resolution, since the precedence is the intended behavior. Only the
final application should opt into a table profile; intermediate libraries
depend plainly. The single shipped `P256K.xcframework` uses the small
default — binary artifacts cannot participate in trait resolution, and one
consistent artifact beats a variant matrix. The accidental middle
configuration (window 15, comb 11/6) is dropped entirely: it was never a
designed operating point.

## Alternatives considered and rejected

- **Independent window and comb controls**: rejected — most resulting pairings
  have never been tested upstream, and the trait matrix multiplies conflict
  surface; real consumers pick curated points.
- **Compile error when both explicit profiles are enabled**: rejected — the
  rare-case escape hatch SE-0450 documents, and initially attractive because
  two parties explicitly contradicting each other arguably should fail loudly.
  But SwiftPM enables every trait when extracting symbol graphs for
  documentation, with no API to select a trait set, so the error would fire on
  every documentation build — including this repository's own DocC CI and
  potentially Swift Package Index — even with zero conflicting intent. A hard
  error makes the package undocumentable by the standard toolchain. This
  mirrors the `curve25519-dalek` evidence: mutually exclusive feature errors
  fail in real dependency graphs because they punish parties with no power to
  resolve them.
- **Compile error on any profile collision, including default-versus-explicit**:
  rejected — ordinary transitive dependencies re-enable default traits
  automatically, so the error would fire in nearly every real graph against a
  party powerless to fix it; this is exactly the failure the Rust ecosystem
  abandoned.
- **Platform-specific defaults**: rejected — at most 7.5 KiB further savings
  for a per-platform behavioral divergence no comparable project carries.
- **Multiple prebuilt XCFramework variants**: rejected — doubles release and
  verification surface for a choice source builds already serve.
- **Keeping today's configuration**: a megabyte of read-only tables in every
  consumer binary with no compensating requirement.

## Consequences

Consumers who change nothing ship ~10 KiB of tables instead of ~1,046 KiB and
pay roughly 7–10% more per signing/verification operation (measured with
upstream's own benchmark binary against the exact configurations the traits
compile). Opting in requires learning the `traits: [.defaults, …]` pattern —
a trait set replaces defaults rather than adding to them, verified
empirically — so documentation carries the adoption pattern. Profile opt-in
emits macro-redefinition warnings in the C build log, and consumers building
with warnings-as-errors cannot opt in — a documented limitation of the
last-wins override mechanism. Verification must measure compiled C object
sizes rather than trust flags or Swift compilation, because from the Swift 6.4
toolchain generation the `Xcode` compilation condition is defined even in
command-line `swift build` and the Swift-side guards therefore compile
regardless of trait state. Changing any of the three profile definitions later silently changes
consumer binaries again — they are frozen public contract once released. Any
toolchain or host that enables all traits indiscriminately — documentation
generators, experimental builds — compiles the lite tables; harmless in size
but measurably slower, and visible in documentation-build performance only.
