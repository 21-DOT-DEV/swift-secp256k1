# Tasks — 008 · table profiles

Ordered work for [the plan](./plan.md); measured evidence in
[research.md](./research.md). Tasks decompose as one review slice per
verification surface: the manifest itself, the native-test sync, the CI proof,
then documentation.

## Manifest and trait collision handling

- [x] T001 [P] base settings become the small profile; obsolete
  `ECMULT_GEN_PREC_BITS` dropped; `performanceTables`/`liteTables` traits
  declared; profile defines appended after module defines · `Package.swift`
- [x] T002 collision handling for the pair — documented precedence, `liteTables` wins by define ordering (ADR 0009); no guard code

**Checkpoint:** `swift build` succeeds; a scratch consumer opting into each
profile measures the right object sizes; both traits together build
successfully and measure the lite sizes — precedence, not a silent winner.

## Native test sync

- [x] T003 xcconfig matches the shipped default · `Projects/Resources/libsecp256k1Tests/Shared.xcconfig`

**Checkpoint:** upstream `libsecp256k1Tests` build and pass against the small
configuration.

## CI verification

- [x] T004 trait-combination build matrix asserting compiled table object
  sizes · `.github/workflows/` (per workflow conventions)

**Checkpoint:** CI fails when the compiled sizes diverge from the expected
profile sizes — ordering regressions cannot ship silently.

## Documentation

- [x] T005 [P] three-profile story, `.defaults` adoption pattern,
  app-only-opt-in convention, redefinition-warning note · `README.md`,
  `Sources/P256K/P256K.docc`

**Checkpoint:** a cold reader can adopt each profile from the README alone.
