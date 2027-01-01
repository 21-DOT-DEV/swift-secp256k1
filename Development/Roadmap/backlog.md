# Backlog: Future Consideration

**Purpose**: Items deferred for future consideration, not currently scheduled as phases  
**Last Updated**: 2026-12-26

> Items with strong downstream demand were **promoted to first-class phases** (see [roadmap](README.md)): adaptor signatures & MuSig2-L2 (Phase 6), HD-wallet / BIP-32 serialization (Phase 7), Cashu BDHKE + DLEQ (Phase 8), Silent Payments & ellswift (Phase 10), FROST & half-aggregation (Phase 11). General-purpose crypto (ChaCha20, AES, scrypt, SHA-3) is **sourced from swift-openssl** per the Package Separation section — not a backlog item.

---

## Tooling: strict SwiftLint policy and baseline cleanup

**Status**: Deferred — policy decision required; documented during the `DIVIDE-BY-INT256` self-review on 2026-12-05

**Priority**: Medium — the strict pre-commit lint gate is red independent of any one feature, so maintainers must either bypass it or mix large style-only corrections into otherwise focused work

**Notes**: Evidence, not inference: `.build/swiftlint/out/Products/Debug/swiftlint lint --strict --no-cache --reporter xcode` exited 2 with **2,367 serious violations in 72 files** (log SHA-256 `10579dfacfca7614925caa16596ba74b441a3193ff0364ab66432c5e42b5bd97`). The seven UInt256 production/regression files reviewed for the 256-bit repair account for **402** of those violations: 350 in the four production files and 52 across `_UInt256WordAssembler.swift` plus the three regression suites. Their dominant rules are `identifier_name` (196), `explicit_type_interface` (101), `explicit_acl` (43), and `attributes` (27); `type_contents_order` contributes 19. The conflict is therefore project-wide and pre-existing, not evidence that the arithmetic repair is wrong. The useful policy question is also concrete: `identifier_name` is configured with an error below four characters, which collides with conventional fixed-width arithmetic names such as `q`, `r`, `lo`, `hi`, `lhs`, and `rhs`; `explicit_acl`/`explicit_top_level_acl` collide with the deliberately concise bare Swift Testing suite shape; and `explicit_type_interface`, `attributes`, and `type_contents_order` would require broad mechanical rewrites in bit-manipulation code whose layout sometimes communicates semantics. **Suggested fix**: handle this as its own lint-policy spec or ADR before any cleanup commit. First decide which rules are intended to be normative for fixed-width arithmetic and Swift Testing suites. Prefer narrowly scoped configuration over cosmetic rewrites where the rule is a poor fit — for example, add exact mathematical names or precise regular expressions to `identifier_name.excluded`, and consider SwiftLint nested `.swiftlint.yml` files for focused subtrees (SwiftLint merges at most one nested configuration per file, and nested configurations cannot be used together with a `--config` override). Do not solve the conflict by globally weakening every rule or scattering blanket file-level disables. If the maintainer instead chooses strict compliance, split mechanical access-level, type-annotation, attribute-order, and declaration-order rewrites into dedicated style commits after the policy decision, never inside arithmetic fixes.

**Acceptance**: The chosen policy is recorded in a spec or ADR; the strict lint command's baseline is either clean or has an explicit, reviewed suppression mechanism; any necessary style rewrite is separated from functional commits; `swift test --traits default,uint256` remains green after the cleanup.

---

## Tooling: benchmark regression-gate enforcement and same-runner methodology

**Status**: Deferred — separate infrastructure pull request decided during the `DIVIDE-BY-INT256` review on 2026-12-05

**Priority**: High — pull-request benchmark comments can currently display large median regressions beside a green “No regressions detected” verdict, so reviewers may merge performance or cryptographic-arithmetic changes on misleading evidence

**Notes**: Evidence, not inference: `.github/workflows/benchmark-pr.yml` runs `swift package benchmark baseline compare main pr --no-progress --format markdown` and treats its exit status as the regression gate. In the pinned `package-benchmark` tool, `baseline compare` only renders the delta report; threshold evaluation and nonzero regression exits live in the separate `baseline check` command, matching the upstream CI example that runs `baseline check main pull_request` before using `baseline compare` for display. The comparison methodology is independently weak: `benchmark-main.yml` stores a `main` artifact from a prior hosted run, while `benchmark-pr.yml` measures the pull request later on another hosted runner, so the comparison mixes machine, load, compiler-layout, and time effects with the code delta. Industry continuous-benchmarking practice favors measuring baseline and candidate back-to-back on the same runner, repeating or interleaving enough runs to estimate noise, and gating only on statistically or operationally meaningful regressions. A same-machine macOS/arm64 reproduction on 2026-12-05 — merge-base `c1b8bb8e` versus `9c7393e1`, Swift 6.3.3, 10,000 samples per operation — did **not** reproduce the reported addition, subtraction, multiplication, or modular-addition median regressions (all four medians were unchanged); it is evidence against the hosted comparison, not a substitute for a repeated noise-floor study. The same probe also showed that `baseline check` can exit nonzero with `benchmarkThresholdImprovement` when the candidate is better, so the workflow must distinguish regression exits from improvement exits deliberately rather than treating every nonzero result as a failure. **Suggested fix**: implement this as a focused infrastructure pull request, not inside an arithmetic or feature repair. Build and benchmark both the base commit and the pull-request commit in the same job on the same runner, close together in time; run `baseline check main pr` before `baseline compare main pr`; keep the compare output as the human-readable report; measure the noise floor by comparing identical code against itself; and document whether the stored-main artifact remains useful as an advisory trend signal or is removed from pull-request gating. If same-runner measurement is judged too costly, the cached-baseline comparison must be explicitly advisory rather than a pass/fail gate. Follow `.github/AGENTS.md`: least-privilege permissions, no unnecessary third-party actions, and no broader workflow permissions.

