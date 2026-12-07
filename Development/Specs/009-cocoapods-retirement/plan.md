---
feature: 009
title: Retire CocoaPods distribution while preserving manual XCFramework releases
phase: null
status: Implemented
updated: 2026-12-06
adrs: [0010]
---

# Retire CocoaPods distribution while preserving manual XCFramework releases

A distribution-channel retirement, not a package redesign. CocoaPods Trunk no
longer accepts ordinary new podspecs, and this project will not use the
temporary emergency exception path: `0.25.1` is the final CocoaPods-published
version, including for security fixes. The podspec and `Deploy to Cocoapods`
workflow step are removed; the manual `P256K.xcframework.zip` asset and its
verification gate remain supported. SwiftPM is primary, manual XCFramework
installation secondary; published versions and project history are preserved.
Tooling/release-governance work, no roadmap phase. Produces [ADR 0010](../../ADRs/0010-cocoapods-distribution-retired.md).
Ordered work: [tasks.md](./tasks.md). Evidence: [research.md](./research.md).

When this change merges, the repository-side retirement is complete, but the
owner-only external shutdown remains outstanding: registry deprecation,
`0.25.1` release-body annotation, session cleanup, and stored-token deletion
(T008–T009 and the unticked owner checks in §5).

## 1. Goal & success criteria

- No operational CocoaPods publishing machinery remains: the podspec is absent,
  no workflow invokes `pod spec lint`/`pod trunk push`, and no automation
  references `COCOAPODS_TRUNK_TOKEN`.
- Current documentation no longer presents CocoaPods as a supported installation
  path. It states that `0.25.1` was the final CocoaPods version, that no further
  fixes will be published there, and links concrete migration instructions.
- A dedicated migration guide covers full CocoaPods removal with `pod deintegrate`
  and partial removal when other dependencies still require CocoaPods, with manual
  XCFramework installation documented as the secondary path.
- The guide explicitly discloses the `0.24.0` integrity failure: its published
  podspec pins SHA-256
  `5fce64971370cc5f2da118b72300ab836935498e6db7f8c301beef5f29603e72`, while the
  currently served archive hashes to
  `bb551ea29ae7ec98948748a05182e75b6ae900a1b7eaef0e36b3d5a365cae151`.
- The XCFramework release lane still builds, verifies, licenses, and uploads
  `P256K.xcframework.zip`; `Scripts/verify-p256k-xcframework.sh` remains an
  always-run artifact gate.
- The maintainer — not repository automation — performs the external end-state
  operations in order: deprecate the pod generically, annotate the `0.25.1`
  release body, clean CocoaPods sessions, and delete stored `COCOAPODS_TRUNK_TOKEN` copies.
- No tags, releases, assets, published podspec versions, changelog entries,
  ADRs, or Git history are deleted or rewritten.

## 2. Scope

**In scope:** deleting `Projects/swift-secp256k1.podspec`; removing the CocoaPods
deployment step from `.github/workflows/xcframework-release.yml` and correcting
comments that assume it; preserving the workflow's build/verify/upload stages;
updating `README.md`, `SECURITY.md`, `Development/constitution.md`, the forward-looking
release task in `Development/Specs/004-audit-hardening/tasks.md`, the technical
comment in `Projects/Resources/P256K/Shared.xcconfig`, and the P256K DocC catalog;
adding `Sources/P256K/P256K.docc/MigratingFromCocoaPods.md`; adding an `[Unreleased]`
changelog entry; producing this plan and ADR 0010; verification of the resulting state.

**Out of scope (with owners):**

- Trunk deprecation, release-body annotation, session cleanup, and secret
  deletion — maintainer/owner actions after the repository migration docs merge.
- Deleting or replacing already published CocoaPods versions — explicitly
  rejected; the maintainer owns any contrary external request.
- Editing the `0.24.0` release asset or otherwise repairing its historical
  checksum mismatch — forbidden by the release-asset immutability boundary and
  unnecessary once migration is the supported path.
- Redesigning `Package.swift` around a remote binary target — SwiftPM source
  distribution remains primary.
- Changing XCFramework platforms, compression, signing, verification, license
  packaging, or release upload behavior.
- Asking CocoaPods staff for bespoke metadata wording or server-side session
  invalidation — optional, not required by the chosen self-service end state.

## 3. Design

