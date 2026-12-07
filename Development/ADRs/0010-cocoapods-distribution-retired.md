---
adr: 0010
title: CocoaPods distribution is retired; manual XCFramework releases remain supported
status: Accepted
date: 2026-12-06
supersedes: []
superseded_by: null
---

# 0010 — CocoaPods distribution is retired; manual XCFramework releases remain supported

## Context

CocoaPods Trunk stopped accepting ordinary new podspecs on 2026-12-02, with
only temporary operator-controlled emergency exceptions. This project had been
publishing a binary-only podspec since `0.20.0`; `0.25.1`, published on
2026-11-13, is therefore the last version present in the registry. Keeping
CocoaPods machinery would preserve a credential, a release step, and a support
promise that can no longer produce routine updates. At the same time, the
`P256K.xcframework.zip` artifact is independently useful: the release pipeline
already builds it, verifies it as shipped, packages its licenses, and uploads
it to GitHub releases. One historical artifact is defective for fresh CocoaPods
installation: the `0.24.0` podspec pins a SHA-256 that does not match the
currently served archive. Editing that release asset is forbidden, and the
read-only registry offers no ordinary corrective publication path.

## Decision

CocoaPods distribution and support end absolutely at `0.25.1`. No future
versions are published there, including security fixes; consumers must migrate
to receive fixes. Swift Package Manager is the primary supported installation
path, and the manually downloadable `P256K.xcframework.zip` remains the
secondary supported binary path. The repository deletes its podspec and
CocoaPods deployment automation but retains the XCFramework build,
verification, license packaging, and release-upload machinery.

The maintainer marks every published version deprecated with the generic
`pod trunk deprecate swift-secp256k1` command after migration documentation
is merged. The command's per-version writes are not atomic; a partial failure
is inspected and retried, relying on upstream's skip of versions already
deprecated. If upstream's remaining operator gate rejects the write, the
rejection is recorded as an external exception rather than a reason to resume
publication. `deprecated_in_favor_of` is deliberately unused because upstream
requires it to name another CocoaPods package, which Swift Package Manager is
not. Existing published versions, release assets, tags, changelog entries, and
project history are preserved. The `0.24.0` checksum mismatch is documented,
not repaired.

The upload credential is retired rather than rotated. Before cleanup, the
maintainer confirms that no other automation depends on the account-wide
sessions or shared token copies. Cleanup prefers a maintainer-local session
distinct from the automation token — a newly verified owner session if needed —
so cleanup deletes the automation-token session too. The CLI's
`COCOAPODS_TRUNK_TOKEN` environment variable overrides netrc and must not
silently select the automation token. After the deprecation write, the
maintainer runs `pod trunk me clean-sessions --all` as the final authenticated
Trunk operation and then removes every stored token copy, including
organization, netrc, and password-manager copies. No post-cleanup
`pod trunk me` is run: authenticated use prolongs the survivor. If the
automation token must execute cleanup itself, that token is the survivor.
Because the surviving session receives a fresh 128-day validity window and can
reach the remaining metadata-control surface until expiry, optional server-side
invalidation by CocoaPods staff remains the only complete removal but is not
required for this decision.

## Alternatives considered and rejected

- **Case-by-case emergency publication**: preserves a rescue path but keeps the
  credential, process, and ambiguous support expectation alive for a channel
  whose ordinary publication is closed.
- **A public critical-fix commitment through CocoaPods**: strongest continuity
  for legacy consumers, but incompatible with complete retirement and dependent
  on upstream exceptions that are explicitly temporary.
- **Leaving registry metadata untouched**: avoids one final authenticated write,
  but users continuing to resolve the pod receive no in-tool warning.
- **Using `deprecated_in_favor_of`**: rejected because it cannot truthfully
  name Swift Package Manager; inventing or abusing a CocoaPods package name
  would be worse than a generic warning.
- **Deleting published versions or release assets**: destroys reproducibility
  and history without improving migration; rejected outright.
- **Keeping the token through a transition period**: convenient for rollback,
  but there is no supported rollback after the absolute-freeze decision.
- **Redesigning SwiftPM around a remote binary target**: unnecessary; source
  distribution is primary and the manual artifact is already independently
  verified.

## Consequences

Consumers on CocoaPods can generally continue resolving already-published
versions while CocoaPods infrastructure operates, but they receive no further
updates or security fixes and must migrate. Fresh uncached installation of
exactly `0.24.0` is expected to fail integrity verification; documentation must
say so plainly. Deprecation warns inside CocoaPods tooling but cannot link
directly to SwiftPM, so repository documentation and the `0.25.1` release body
carry the migration path.

Release engineering becomes smaller and clearer: no Ruby/CocoaPods install, no
Trunk credential in CI, no registry polling, and no published-spec hash gate.
The manual XCFramework contract becomes more important, not less: every release
must continue through the shipped-artifact verifier, and migration docs must
explain hash verification and static-framework linkage. One CocoaPods session
necessarily survives self-service cleanup with a fresh 128-day validity window;
until expiry it can reach metadata operations still exposed by Trunk. That
residual risk is mitigated by preferring a maintainer-local survivor, deleting
every stored copy, and never using the survivor again. It is accepted because
complete invalidation is outside project control under the chosen no-upstream-
coordination approach.