**Acceptance**: A deliberate regression fixture fails the pull-request benchmark job through `baseline check`; the human-readable comparison still posts; an identical-code comparison documents the measured noise floor; baseline and candidate measurements come from the same runner in the same job unless a written exception makes the result advisory-only; the arithmetic pull request's benchmark evidence is rerun after the infrastructure repair before any optimization decision relies on it.

---

## Tooling: benchmark package trait/linker behavior under Swift 6.4

**Status**: Done — spec 010 / ADR 0011; verified 2026-12-25

**Priority**: Medium — closed; regression coverage lives in `Scripts/verify-trait-module-contract.sh`

**Notes**: The 2026-12-05 reproduction was accurate: with Xcode 27.2 / Swift 6.4.2, the benchmark package linked Swift wrappers for MuSig and Schnorr without their trait-selected C objects because Swift 6.4 command-line builds define the `Xcode` compilation condition and the old guards treated it as a full-feature fallback. The chosen repair is the contract-level one: `Xcode` no longer participates in module guards, the uppercase `ENABLE_*` flags select the same modules in C and Swift, and `Projects/Package.swift` keeps its narrow `traits: ["uint256"]` dependency because the benchmark exercises only that pure-Swift arithmetic surface. **Local verification**: the full `swift package benchmark --no-progress` run built and executed all seven UInt256 benchmarks (`add`, `addMod`, `dividingFullWidth`, `mul`, `mulMod`, `multipliedFullWidth`, `sub`) under both Xcode 26.6 / Swift 6.3.3 and Xcode 27.3 / Swift 6.4.4. The behavior is documented in `Projects/README.md` → “Benchmarks”.

**Acceptance**: Met — `swift package benchmark` builds and runs on the documented Swift 6.3- and 6.4-generation toolchains; the enabled package traits match the benchmark target's compiled surface; the trait contract and benchmark behavior are documented in `Projects/README.md` and ADR 0011.

---

## Tooling: DocC generation matrix across Xcode 26 and 27

**Status**: Deferred — split from spec 010 on 2026-12-26

**Priority**: Medium — release documentation remains green on the pinned Xcode 26.4 workflow, but the unexplained Xcode 27 failure can block a future documentation-toolchain upgrade

**Notes**: During spec 010 verification, `swift package generate-documentation --target P256K --analyze --warnings-as-errors` — the command that builds the API documentation archive for the `P256K` Swift library target — failed in the original local repository on Xcode 27.3. SwiftPM tried to inventory the `libsecp256k1` C cryptography target with clang `-extract-api`, and the synthetic input combined mutually exclusive private implementation headers, including both native and structured 128-bit integer implementations. Byte-identical temporary copies and fresh clones passed on the same Xcode 27.3 toolchain; moving the original repository's 12 GB `.build` build-products directory aside and building fresh did not fix the original copy. The evidence therefore does not establish either a product-source regression or a general Xcode 27 regression. `docc-release.yml` — the workflow that builds release documentation — still succeeds on GitHub Actions with Xcode 26.4. **Suggested fix**: handle this as a focused spec or infrastructure pull request. Compare the original repository and a byte-identical temporary copy across Xcode 26.4, 26.6, and 27.3, with build caches and package caches controlled; compare complete `-extract-api` command lines and header input lists before changing any source.

**Acceptance**: The matrix identifies whether the failure follows the Xcode version, repository metadata, path-specific cache state, or package caches; `docc-release.yml` either remains pinned with a written reason or upgrades with passing evidence; no vendored C source or multiplication-table workaround is introduced.

---

## Tooling: Mermaid diagram validation in CI

**Status**: Deferred — specced separately, not part of spec 004's wave
**Priority**: Low — the absence costs a broken diagram surviving review, not a broken build
**Notes**: The diagram rule landed by convention only (`Development/README.md` → "Design diagrams") on 2026-10-22, with CI deferred here. Two gates were researched: **structural** — a Tengo-script Vale rule (Vale runs arbitrary per-document logic on fenced blocks; it cannot invoke external programs, so it enforces the *presence* policy only: a `plan.md` Design section covering ≥3 interacting parties with no mermaid fence warns, scoped to `Development/Specs/**`); **syntax** — render-validation with the official `ghcr.io/mermaid-js/mermaid-cli/mermaid-cli` image pulled by sha256 digest (the Vale/vendir pinned-binary pattern, and the repo already runs Docker in `docker-builds.yml`). Decision (2026-10-22): **Docker image only** — the npm-based lighter alternative (@mermaid-lint/cli) was evaluated and proofed against the spec-004 exemplar, then rejected as a new toolchain/supply surface; no Node packages in this repo's CI. Do **not** use pandoc (no Mermaid evaluation) or SwiftLint (Swift-source-only) — both ruled out by research on 2026-10-22. Vale's limitation is documented by its own project: external program invocation was requested and closed not-planned (`vale-cli/vale#939`); its scriptable check point (Tengo, per-block) does string logic only. Image size verified against the Docker Hub tag listing (~1.0 GB compressed, `minlag/mermaid-cli:12.0.1`) — and proven to be the same artifact as the chosen GHCR image: the official index's per-platform digests (`30a3ca1a…`, `3343ce06…`) are letter-identical to the hub tag's, and digests are content addresses; `minlag` is the tool maintainer's hub account. New jobs follow `.github/AGENTS.md` conventions (`permissions: {}`, no new third-party actions).
**Acceptance**: A `Development/Specs/` entry adds both checks to `development-docs.yml` (or a sibling workflow); a deliberately broken diagram fails the job; the Vale structural rule fires on purpose.

