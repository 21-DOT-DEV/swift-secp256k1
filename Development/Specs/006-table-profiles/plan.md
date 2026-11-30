---
feature: 006
title: Consumer-selectable libsecp256k1 table profiles via package traits
phase: null
status: In Progress
updated: 2026-11-29
adrs: [0009]
---

# Consumer-selectable libsecp256k1 table profiles via package traits

The vendored C library compiles roughly a megabyte of read-only multiplication
lookup tables into every consumer binary because `Package.swift` never chose a
configuration — it inherited upstream's nothing-specified fallback plus a
desktop-class window. This feature makes the small mobile-first configuration
the default and exposes the two other operating points real consumers use as
opt-in package traits. Tooling work, no roadmap phase. Produces
[ADR 0009](../../ADRs/0009-libsecp256k1-table-profiles-small-default-with-trait-opt-ins.md).

## 1. Goal & success criteria

- A consumer who changes nothing ships ~10 KiB of tables instead of ~1,046 KiB.
- A consumer can opt into the desktop-performance or extra-small profile by
  adding one trait name to their dependency, keeping `.defaults`.
- Key formats, signature formats, and the public API do not change; only
  binary size and operation speed change.
- Continuous integration proves which tables each trait combination compiled
  by measuring object sizes, not by trusting build flags.

## 2. Scope

**In scope:** `Package.swift` base settings and two new traits; the upstream-test-runner xcconfig sync; CI size
verification; consumer documentation.

**Out of scope (with owners):** arbitrary `ECMULT_WINDOW_SIZE` values above 15
and non-curated comb pairs — both need regenerated vendored tables (upstream
pin owner); regenerating or patching vendored sources (forbidden by vendir
policy); multiple XCFramework variants (rejected, ADR 0009); numeric-valued
trait parameters (SwiftPM does not have them).

## 3. Design

Three curated profiles, no independent knobs — upstream itself only
pregenerates three comb layouts and tests few pairings, and `rust-secp256k1`
settled the identical constraint the same coarse way:

| Profile | `ECMULT_WINDOW_SIZE` | `COMB_BLOCKS`/`COMB_TEETH` | Table bytes | Adoption |
|---|---|---|---|---|
| small (default, not a trait) | 8 | 2 / 5 | ~10 KiB | automatic |
| `performanceTables` | 15 | 43 / 6 | ~1,110 KiB | opt-in trait |
| `liteTables` | 4 | 2 / 5 | ~2.5 KiB | opt-in trait |

The small profile is baked into unconditional base compile settings — it is
**not** a trait — so opting in is purely additive from the consumer's side:
`traits: [.defaults, "performanceTables"]`. Profile traits append their
compile definitions after the base definitions; command-line macro
redefinition is last-wins in clang and GCC, so the explicit choice silently
beats the default even when transitive dependencies re-enable default traits.
Both explicit profiles together resolve by documented precedence:
`liteTables` wins — its defines are emitted last, and macro redefinition is
last-wins — because size is the harder constraint of the pair.

```mermaid
flowchart TD
    subgraph consumer["Consumer package graph"]
        A["app: traits [.defaults, performanceTables]"]
        B["transitive library: plain dependency (no table trait)"]
    end
    subgraph spm["SwiftPM resolution"]
        U["union of traits per package<br/>(SE-0450 unification)"]
    end
    subgraph compile["libsecp256k1 compile settings (ordered array)"]
        BASE["base defines (unconditional):<br/>ECMULT_WINDOW_SIZE=8 COMB_BLOCKS=2 COMB_TEETH=5"]
        MOD["module defines .when(traits:)"]
        PROF["profile defines .when(traits:) appended LAST — last-wins override"]
    end
    LITE["both profiles enabled:<br/>liteTables wins — its defines emit last<br/>(documented precedence)"]
    BIN["one table configuration compiled;<br/>CI measures object sizes"]
    A --> U
    B --> U
    U --> PROF
    PROF -.-> LITE
    LITE -.-> BIN
    BASE --> MOD --> PROF --> BIN
```

## 4. Implementation steps

1. `Package.swift`: drop obsolete `ECMULT_GEN_PREC_BITS` (ignored by upstream
   v0.7.1); base becomes `ECMULT_WINDOW_SIZE=8 COMB_BLOCKS=2 COMB_TEETH=5`;
   declare the two traits; append profile defines after module defines.
2. Precedence by ordering: `liteTables`' profile defines are emitted after `performanceTables`' in the `cSettings` array, so enabling both resolves to lite tables — no guard code anywhere (rationale: ADR 0009).
3. `Projects/Resources/libsecp256k1Tests/Shared.xcconfig`: match the shipped
   default (drop `ECMULT_GEN_PREC_BITS`, set window 8 + comb 2/5).
4. CI: build each trait combination, measure `precomputed_ecmult*.o` sizes,
   fail on mismatch. Raw table bytes are 8,192/2,048 small,
   1,048,576/88,064 performance, 512/2,048 lite; compiled objects carry
   several KiB of toolchain metadata on top, so CI asserts wide size bands
   rather than exact bytes.
5. README + DocC: three-profile story, `traits: [.defaults, …]` adoption
   pattern, app-only-opt-in convention, warning about redefinition noise.

## 5. Verification

- [x] `swift build` default: objects measure small-profile sizes
- [x] `swift build --traits performanceTables` / `--traits liteTables` or scratch
      consumer probes measure the right sizes per profile
- [x] both traits together build successfully with lite tables — precedence, not a silent winner
- [x] `swift test` passes on the default profile
- [x] upstream `libsecp256k1Tests` pass against the matched xcconfig
- [x] Tuist/Xcode generation still builds (trait propagation risk documented)

## 6. Risks and mitigations

- **Ordering of cSettings in the compile command is undocumented.** Mitigated
  by CI object-size measurement — a broken override fails CI loudly; it cannot
  silently ship wrong tables.
- **Macro-redefinition warnings in opting consumers' build logs.** clang/GCC
  warn per compile unit when a profile overrides the base. Mitigation: document;
  investigate warning suppression at implementation time.
- **`Xcode` compilation condition is defined even in command-line `swift build`
  from the Swift 6.4 toolchain generation** (probe-verified across Xcode
  26.1–27.2: absent on Swift 6.2.1–6.3.3, present on 6.4+), so there `#if
  Xcode || ENABLE_MODULE_*` guards compile all Swift module code regardless of
  traits; misconfiguration surfaces as linker errors (compile-time on 6.1–6.3
  command-line builds, where the condition is absent). Mitigation: verification
  asserts on C objects, not Swift compilation.
- **Trait-conditional settings may not propagate through Tuist-generated Xcode
  projects.** The XCFramework needs no trait — small is the unconditional base —
  so the release artifact is correct regardless; consumer-side Xcode trait
  behavior is documented as a known limitation pending verification.
- **Both explicit profiles together resolve by precedence, not error** —
  `liteTables` wins. Amended post-review (ADR 0009 amendment): symbol-graph
  extraction enables every trait, so a hard error makes the package
  undocumentable by the standard toolchain.

## 7. Out of scope (follow-ups)

- Detecting the compiled table configuration in the XCFramework verifier
  (`Scripts/verify-p256k-xcframework.sh` currently cannot tell).
- Platform-specific default tuning (rejected — uniform default).
- Middle 22 KiB profile (rejected — accidental upstream fallback, no constituency).

## 8. Division of labor

Single-author feature; review slices follow the task groups in
[tasks.md](./tasks.md). Measured evidence in [research.md](./research.md).
