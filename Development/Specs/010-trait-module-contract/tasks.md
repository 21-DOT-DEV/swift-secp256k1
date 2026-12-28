# Tasks — 010 · trait module contract

Ordered work for [the plan](./plan.md); measured evidence in
[research.md](./research.md). The spec ships as three pull requests in the
fixed order below. Inside each pull request, commit order follows task order.

Slice note: pull request 2 can add the trait-matrix object regression before
the source guards change, but the final script's textual guard scans belong to
pull request 3: the `Xcode` rejection cannot run earlier without rejecting the
still-present fallback by design, and the lowercase-name scan stays with that
companion gate. The old-Xcode downstream consumer job also belongs to pull
request 3 because narrowed consumers are not expected to link through Xcode
integration before the guard removal.

Merge gate: pull request 1 may merge independently because it only protects
the prebuilt framework file, which is built with explicit flags on the pinned
Xcode 27 toolchain. Pull requests 2 and 3 change consumer-facing trait
behavior and remain held until the hosted T001 old-Xcode consumer checks pass.

## Pre-flight version-floor evidence

- [ ] T001 [P] Run real consumer builds on Xcode 16.3, 16.4, and 26.0.1 using the macOS 15-hosted toolchain set; record pass/fail evidence in `research.md` or reopen the minimum-version decision before pull requests 2 and 3 merge

**Checkpoint:** Xcode 16.3 either demonstrably passes trait-derived Swift and
C settings before pull requests 2 and 3 merge, or the spec has been corrected
in place before those consumer-facing slices proceed.

## Pull request 1 — protect the framework

- [x] T002 [P] Add the five explicit module flags beside the temporary `Xcode` flag · `Projects/Project.swift`
- [x] T003 Exercise ECDH, Schnorr, MuSig, recovery, and `UInt256` in the shipped-artifact consumer suite · `Tests/XCFrameworkTests/XCFrameworkTests.swift`
- [x] T004 Demonstrate the expanded suite failing once with the explicit flags omitted; record the negative evidence for the pull request · `Development/Specs/010-trait-module-contract/research.md`

**Checkpoint:** the public framework interface is identical to today's, and a
missing module flag is a visible test failure rather than a silent API loss.

## Pull request 2 — Swift 6.2 default-trait workaround

- [x] T005 Add the compiler-bounded `unconditionalModuleTraits` rule and apply it to both C and Swift module settings · `Package.swift`
- [x] T006 Add regression coverage proving affected Swift 6.2 compilers force the four default module defines while unaffected compilers keep real narrowing · `Scripts/`, `.github/workflows/` as needed

**Checkpoint:** default app-project consumers link on Xcode 26.1 and 26.2;
Xcode 26.3 and 27.x keep real narrowed-trait behavior.

## Pull request 3 — remove the Xcode fallback

- [x] T007 Replace every `#if Xcode || ENABLE_*` guard with `#if ENABLE_*` in production and test sources; move wholly module-gated imports inside the same conditional so narrow builds stay warning-clean · `Sources/P256K/**`, `Tests/P256KTests/**`
- [x] T008 Remove the leftover `Xcode` compilation condition, leaving only the explicit framework module set · `Projects/Project.swift`
- [x] T009 Guard module-specific low-level binding tests so narrow trait test runs compile and link only the selected modules · `Tests/libsecp256k1BindingsTests/BindingsTests.swift`
- [x] T010 Verify the benchmark package builds and runs on Swift 6.3 and 6.4, then close the trait/linker backlog item · `Projects/Package.swift`, `Development/Roadmap/backlog.md`
- [x] T011 Update the trait behavior, Xcode-version guidance, `UInt256` migration note, changelog, and agent instructions · `README.md`, `CHANGELOG.md`, `Sources/P256K/P256K.docc/**`, `AGENTS.md`, `Tests/AGENTS.md`, `Projects/README.md`
- [ ] T012 Ping the issue #1274 author on pull request 3 for their offered `["ecdh"]`/defaults macOS and iOS Simulator consumer matrix

**Checkpoint:** narrowed-trait consumers link, the framework interface remains
identical, the benchmark builds unchanged, and every document describes the
same module contract.