---

## Tooling: generated namespace-inventory diagrams

**Status**: Deferred — evaluate when a real consumer asks what a namespace exposes
**Priority**: Low — sketch-grain diagrams in plans cover the communication need today
**Notes**: Complete member maps of a namespace (e.g. everything under `P256K.Schnorr`) are never hand-drawn (they rot by design — Fowler's blueprint-mode failure); generate them from source with SwiftPlantUML (SourceKitten-based, and SourceKitten is already a dev dependency) on demand or periodically. Output is PlantUML text; convert to committed SVG if it must appear where GitHub is not the renderer.
**Acceptance**: A documented command produces the inventory diagram for a named namespace; the artifact carries a generation date.

---

## Release: bump trait-adoption version pins with the table-profiles release

**Status**: Pending — part of the version-bump release that ships table profiles
**Priority**: High — the adoption snippets cannot resolve until this lands
**Notes**: README.md and `Sources/P256K/P256K.docc/GettingStarted.md` show `performanceTables`/`liteTables` adoption snippets pinned at `.upToNextMinor(from: "0.25.1")` per maintainer policy (docs pin the current release until the version bump). Because `.upToNextMinor` caps below the next minor, those two snippets only become resolvable when the pins bump to the release that introduces the traits. The module-trait snippets (`ellswift`/`uint256`) stay at 0.25.1 — those traits already exist there.
**Acceptance**: In the release commit that ships table profiles, the two table-profile adoption pins read the new release version and no other pins change.

---

## Future package: `swift-secp256k1-zkp`

### Extract the zkp product line into a dedicated package

**Status**: Deferred — to be specced when zkp demand funds it (spec 003 / ADR 0008)  
**Priority**: Low — gated on demand, not machinery  
**Notes**: A new repository, not a restore of the removed targets. Its `vendir.yml` pulls two `git:` sources: this repo's `Sources/P256K/**` — the shared Swift surface stays canonical here, and the pull carries the vendored `swift-crypto/` subtree and `P256K.docc` with it, keeping both version-coupled to the surface they serve (a separate `apple/swift-crypto` source is the variant for independent bumps, but then the P256K pull needs `excludePaths` on `Sources/P256K/swift-crypto/**` or the tree double-vendors — duplicate `Digest`/`SecureBytes` definitions) — and BlockstreamResearch's `secp256k1-zkp` (resume point: this repo's last pin `08d1cd0c`, which predates the fork's `frost` module). Two target names do the work: the C target is named `libsecp256k1` so the pulled `import libsecp256k1` lines resolve verbatim — the post-removal import sweep left zero zkp-conditional imports — and SwiftPM's graph-wide target-name uniqueness then makes the two packages mutually exclusive at resolution, which is exactly the drop-in-replacement property (a consumer needing both could try `moduleAliases`, untested through the vendored imports); the Swift target is named `P256K`, making migration manifest-only — `import P256K` and the `P256K.*` API are unchanged. The future manifest re-declares the zkp module traits against the fork's `ENABLE_MODULE_*` defines; sync rides the existing `vendir-check` gate shape and the ADR-0007 centralized updater — no bespoke machinery on either side. The `rust-secp256k1-zkp` precedent nuances the model: it re-exports vanilla `rust-secp256k1` and its `-zkp-sys` crate prefix-renames every vendored symbol so both coexist — our vendir no-patch rule can't carry symbol renaming, so module-name exclusivity is the honest equivalent. Candidate scope — everything that needed the fork's C: Phase 6's adaptor-signature feature (`ecdsa_adaptor`; the fork's `musig` module also adds a zkp-only `adaptor` arg to `secp256k1_musig_nonce_process` — Schnorr adaptor signatures), Phase 11's Schnorr half-aggregation (`schnorrsig_halfagg`), FROST, and the un-phased modules below — vendored here through `0.23.2`, never wrapped:

| C module | Capability | Cohort | Priority |
|----------|-----------|--------|----------|
| `secp256k1_ecdsa_s2c` | Sign-to-contract / anti-exfil | Bitcoin | Low |
| `secp256k1_rangeproof` / `secp256k1_surjectionproof` | Confidential assets | Liquid-style | Low |

The fork's remaining experimental modules (`generator`, `bppp`, `whitelist`) were vendored but never wrapped and carry no demand signal.

**Acceptance**: A `Development/Specs/` entry scopes the package in its own repo; `vendir sync` reproduces both sources; the result builds with zero plugins.

---

## Tooling: upstream v0.7.1 → v0.8.0 pin bump + extended upstream test vendoring