**Channel end states.** SwiftPM source distribution is primary. Manual XCFramework
download is secondary and remains a real release artifact, not a compatibility
accident. CocoaPods becomes a legacy read-only artifact set: published metadata may
remain installable while CocoaPods infrastructure operates, but it receives no further
versions or fixes. Exactly `0.24.0` is an exception to fresh-install availability
because its published hash no longer matches the served archive; documentation treats
that as a migration reason rather than a repair target.

**Publishing teardown.** The podspec and deployment step are deleted rather
than disabled. A disabled step would keep the credential contract, operational
vocabulary, and false impression that publication might resume; deletion makes
the end state mechanically visible while Git preserves the old implementation.
The rest of the release lane is intentionally untouched: archive creation,
license packaging, `Scripts/verify-p256k-xcframework.sh`, and upload of
`P256K.xcframework.zip` are independent of CocoaPods.

**Registry metadata.** After the migration documentation merges, the maintainer
runs `pod trunk deprecate swift-secp256k1` as one logical deprecation operation.
Its per-version writes are not atomic; after a partial failure the owner inspects
the registry and retries because upstream skips versions already deprecated. The
result is an in-tool warning without deleted versions or changed artifact hashes.
`deprecated_in_favor_of` is unused: upstream requires another registered CocoaPods
package, so it cannot honestly name Swift Package Manager. If the remaining
operator gate rejects the write, the owner records that external failure; the
repository retirement does not resume publication.

**Credential lifecycle.** `COCOAPODS_TRUNK_TOKEN` is retired, not rotated, because
there is no successor publisher. Repository-level secrets are already empty, but
organization-level storage is unverified and therefore an owner-side check. Before
cleanup, the owner confirms that no other automation depends on the account-wide
sessions or shared token copies. Cleanup should use a maintainer-local session distinct
from the automation token when one is available or can be newly registered and verified;
the CLI's environment variable overrides netrc, so it must not silently select the
automation token. Cleanup then deletes the automation-token session as one of the
other sessions. If the automation token must execute cleanup itself, that token is
the survivor instead. `clean-sessions --all` is strictly the final authenticated
operation: even `pod trunk me` afterward would prolong the survivor. Stored copies —
organization, local netrc, and password manager — are deleted afterward. The survivor
receives a fresh 128-day validity window and can reach the remaining metadata-control
surface until expiry. Discarding every copy is the mitigation; optional staff
invalidation is the only complete removal.

**Trust-boundary shape.** The retirement removes the automated arrow from the
release lane into CocoaPods and replaces it with a short, human-owned shutdown
sequence:

```mermaid
flowchart LR
    subgraph repo["Repository trust zone"]
        lane["xcframework-release.yml<br/>build · verify · upload"]
        podspec["swift-secp256k1.podspec<br/>deleted"]
    end

    subgraph github["GitHub release trust zone"]
        asset["P256K.xcframework.zip<br/>release asset"]
        body["0.25.1 release body<br/>owner-edited notice"]
        secret["GitHub/org token copy<br/>deleted after cleanup"]
    end

    subgraph cocoapods["CocoaPods trust zone"]
        trunk["Trunk API<br/>metadata control"]
        specs["Specs repository + CDN<br/>published podspecs"]
    end

    subgraph maintainer["Maintainer trust zone"]
        owner["owner terminal<br/>maintainer-local final session preferred"]
        localcopy["local/netrc token copies<br/>deleted after cleanup"]
    end

    consumer["consumer project"]

    podspec -. "former input; deleted" .-> lane
    lane -->|"HTTPS: binary asset upload"| asset
    lane -. "retired automated pod trunk push<br/>token authentication removed" .-> trunk
    owner -->|"one-time authenticated PATCH: generic deprecation"| trunk
    trunk -->|"metadata commits: deprecated = true"| specs
    owner -->|"final authenticated DELETE: all other sessions"| trunk
    owner -. "discard GitHub/org copy" .-> secret
    owner -. "discard local copies" .-> localcopy
    owner -->|"text-only migration notice"| body
    asset -->|"HTTPS: verified archive download"| consumer
    body -->|"migration guidance"| consumer
    specs -->|"legacy podspec metadata"| consumer
```

## 4. Implementation steps

Ordered as governance artifacts → machinery removal → migration documentation →
local verification → owner-only external shutdown. Full review slices:
[tasks.md](./tasks.md).

