# Tasks — 009 · Retire CocoaPods distribution

Ordered work for [the plan](./plan.md); evidence in
[research.md](./research.md).

Format: `- [ ] TNNN [P?] what lands · files`. One checkbox is one reviewable
change — one commit-shaped unit. `[P]` marks a task with no prerequisites.
Group headers name the review slice, and each closes on a checkpoint stating
what must be true before the next slice starts. The governance artifact set
lands as one coherent document commit even though it exceeds the usual authored
line target; implementation slices stay smaller. External operations are owner
tasks and are never performed by the agent. Tick the box in the same change
that lands the task.

## Governance artifacts

- [x] T001 [P] Land the retirement plan, evidence file, ordered tasks, and
  durable decision record; regenerate the generated planning indexes. The plan
  carries the required trust-boundary Mermaid diagram, records the absolute-
  freeze policy, preserves manual XCFramework distribution, and separates
  agent-editable repository work from owner-only external writes ·
  `Development/Specs/009-cocoapods-retirement/{plan,research,tasks}.md`,
  `Development/ADRs/0010-cocoapods-distribution-retired.md`,
  `Development/Specs/README.md`, `Development/ADRs/README.md`

**Checkpoint:** `swift test --package-path Development/Tools`,
`swift run --package-path Development/Tools plans --check`, and
`vale Development/` accept the new document set; the Mermaid diagram has been
render-reviewed.

## Publishing machinery removal

- [x] T002 Delete the operational publication surface: remove
  `Projects/swift-secp256k1.podspec` and the complete `Deploy to Cocoapods`
  step from `.github/workflows/xcframework-release.yml`; correct the upload
  comment that describes podspec digest pinning. Do not alter release triggers,
  permissions, archive creation, license packaging, artifact verification, or
  release-asset upload · `Projects/swift-secp256k1.podspec`,
  `.github/workflows/xcframework-release.yml`
- [x] T003 Remove stale current-support references from project machinery and
  governance text: reword the podspec parenthetical in the prelink comment,
  drop CocoaPods as a current `Projects/` purpose, and correct spec 004's
  forward-looking Podfile-pin release instruction. Historical entries remain
  unchanged · `Projects/Resources/P256K/Shared.xcconfig`,
  `Development/constitution.md`,
  `Development/Specs/004-audit-hardening/tasks.md`

**Checkpoint:** the workflow still ends in a verified manual release asset;
`Projects/swift-secp256k1.podspec` is absent; operational areas contain no
`pod trunk push`, `pod spec lint`, or `COCOAPODS_TRUNK_TOKEN`.

## Migration communication

- [x] T004 Add the dedicated CocoaPods migration article and catalog wiring.
  It must cover full removal with `pod deintegrate`, partial removal when other
  dependencies still require CocoaPods, SwiftPM as the primary target, manual
  XCFramework installation as the secondary target, archive-hash verification,
  static-framework link-but-do-not-embed integration, and the exact `0.24.0`
  checksum-mismatch warning ·
  `Sources/P256K/P256K.docc/MigratingFromCocoaPods.md`,
  `Sources/P256K/P256K.docc/P256K.md`
- [x] T005 Update current user/security/release surfaces: README installation
  and binary-artifact prose, GettingStarted's installation alternatives,
  MigratingToP256K's CocoaPods section, SECURITY.md's supported-fix channel,
  and the `[Unreleased]` changelog entry. Historical changelog entries stay
  verbatim · `README.md`,
  `Sources/P256K/P256K.docc/GettingStarted.md`,
  `Sources/P256K/P256K.docc/MigratingToP256K.md`, `SECURITY.md`,
  `CHANGELOG.md`

**Checkpoint:** no current documentation presents CocoaPods as a supported way
to obtain new versions; every legacy mention either is historical or points to
migration guidance; the `0.24.0` warning names both exact hashes.

## Repository verification

- [x] T006 Run repository verification: `swift build`; `swift test`;
  `swift test --package-path Development/Tools`;
  `swift run --package-path Development/Tools plans --check`;
  `vale Development/`; P256K DocC generation with analysis and
  warnings-as-errors; a disposable SwiftPM consumer build; migration-guide
  fixture validation for both CocoaPods-removal command paths where tooling
  permits; and the operational-machinery machine search from plan §5 · repository-wide
- [x] T007 Prove the retained manual binary lane: run
  `Scripts/verify-p256k-xcframework.sh` against the downloaded current artifact
  or a locally rebuilt artifact for all seven shipped platform slices, and
  confirm the release workflow still contains the build/license/verify/upload
  stages after the deployment teardown · `Scripts/verify-p256k-xcframework.sh`,
  `Scripts/XCFrameworkTest/Package.swift`, `Tests/XCFrameworkTests/`,
  `.github/workflows/xcframework-release.yml`

**Checkpoint:** every repository-side box in plan §5 is ticked or any exception
is named near the top of the plan before merge.

## Owner-only external shutdown

- [ ] T008 **Owner action** after the migration documentation merges: run
  `pod trunk deprecate swift-secp256k1`. The per-version writes are not
  atomic, so if the command fails midway inspect the registry and retry;
  upstream skips versions already deprecated. If upstream's remaining operator
  gate rejects the write, record that external failure and continue the
  retirement; do not attempt publication. When the write succeeds, verify
  after CDN propagation that Trunk, raw Specs, CDN, and
  `deprecated_podspecs.txt` show deprecation without deleting versions. Edit
  only the `0.25.1` GitHub release body with the final-CocoaPods notice and
  migration link — use the GitHub-hosted
  article URL if the generated documentation site cannot serve the new
  article until the next release · external systems: CocoaPods Trunk,
  CocoaPods Specs/CDN, GitHub release metadata
- [ ] T009 **Owner action** for credential retirement after T008:
  confirm no other automation depends on the account-wide sessions or shared
  token copies. Prefer a maintainer-local final session distinct from the
  automation token — registering and verifying a throwaway owner session if
  needed — and unset or consciously account for `COCOAPODS_TRUNK_TOKEN` in
  the environment because it overrides the netrc session. Run `pod trunk me`
  before cleanup to inventory sessions, then run
  `pod trunk me clean-sessions --all` as the
  final authenticated operation. Do not run `pod trunk me` afterward because
  authenticated use prolongs the survivor. Delete every stored token copy —
  repository/organization secrets, local netrc, and password-manager copies —
  and record that the executing session receives a fresh 128-day validity
  window and remains until expiry · external systems: CocoaPods sessions,
  GitHub organization secrets, maintainer secret stores

**Checkpoint:** registry metadata is deprecated but not deleted — or an
upstream rejection is recorded — the `0.25.1` assets and digests are unchanged,
no stored token copy is known to remain, no authenticated post-cleanup check
has prolonged the survivor, and the residual-session limitation is recorded in
the merge/release notes.