**Status**: Deferred — deliberately excluded from spec 004's wave (decision 2026-10-22); specced separately  
**Priority**: Medium — the pin is one released version behind; upstream ran at 16 iterations exit-0 here on 2026-10-22, so there is no urgency signal  
**Notes**: v0.8.0 (upstream tag from 2026-08-03) is backward-compatible with what this package uses: the only removed symbols are `secp256k1_context_no_precomp` and the deprecated `secp256k1_schnorrsig_sign`, neither of which has a call site in the package's own wrapper or test code — hits exist only inside the vendored trees (`Sources/libsecp256k1/` declarations, plus `Projects/Sources/libsecp256k1Tests/`'s `tests.c:192` and `tests_impl.h:824`, which check those very aliases and whose deletion the lockstep bump carries) plus a doc mention. Adds a Silent Payments module (BIP-352; shaped API already has a `SilentPaymentsAPIShapeSuite`), an `secp256k1_context_set_sha256_compression` hook (hardware SHA-256), and field-arithmetic speedups that matter mostly on GCC/MSVC. Behavioral change to note: `secp256k1_ellswift_xdh` now rejects secret keys at or above the curve order — pair the bump with the outstanding wrap-or-drop decision on the `ellswift` trait. Precedent per `vendir.yml`'s documented flow: edit the shared `&secp256k1-ref` anchor → `vendir sync` → review the lock delta → run `libsecp256k1Tests` → PR on a `vendor/libsecp256k1-*` branch. In the *same* spec, extend `Projects/Sources/libsecp256k1Tests` vendoring to upstream's exhaustive and constant-time suites (`tests_exhaustive.c`; the MSan/Valgrind-driven `ctime_tests` machinery, which needs the upstream configure-time defines and is exactly the part plain `swift test` cannot pick up). Proven mechanism for running those suites under `swift`: compile `tests`/`noverify_tests`/`exhaustive_tests` as `executableTarget`s through one-line shim translation units (`ctest-*` sources that `#include` the real upstream file — required because the same file can't belong to two SwiftPM targets and `sources:` can't escape the target directory), matching upstream's CMake `TEST_DEFINITIONS` including `SUPPORTS_CONCURRENCY=1` for the fork-based concurrency tests.
**Acceptance**: `vendir sync` lands the v0.8.0 SHA on all three secp256k1 entries in lockstep (the fourth `vendir.yml` source is apple/swift-crypto, unchanged); full test battery + `libsecp256k1Tests` pass on the bumped tree; the new suites execute in CI.

---

## Niche / deprecated primitives

| Item | Notes | Priority |
|------|-------|----------|
| **SipHash-2-4** | Zone C (built-here low; swift-openssl fallback). Needed by the BIP-152/158 filters below | Low |
| **MurmurHash3 (32-bit)** | BIP-37 Bloom filters; deprecated, not in OpenSSL → only if a consumer needs it | Low |
| **Strict DER validation (BIP-66)** | Likely already handled by libsecp256k1; review only | Low |

---

## Data Structures

General-purpose structures supporting specific BIPs (in-repo vs recommend-external is undecided):

| Item | BIP | Notes |
|------|-----|-------|
| **Bloom Filters** | BIP-37 | Uses MurmurHash3; deprecated (privacy); low |
| **Golomb-Coded Sets** | BIP-158 | Uses SipHash; modern filter; medium if SipHash is built |
| **Merkle Trees / taptrees** | BIP-341 | Tagged-hash based; medium-high for Taproot completeness |

---

## Deferred applications (CLIs)

**Promoted 2026-08-01**: the CLI tools (MuSig2 CLI, address generator, ECDSA signing CLI, Schnorr verifier) were promoted from this backlog to **Phase 9.5 — Command-Line Tool** for the 2026 funding window (Q5 of the shared 2026 roadmap). See [phase-9.5-cli-tool.md](phase-9.5-cli-tool.md).

---

## Platform Support

### Windows Build Support

**Status**: Deferred — no plugin-era blocker remains  
**Priority**: Low (Windows is not a primary Swift platform)  
**Notes**: The `SharedSourcesPlugin`'s POSIX `find + cp` blocker retired with the plugin (spec 003); what is left is a Windows CI runner plus whatever portability fixes `Sources/P256K` and the vendored C tree still need — none of it re-verified since the removal.  
**Acceptance**: `swift build` succeeds on Windows without symlink errors; Windows CI job passes.

---

## Hardening

### UInt256 branchless long-division prototype

**Status**: Deferred — separate experiment decided during the `DIVIDE-BY-INT256` review on 2026-12-05; deliberately excluded from the arithmetic correctness pull request

**Priority**: Low — defense-in-depth only while `UInt256` remains a documented general-purpose variable-time integer; it cannot make the type safe for secret scalars by itself

**Notes**: The unsigned long-division loop already runs for a fixed 256 iterations, but each iteration branches on whether the running remainder is large enough to subtract the divisor. The low-cost prototype is narrow: always compute the subtraction candidate, use a borrow/carry-derived mask to select either the reduced or unreduced remainder, and select the corresponding quotient bit without a source-level branch. This does **not** address the divisor-size fast path, native `UInt128` division timing, comparisons, modular reduction, signed arithmetic, or secret shift amounts, so the result must never be documented as constant-time. Industry evidence also warns that LLVM can transform apparently branchless source back into branches; source shape alone is not evidence. Validation therefore follows the hybrid validation contract agreed on 2026-12-05: source audit, targeted release-mode machine-instruction inspection on each claimed platform, and a small fixed-versus-random statistical timing experiment whose result is treated as leakage-detection evidence rather than proof. Measure the performance cost in the same experiment; branchless conditional subtraction does more work by design and may be a deliberate rejection outcome. Do not weaken the corrected public smart-shift, division-by-zero, overflow, or word-width semantics to reduce that cost.