1. Land this plan and ADR 0010.
2. Delete the podspec and deployment step; update comments and governance text
   that still treat CocoaPods publication as current.
3. Add the migration article and update README/DocC/security/changelog surfaces.
4. Verify package build/test, planning checks, documentation generation, manual
   binary verification, migration-removal fixtures, and the operational-machinery
   machine search.
5. After maintainer review and merge, the owner performs the external shutdown
   sequence in the order recorded in §3.

## 5. Verification

- [x] `swift build` and `swift test` pass.
- [x] `swift test --package-path Development/Tools`,
      `swift run --package-path Development/Tools plans --check`, and
      `vale Development/` pass.
- [x] P256K DocC generation with analysis and warnings-as-errors passes,
      including the new migration article.
- [x] A disposable SwiftPM consumer resolves and builds the documented package
      dependency.
- [x] Throwaway Xcode/CocoaPods fixtures validate the migration guide's partial
      and complete removal command paths in isolated temporary projects; menu-driven
      Xcode package-addition steps are validated indirectly through project state
      and builds rather than literal GUI automation.
- [x] `Scripts/verify-p256k-xcframework.sh` passes against a shipped or locally
      rebuilt `P256K.xcframework` for every shipped platform slice.
- [x] Machine search finds no `pod trunk push`, `pod spec lint`, or
      `COCOAPODS_TRUNK_TOKEN` in operational areas (`.github/`, `Projects/`,
      `Scripts/`, `Sources/`, `README.md`, `SECURITY.md`, and root operational files
      including `Package.swift`, `bitrise.yml`, `lefthook.yml`, `vendir*.yml`, and
      `.spi.yml`), and `Projects/swift-secp256k1.podspec` is absent; historical
      references may remain in `CHANGELOG.md`, ADRs, and completed specs.
- [ ] Owner verification after deprecation: Trunk, raw Specs, CDN, and
      `deprecated_podspecs.txt` show the same versions with deprecation metadata
      and no deleted versions, or an operator-gate rejection is recorded as the exception.
- [ ] Owner verification after credential cleanup: pre-cleanup session inventory
      and the successful cleanup exit are recorded; repository/organization/local
      secret stores no longer contain `COCOAPODS_TRUNK_TOKEN`; no post-cleanup
      `pod trunk me` is run because authenticated use would prolong the residual session.
- [ ] Owner verification after release annotation: the `0.25.1` body contains
      the migration notice while tag and asset digests are unchanged.

## 6. Risks and mitigations

- **Fresh installation of exactly `0.24.0` fails integrity verification.**
  Mitigation: disclose exact hashes in the migration guide and direct users to a
  matching newer legacy version only as a temporary bridge; migration remains
  the supported remediation.
- **Deprecation is generic and cannot point to SwiftPM.** Mitigation: pair the
  registry warning with README, DocC, changelog, and release-body migration
  links.
- **The final cleanup session cannot invalidate itself and cleanup renews its
  validity.** Mitigation: prefer a maintainer-local final session so the automation-token
  session is deleted; use the final session last, delete all stored token copies,
  do not use it again, and let it expire. Because the survivor can reach the remaining
  metadata-control surface, optional server-side invalidation is the only complete removal.
- **Users may confuse manual XCFramework installation with CocoaPods binary
  distribution.** Mitigation: document the artifact type, hash verification,
  platform coverage, and static-framework link-but-do-not-embed rule.
- **Documentation search surfaces may lag the repository.** Mitigation: annotate
  the `0.25.1` GitHub release body with a direct migration link rather than
  relying only on regenerated documentation.

## 7. Out of scope (follow-ups)

- Optional server-side invalidation of the final CocoaPods session by upstream
  staff.
- Optional removal of the generic commented CocoaPods block in `.gitignore`
  after the unrelated local `.gitignore` edits are resolved.
- Any future private-specs-repository instructions. They are unsupported consumer
  infrastructure, not a project distribution channel.
- VisionOS or additional-platform XCFramework expansion, independent of this
  retirement.

## 8. Division of labor

Agent-editable repository work is limited to the files named in §2 and runs only
after maintainer approval. External writes are owner-only: deprecation, release-
body editing, secret deletion, and session cleanup. Review slices follow
[tasks.md](./tasks.md); measured evidence and primary-source citations live in
[research.md](./research.md).