**Acceptance**: A dedicated experiment or spec records the exact patch, correctness tests, release-mode instruction evidence, timing methodology and measurements, and performance delta; any merged documentation claims only narrow leakage reduction for inspected builds; `swift test --traits default,uint256` remains green; the maintainer explicitly accepts or rejects the measured performance/security trade-off.

### UInt256 timing-leak surface inventory and selective hardening disposition

**Status**: Deferred — audit follow-up to the `DIVIDE-BY-INT256` review; no production rewrite is authorized by this entry

**Priority**: Low — useful for informed defense-in-depth and future API design, but secondary to the explicit non-secret contract

**Notes**: Inventory the remaining operand-dependent timing surface before choosing more hardening: equality and comparison currently use ordinary Boolean short-circuit/conditional logic; modular addition and reduction branch on overflow and comparisons; signed arithmetic branches on signs; regular shifts branch on shift amounts; division has both a divisor-size fast path and native `UInt128` division. Classify each site by whether the varying input is normally public (for example loop-index shift amounts), whether a branchless replacement is algorithmically meaningful, and whether the cost is bounded. Do not treat `addMod`/`mulMod` as easy candidates: they accept arbitrary unreduced operands, so general division/reduction remains value-dependent even if one conditional subtraction is made branchless. The useful output is a disposition table — prototype, reject as misleading, reject as too costly, or defer to a secret-safe API — not a blanket branchless rewrite.

**Acceptance**: The audit publishes a per-operation timing-surface table with a documented disposition for equality, comparison, division, modular arithmetic, signed operations, and shifts; every accepted prototype inherits the branchless-division validation requirements; rejected sites record why partial hardening would be misleading or disproportionate.

### UInt256 secret-scalar API-boundary documentation

**Status**: Deferred — documentation/misuse-resistance follow-up identified during the `DIVIDE-BY-INT256` review

**Priority**: Medium — the current wording is easy to misread even though the warning itself is correct

**Notes**: `UInt256` is described as the natural Swift representation for a secp256k1 private-key scalar or field element, while the same documentation correctly warns that operations are not constant-time and must not be used for secret scalar arithmetic. `P256K.Signing.PrivateKey.init(_ staticInt: UInt256, format:)` also imports the integer's raw bytes directly into a private key. That initializer is a representation conversion rather than scalar arithmetic, but the combination can invite users to construct or manipulate secrets in a type explicitly unsuited to secret arithmetic. Clarify the boundary without breaking API: the integer may represent a scalar-sized value or a test/public constant, the private-key initializer imports an already-formed 32-byte scalar, and callers must not use `UInt256` operations as a replacement for `libsecp256k1`'s constant-time scalar or field arithmetic. Consider adding the warning directly to the initializer and removing wording that sounds like an endorsement of secret arithmetic. Any deprecation or API redesign needs its own spec.

**Acceptance**: The type documentation and private-key initializer together state the boundary unambiguously; examples do not imply secret scalar arithmetic is safe; users are directed to the upstream constant-time implementation for secret operations; no constant-time claim is added for `UInt256` itself.

### Secret-safe fixed-width modular arithmetic API

**Status**: Deferred — long-term design direction; not a retrofit of `UInt256` and not currently scheduled

**Priority**: Low — no verified downstream consumer requirement yet, and existing secret scalar arithmetic is already delegated to the upstream C implementation

**Notes**: If the package ever needs public secret-safe modular arithmetic in Swift, industry practice points to a separately designed cryptographic type rather than gradual mutation of a general-purpose integer: fixed or explicitly announced limb width, operands constrained to a known modulus, fixed iteration counts, branchless conditional selection, Montgomery or Barrett reduction instead of general division, explicit variable-time API names where timing depends on public parameters, and per-architecture validation. Swift currently lacks a stable source-level intrinsic equivalent to the proposed LLVM constant-time selection primitive, and even that primitive would cover selection rather than a complete division or reduction algorithm. The first task is therefore a threat-model and consumer-demand spec, not implementation. It should compare three outcomes: delegate to `libsecp256k1` and expose no general secret arithmetic; implement a narrowly scoped fixed-modulus API with documented platform validation; or explicitly decline the feature. Do not use partial `UInt256` hardening as the justification for claiming this capability.

**Acceptance**: A spec records the threat model, consumer demand, API boundary, constant-time meaning, validation plan, and performance budget, then chooses delegation, scoped implementation, or explicit rejection; any implementation claim is supported by generated-code inspection plus deterministic/static or statistical timing evidence appropriate to the claimed platforms.

### Fixed-size input validation across the C boundary

**Status**: Done — landed with the recoverable-signature validation fix (2026-10-20); digest sites later refined to SEC1 normalization  
**Priority**: Medium — memory-safety hardening; every remaining site is an out-of-bounds *read* on a caller-provided length (the only out-of-bounds *write*, `session_secrand32`, was fixed with the MuSig work)  
**Notes**: Public `[UInt8]`/`Digest` parameters reach upstream functions that read a fixed 32 bytes with no length check — a short input reads out of bounds. Fixed-size *non-digest* inputs guard `count == P256K.ByteLength.dimension` before the C call: `Schnorr+Tweak.swift` `add(_ tweak:)` ×2, `Schnorr+Signature.swift` `signature(for:auxiliaryRand:)` (`ndata`), `ECDSA+Tweak.swift` `add`/`multiply` ×4, `MuSig+Tweak` ×2, MuSig `extraInput32`/`SessionSecretRand`. *Digest* inputs (semantically `msg32`, not fixed byte strings) are instead normalized per SEC1 §4.1.3 — leftmost-32 for longer digests, integer value for shorter — at `ECDSA` sign/verify, `Recovery` sign/recover, MuSig `partialSignature`/`partial_sig_verify`, and `Nonce.generate(msg32:)`; that matches Go `crypto/ecdsa`, OpenSSL, and FIPS 186-5, and restored the released non-throwing signing signatures. A follow-up sweep of the same defect class — public bytes reaching a *fixed-size* C read — closed two more paths: `Signing.ECDSASignature.init(compactRepresentation:)` (fixed-64 `ecdsa_signature_parse_compact` → `incorrectParameterSize`) and malformed-length `Schnorr`/`MuSig`/`Signing` `XonlyKey`s reaching the fixed-32 `xonly_pubkey_parse`. The x-only fix lands at construction: `XonlyKey.init` validates length *and* curve-point membership via `xonly_pubkey_parse`, so a malformed x-only key is unrepresentable — `isValid`, `add`, `init(xonlyKey:)`, and `negation`'s `fatalError` all inherit the invariant instead of each guarding it.  
**Acceptance**: Every public `[UInt8]`/`Digest` input feeding a fixed-size C read is normalized or length-checked before the call; regression test per site; `swift test` green.

### Full opacity for MuSig session and key-aggregation-cache state

**Status**: Done — spec 004 (audit hardening): the key-aggregation-cache half landed via T016, the session half via T032, both for 0.25.0  
**Priority**: Medium — defense-in-depth  
**Notes**: Upstream v0.7.1 exposes no serialize/parse API for `secp256k1_musig_session` (133 bytes) or `secp256k1_musig_keyagg_cache` (197 bytes), so blobs crossing the API could only be checked by size plus the 4-byte magic prefix — a crafted blob with a valid prefix but corrupt body still reached `session_load`/`keyagg_cache_load`, whose `ARG_CHECK` aborts the process. The durable fix landed architecturally, exactly as this item prescribed: neither struct is persistable `Data` through the public API anymore. The cache lives only inside the key types — the `cache:` facade initializers and public `cache` accessors are gone, so a key rebuilt from serialized bytes is verification-only and resuming a session means re-running `MuSig.aggregate(_:)` over the participant keys (T016). The session appears nowhere in the API at all — `PartialSignature` carries the signer's `publicKey` and `nonce` (the public round 0–1 material) instead of the blob, and every consumer rebuilds the session in-process from the declared (aggregate nonce, msg32, key-aggregation cache) triple via `secp256k1_musig_nonce_process` (T032); `MuSigOpaqueState` retains only the cache magic validator the internal cache-carrying types still need.  
**Acceptance**: Met — spec 004 records the decision; no public API accepts session or cache bytes; `swift test` green.

### `keyagg_cache` input on MuSig nonce generation

**Status**: Deferred from the MuSig nonce-generation fix (2026-10-18)  
**Priority**: Medium — misuse-resistance hardening  
**Notes**: BIP-327 recommends feeding the aggregate public key into nonce derivation as defense-in-depth; `secp256k1_musig_nonce_gen` takes it as `keyagg_cache`, which `Nonce.generate` currently passes as `nil`. An optional `publicKeyAggregate:` parameter (accepting `P256K.MuSig.PublicKey`, which already carries the 197-byte cache) would expose it. Once exposed, BIP-327 nonce-gen vector case 1 (`aggpk` set) becomes reproducible at the Swift layer — the vector suite currently skips it with that reason stated. Motivate by misuse resistance, not vector coverage.  
**Acceptance**: `generate` accepts an optional aggregate key and forwards its cache to upstream; BIP-327 case 1 verifies `expected_pubnonce`/`expected_secnonce` exactly.

### Secret-material copies → direct `SecureBytes` pointers

**Status**: Done — landed (2026-10-22)  
**Priority**: Medium — secret-material hygiene  
**Notes**: Scrubbing copies after the fact does not hold up in Swift: `SecureBytes.bytes` makes a fresh plain `[UInt8]` on every call, expression-level temporaries like `seckey_verify(ctx, key.bytes)` are unreachable by `defer`, and copy-on-write can leave unseen duplicates. The durable fix is to stop copying — every `.bytes` read on `SecureBytes` and every `Array(secretMaterial)` reaching C in `Sources/P256K` now passes `withUnsafeBytes`/`withUnsafeMutableBytes` pointers straight into the C calls (`PrivateKeyImplementation`, the ECDSA/Schnorr/MuSig tweak methods, signing, ECDH), and `Context.create()` passes its `SecureBytes` seed pointer directly to `secp256k1_context_randomize`. The pointer borrows go through internal `withUnsafeBytePointer` / `withUnsafeMutableBytePointer` / `withUnsafeMutableBytes(boundTo:)` helpers so call sites pass a non-optional typed pointer straight into `ARG_NONNULL` parameters; helper guards report through `P256K.invariantFailure`, not `precondition` (which `-Ounchecked` compiles out). The sweep covers the write side too: C secret outputs land directly in `SecureBytes` storage via `init(unsafeUninitializedCapacity:)` (ECDH shared secret, `keypair_sec` tweak output), `secp256k1_musig_secnonce` is bound into `SecureBytes` storage so `nonce_gen`/`partial_sign` write and zero it in place, and `secp256k1_keypair` locals are `memset_s`-scrubbed after their last use. Regressions are blocked at compile time rather than by lint: the accessor — renamed `byteArray` because Foundation's `Data.bytes` (`RawSpan`) shadows any extension member on newer SDKs, with `.bytes` kept as a deprecated alias — is declared on `ContiguousBytes where Self: CopyableBytes`, a marker protocol `SecureBytes` deliberately does not conform to, so `.byteArray` on `SecureBytes` fails to build (`requires that 'SecureBytes' conform to 'CopyableBytes'`). An `@available(*, unavailable)` shadow was tried first and rejected: it could shadow only concrete-typed call sites, while generic `D: ContiguousBytes` call sites see just the protocol extension and resolve the available member regardless — the marker constraint covers both. A SwiftLint custom rule cannot see types and would false-positive on public byte access. `CopyableBytes` conformances ship for `Data`, `Array`, `ArraySlice`, `SharedSecret`, `HashDigest`, the `ECDSASignature`s, `SchnorrSignature`, `Schnorr.Nonce`, `MuSig.Nonce`, `MuSig.AggregateSignature`, and `Schnorr.PartialSignature` — every public type whose API already permits byte extraction. Known leftover: PEM/DER decode paths materialize `[UInt8]` key intermediates (`Array(pem.derBytes)`, parsed `privateKey` fields) — a small marginal leak beside the caller-supplied `String`/`Data` representation whose lifetime already spans the copy; revisit only if a `SecureBytes`-native DER path lands. `SecurityConsiderations.md` carries the honest note that Swift wiping is best-effort — the compiler may still spill secrets to registers or the stack.  
**Acceptance**: No `.byteArray`/`.bytes`/`Array(...)` secret-material copy reaches a C call in `Sources/P256K`; `Context.create()` passes the `SecureBytes` pointer directly; `.byteArray` on `SecureBytes` fails to compile; `SecurityConsiderations.md` carries the best-effort note; `swift test` green.

### Upstream doc links track the vendir pin

**Status**: Split out of the MuSig nonce fix into its own PR (2026-10-18) — drafted, then reverted to keep the security diff pure  
**Priority**: Low  
**Notes**: `Sources/P256K` doc comments link `bitcoin-core/secp256k1` headers on `blob/master`; the vendir pin is `v0.7.1` = commit `1a53f4961f337b4d166c25fce72ef0dc88806618` — verified 2026-10-18: the annotated tag dereferences to the `vendir.lock.yml` SHA (`git ls-remote … refs/tags/v0.7.1^{}`), so `blob/v0.7.1` URLs resolve to the vendored tree. The repoint sweeps ~35 URLs across `Sources/P256K` (incl. 2 `.docc` articles) and should land as a dedicated change; a pin bump should re-sweep the same URLs. Optional automation: extend `Scripts/vendir-check.sh` with a link-consistency probe against the locked ref. `SECURITY.md`'s upstream `SECURITY.md` link correctly stays on `master` (a living policy doc, not pinned code).

### API Notes for the `libsecp256k1` C boundary

**Status**: Deferred — researched 2026-11-08 during spec 004's T029 design work; requires `vendir.yml` + `Package.swift` edits outside spec 004's fence, so it belongs to its own spec
**Priority**: Medium — type-safety and memory-safety gains on a deliberately public product; nothing it enables is blocked today
**Notes**: Clang API Notes (`clang/docs/APINotes.md`) are sidecar YAML read by the importer when placed next to a real module map; SwiftPM's auto-generated modulemap lives under `.build/` with no sidecar slot, so delivery means a project-owned include directory. Proven mechanism: `publicHeadersPath: "swift-include"` on the C target, the directory carrying a hand-written `module.modulemap` (`header "../include/secp256k1.h"` lines) plus `<Module>.apinotes`. Ported here that is `Sources/libsecp256k1/swift-include/` via a vendir `ignorePaths` entry — the `Utility.{h,c}` precedent: net-new project-owned files inside the managed tree, not vendored-code patches — plus the manifest `publicHeadersPath`. What it buys: `SwiftImportAs: reference` on the `secp256k1_context_struct` tag imports `secp256k1_context*` as a named class (`SECP256K1Context`/`P256KContext`) instead of `OpaquePointer` — real type safety at the raw boundary and a non-unsafe type under strict memory safety — and `SwiftName` member-maps the API (`secp256k1_context_create` → `.init(flags:)`, `destroy` → `.destroy()`, `randomize` → `.randomize(seed32:)`); upstream's `ARG_NONNULL` macros already import honest nullability. What it cannot buy: **ownership** — `SwiftRetainOp` must name a function returning the same pointer and `secp256k1_context_clone` allocates instead, so `immortal` retain/release is the only honest annotation, the imported class is unmanaged, and a Swift owner (spec-004 T029's managed type) is still required — the proven precedent pairs the imported class with a `struct Context: ~Copyable` whose `deinit { raw.destroy() }` calls the member-mapped destroy. Evaluated and dead: `SwiftImportAs: owned` + `SwiftDestroyOp` (needs a complete type; `secp256k1_context` is incomplete) and `swift_wrapper` (needs a value type). Optional tier worth a spike: synthesize real retain/release in `Utility.c` — a sidecar refcount table keyed on the pointer — so the imported class becomes genuinely ARC-managed and a future interop accessor could return an owning type. `BoundsSafety`/`NoEscape` annotations turn pointer/length pairs into `Span`/`MutableSpan` overloads via `SafeInteropWrappers`, but that needs Swift ≥6.2.3 (the `usr/include/swift/bridging` header in recent toolchains carries macros older releases lack) **and** macOS 26+, below which the importer *silently* emits `UnsafeBufferPointer` overloads instead — defer that tier to a platform-floor bump; the annotation layer itself is import-time metadata with no deployment dependency. Coverage strategy per the precedent: clang-AST-driven codegen (a `generate-apinotes.py`-style script plus a `Codegen` command plugin, byte-identical output required from both) produces a generated sibling file while a curated file carries hand-crafted naming; a context-family-only scope is ~50 handwritten lines. Adopter evidence: essentially one non-LLVM `SwiftImportAs` adopter in GitHub code search (2026-11-08) — a single-precedent technique, so the spec opens with a toolchain spike on the 6.1 floor. Related, same spec or a sibling: `.strictMemorySafety()` on the `P256K` target (forces explicit `unsafe` spelling on the remaining unsafe constructs; toolchain-gated the same way). Interaction with T029: orthogonal — if landed later the interop accessor's return type upgrades `OpaquePointer` → named reference type; the managed owner, deprecation, and accessor shape stand unchanged. Boundaries confirmed against spec 006's `throws` audit (2026-11-16): no key adds or removes `throws` (the `swift_error` convention needs an `NSError **` secp256k1's API lacks), `int` return codes can't be retyped — the `….boolValue` idiom at ~115 call sites stays — and `counted_by` cannot retire wrapper-internal invariant guards (the `sign` funnel's `auxiliaryRand == 32` checks a contract no C header declares: `extraparams.ndata`'s 32-byte bound is conditional on the default nonce function, and the raw `baseAddress` is extracted before the boundary); the precedent file itself keeps `context_create` returns nullable, so that `guard let` stays too.
**Acceptance**: A `Development/Specs/` entry scopes a phased pass (context family first, full boundary optional); a spike confirms `SwiftImportAs` on the minimum toolchain; `import libsecp256k1` presents the context as a named type with member-mapped lifecycle functions; vendir gates stay green with the new `ignorePaths` entry; `swift test` unchanged-green.

---

## Documentation

### Re-evaluate the `Snippets/` directory (SE-0356)

**Status**: Deferred — the duplicate `secp256k1_*`-symbol blocker retired with the `libsecp256k1_zkp` product (spec 003 / ADR 0008); ADR 0003 recorded the original call  
**Priority**: Low — documentation nicety; fenced ` ```swift` blocks in catalog articles already carry examples  
**Notes**: SE-0356 snippet targets auto-link every library product in the package, so the two-C-product collision that motivated ADR 0003 can no longer occur — `P256K` already depends on `libsecp256k1`. Unvalidated: the DocC `@Snippet` pipeline is untested on the pinned toolchain, and snippets build only under `swift build --build-snippets`, so adoption needs a CI leg or they rot unbuilt. Per-snippet dependency scoping is still unshipped upstream — snippets can import only host-package modules (`P256K`, `libsecp256k1`), which suffices.  
**Acceptance**: A spec (`Development/Specs/NNN-*`) decides the shape; a `Snippets/` file compiles under `swift build --build-snippets`, a `@Snippet` directive renders in the P256K DocC archive, and CI gains a snippet-build leg.

### DocC symbol extraction fails under Xcode 27.0

**Status**: Known limitation — pre-existing, cause unconfirmed; unrelated to spec 003  
**Priority**: Low — workaround in place  
**Notes**: DocC archive builds fail at symbol extraction under Xcode 27.0, so the DocC-producing jobs — `apple-builds.yml`'s DocC Validation and `docc-release.yml` — pin Xcode 26.4 by hand (`development-docs.yml` pins the same toolchain, though its plans-checker and Vale work never produces a DocC archive) while `xcframework-release.yml` and Bitrise already run 27.0 — whoever aligns the pins trips this. The 26.4 pins are the documented workaround until the failure is diagnosed.  
**Acceptance**: DocC archives build clean under Xcode 27.0 and the hand-pins drop.

---

## Prioritization Criteria

When promoting an item from backlog to a phase:
1. **Downstream reach** — how many in-scope cohorts need it (RICE)
2. **Spec coverage** — fills a real BIP/NIP/NUT/BOLT gap
3. **Dependency chain** — unblocks other work (WSJF opportunity-enablement)
4. **Effort** — cheap overlaps (SHA-2 tower) before standalone primitives
5. **Scope alignment** — secp256k1-native or Bitcoin-utility; general crypto → swift-openssl

---

## Adding to Backlog

New items should include: **Purpose**, **spec reference** (if any), **dependencies**, **priority signal** (with rationale), and **notes**.
