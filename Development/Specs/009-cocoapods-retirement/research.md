# Research — 009 · Retire CocoaPods distribution

Evidence behind the retirement: (1) upstream's read-only control plane, (2)
this project's live registry state, (3) archive fingerprints including the
`0.24.0` anomaly, (4) deprecation and credential mechanics, (5) migration
precedent, and (6) the repository inventory. External facts were checked on
2026-12-06. No downstream commentary or community-generated summary is used as
authority.

## 1. Upstream control plane

Official CocoaPods announcements:

- [CocoaPods Trunk Read-only Plan](https://blog.cocoapods.org/CocoaPods-Specs-Repo/)
  says Trunk permanently stops accepting new podspecs on 2026-12-02 and that
  keeping the Specs repository/CDN operating is intended to keep existing
  builds working.
- [The future of Xcodeproj](https://blog.cocoapods.org/Future-of-Xcodeproj/),
  dated 2026-12-04, says Trunk has switched to read-only, a few emergency pod
  updates were temporarily allowed but are intended to stop, existing builds
  will not break, and users should move to Swift Package Manager.
- [CocoaPods Support & Maintenance Plans](https://blog.cocoapods.org/CocoaPods-Support-Plans/)
  establishes the maintenance-mode posture and the long-term expectation that
  Specs/CDN infrastructure remains available while GitHub/jsDelivr operate.

The implementation agrees with the announcements. In
`CocoaPods/trunk.cocoapods.org` commit
`6583ef9d9a664a132e74439a96f347bfc1ac6c4c`:

- [`app/controllers/api/pods_controller.rb` lines 14–84](https://github.com/CocoaPods/trunk.cocoapods.org/blob/6583ef9d9a664a132e74439a96f347bfc1ac6c4c/app/controllers/api/pods_controller.rb#L14-L84)
  define the 2026-12-02 12:00 ET cutoff constant, the read-only predicate,
  operator bypasses, and the 403 response for new podspecs.
- The read-only check is called in the new-podspec path at line 176.
- The deprecation endpoint at lines 244–284 and single-version deletion
  endpoint at lines 286–322 do not call that read-only check. Both still call
  the older `verify_pushes_allowed!` operator gate, so their continued
  availability is not guaranteed. Owner add/remove endpoints at lines 324–369
  do not call either gate. The remaining metadata/control surface is narrower
  than publication but still exists “for now”; it is not a routine publication
  channel.

GitHub's repository API reported `CocoaPods/Specs` as `archived=false`,
default branch `master`, `pushed_at=2026-12-04T03:10:34Z`. This is not
evidence that ordinary publication remains open: server-side rejection and
operator/emergency/metadata writes can coexist with an unarchived repository.

## 2. Live registry inventory

`https://trunk.cocoapods.org/api/v1/pods/swift-secp256k1` reports owner
`csjones` / `satoshi@21.dev` and these versions, ending at `0.25.1` created
`2026-11-13 00:21:06 UTC`. The public owner endpoint for `satoshi@21.dev`
currently lists only `swift-secp256k1`; that reduces, but does not eliminate,
the need to check whether sessions or organization token copies are shared
with other automation. For matching rows, the shown SHA-256 is shared by
the published podspec and the currently served release archive. “Local” means
the archive was downloaded and hashed locally because GitHub exposed no digest
for that older asset; “GitHub” means the release metadata exposed the digest.

| Version | Registry creation UTC | Fingerprint evidence | Result |
|---|---:|---|---|
| `0.20.0` | 2025-04-24 22:12:25 | `0743f58ecd3ee69165b74be97fc70a113748cc8b32952654c3b7bf92124de114` (local) | match |
| `0.20.0-prerelease-2` | 2025-04-24 19:42:49 | `d16232638a97f1e18a68ce97dcea1e12c3276bc0ecff37e50e50e44b92bd579b` (local) | match |
| `0.20.0-prerelease-4` | 2025-04-24 21:23:14 | `691a5a579776a0aa94b3693e6140b6e1762ec7c920b6a87c44ba64bb2aed5104` (local) | match |
| `0.20.0-prerelease-5` | 2025-04-24 21:53:54 | `c476b9f5a44afe7b51e9b4d7d6f23d640fec780c1875ce2c21f94c29ed020ef6` (local) | match |
| `0.21.0` | 2025-04-27 23:44:22 | `7c8a0714ffb9141720cb0d5a869748ec39f1c8dcd1a5a4f86d781285d0830290` (local) | match |
| `0.21.1` | 2025-04-29 22:35:41 | `3ca84fda7c1680923119a908fa27429382a65328c0c7a3a76534362344fde0f8` (local) | match |
| `0.22.0` | 2026-03-05 02:37:15 | `2aacd7688522d71976c49d9df8941d92a0eb63d624a60ad7d5258919648327d6` (GitHub) | match |
| `0.23.0` | 2026-03-30 03:33:37 | `835b56cf01498b3484947ff858c576a253ca862ab826dc9efdd2977aa99ca84b` (GitHub) | match |
| `0.23.1` | 2026-04-29 06:06:46 | `51f40cf76229d831a486874ea2dca5a36b03618b718a68dfea2c34e6f23b0bad` (GitHub) | match |
| `0.23.1-prerelease-0` | 2026-04-24 07:51:07 | `a71b7caa2952c556c295a6f917a2769600c366b7cc792ef3967a9a03721032d4` (GitHub) | match |
| `0.23.1-prerelease-1` | 2026-04-28 03:36:23 | `65fbccdbbadd36672773f80bb5a268577d5558fc06b3de52fc78ecb3fb30a85d` (GitHub) | match |
| `0.23.1-prerelease-2` | 2026-04-28 21:21:32 | `7762e1295769f6644cca2be522506942e744a16f06ef2ae21c6d4b11dd0933e3` (GitHub) | match |
| `0.23.1-prerelease-3` | 2026-04-28 23:41:25 | `8ead13df3e440efd08d2862dbd06a1a2963072bd5071c2ee7dc04e6530e4b6dd` (GitHub) | match |
| `0.23.2` | 2026-05-23 07:55:50 | `0084b98982506a85dfbdf4568236c7c95cc77f10c2b8cdc0e567647844c00f77` (GitHub) | match |
| `0.24.0` | 2026-10-20 05:16:46 | registry `5fce64971370cc5f2da118b72300ab836935498e6db7f8c301beef5f29603e72`; archive `bb551ea29ae7ec98948748a05182e75b6ae900a1b7eaef0e36b3d5a365cae151` (GitHub + local) | **mismatch** |
| `0.25.0` | 2026-11-10 22:24:14 | `23d654a171b2e5f3833f76d31cb5a3e9c74e8627e410bda8c2a8ff12b93540b9` (GitHub) | match |
| `0.25.1` | 2026-11-13 00:21:06 | `98ae10faf5655da4240355432add79f5733dc666a162ed06ed0d5f051a48dbaa` (GitHub + local) | match |

Raw Specs and the CocoaPods CDN were compared for `0.24.0` and `0.25.1`; both
surfaces returned the same hashes and no deprecation fields. The CDN
`deprecated_podspecs.txt` had no `swift-secp256k1` entry before the owner
action.

## 3. The `0.24.0` artifact anomaly

The current mismatch is a fact independent of any causal theory:

- published podspec SHA-256:
  `5fce64971370cc5f2da118b72300ab836935498e6db7f8c301beef5f29603e72`
- current release asset digest and locally downloaded archive SHA-256:
  `bb551ea29ae7ec98948748a05182e75b6ae900a1b7eaef0e36b3d5a365cae151`
- local archive size: 17,790,731 bytes

`cocoapods-downloader` commit
`e6851647294166da0b47f2619cc60b761b77f498` verifies HTTP downloads against
`source.sha256` and raises `Verification checksum was incorrect` on mismatch
(`remote_file.rb` lines 135–172). Therefore a fresh, uncached install of
exactly `0.24.0` is expected to fail integrity verification. Cached or already
integrated copies may continue working.

Timeline facts: the release was published `2026-10-19T09:40:55Z`; the registry
version was created `2026-10-20 05:16:46 UTC`; the currently served asset was
created `2026-10-20T06:14:54Z`; workflow run `39231890256` rebuilt and then
failed in `Deploy to Cocoapods` at about `06:16Z`. The workflow at tag
`0.24.0` calculated the hash of the job-local zip rather than the already
published asset and did not make upload re-runs converge. These facts explain
how this failure class arose, but the exact operator sequence is inference and
is not needed for the retirement decision. Later workflow commits already pin
the podspec to the published asset digest and avoid clobbering an existing
asset; they are nevertheless retired with the channel.

## 4. Deprecation semantics

In `cocoapods-trunk` commit
`1e6d8c93241ba09a7e2e2c732caaabee8acde6ed`,
`lib/pod/command/trunk/deprecate.rb` sends an authenticated PATCH to
`pods/<name>/deprecated`. The optional `--in-favor-of` value is passed as
`in_favor_of`; the key is serialized even when nil, so a generic deprecation
still has a non-empty JSON body and the server treats the nil value as no
replacement.

Server-side, the endpoint rejects an `in_favor_of` value unless another pod of
that root name exists. `DeprecateJob` iterates non-deleted versions and writes
one spec commit per version, so the operation is not atomic.
`PodVersion#deprecate!` sets `spec.deprecated = true` or
`spec.deprecated_in_favor_of`, then writes the modified spec; it returns early
when the spec is already deprecated. A partial failure can therefore be
inspected and safely retried. Deprecation does not delete the version or alter
`source.sha256`.

In `CocoaPods/CocoaPods` commit
`a4c819bb1be63f338eacd6b2907a5ba2484fe58f`, installer lines 811–825 print
either `<name> has been deprecated` or `<name> has been deprecated in favor of
<replacement>`. No resolver-side deprecation exclusion was found in the client
code searched; treat “warning only” as strong implementation-backed inference,
not a formal support guarantee.

## 5. Credential and session mechanics

Repository-level GitHub Actions secrets were queried and returned
`{"secrets":[],"total_count":0}`. Organization-level secret metadata returned
HTTP 403 because the available identity lacks organization-admin/actions-secret
permission. Therefore `COCOAPODS_TRUNK_TOKEN` is definitely not a repository
secret, but its exact organization/local/password-manager locations are an
owner-side inventory item.

Upstream session facts:

- `Session::TOKEN_LENGTH` is 32 characters.
- verified sessions last 128 days (`VERIFIED_VALIDITY_LENGTH`);
- `verify!` sets that validity initially;
- authenticated API use calls `prolong!`, extending validity again — including
  the final cleanup request itself;
- the CLI resolves `COCOAPODS_TRUNK_TOKEN` from the environment before the
  netrc entry, so an exported automation token can silently override a
  maintainer-local session;
- session creation is independent of the new-podspec read-only check in the
  server code; where available, `pod trunk register` can create another
  session for the same owner and stores its token in netrc immediately. The
  session becomes useful after the owner clicks the email verification link;
- `DELETE /sessions/all` destroys every owner session except the session whose
  token authorized the request;
- `pod trunk me clean-sessions --all` is the client command for that endpoint
  and documents exactly this exception;
- the cleanup command discards the DELETE response rather than printing
  remaining sessions, and running `pod trunk me` afterward would itself
  prolong the survivor;
- deprecation and single-version deletion remain part of the metadata-control
  surface while upstream's older operator gate allows them; owner add/remove
  operations are not behind either publication gate.

Conclusion: before cleanup the owner must confirm that no other automation
depends on the account-wide sessions or shared token copies. Prefer a
maintainer-local session distinct from the automation token — registering and
verifying a throwaway owner session if needed — so cleanup deletes the
automation-token session as one of the other sessions. Self-service retirement
can then remove every stored token copy, but the final session used for cleanup
receives a fresh 128-day validity window and remains until it expires unused.
That residual upstream-controlled risk is not a reason to keep ordinary
publishing machinery.

## 6. Migration precedent

Precedent is useful for communication shape only; it does not set project
policy.

- Firebase's [CocoaPods deprecation guide](https://firebase.google.com/docs/ios/cocoapods-deprecation)
  tells users existing versions remain available, recommends migration for
  fixes, distinguishes full removal with `pod deintegrate` from other cases,
  and offers manual installation when SPM is not practical.
- Firebase's installation guide says to run `pod deintegrate` and delete the
  generated workspace when migrating a whole project away from CocoaPods.
- PostHog's iOS documentation tells users its newer major version is not on
  CocoaPods, older versions remain installable, and migration can remove only
  the relevant pod from the `Podfile` before running `pod install` when the
  rest of the project still uses CocoaPods.

The project-specific guide should therefore not blindly say every user must
deintegrate. It should present full deintegration as the preferred complete
migration and partial pod removal as the transitional path when other pods
remain.

## 7. Repository inventory

Operational deletion/update targets:

- `Projects/swift-secp256k1.podspec` — the complete Ruby package description
  consumed by CocoaPods; delete.
- `.github/workflows/xcframework-release.yml` lines 149–236 — `Deploy to
  Cocoapods`, including Ruby gem installation, `pod spec lint`, `pod trunk
  push`, Trunk polling, published-spec verification, and
  `COCOAPODS_TRUNK_TOKEN`; delete.
- `.github/workflows/xcframework-release.yml` lines 139–144 — upload comment
  describes the deploy step's digest pinning; update while retaining upload.
- `README.md` lines 53, 88, 102–105 — current-channel references; update.
- `Sources/P256K/P256K.docc/GettingStarted.md` lines 13 and 103–113 — active
  support statement and Podfile instructions; replace with migration guidance.
- `Sources/P256K/P256K.docc/MigratingToP256K.md` lines 188–190 — “Staying on
  CocoaPods”; replace. Line 21's `Podfile` diagnostic mention remains useful.
- `Development/constitution.md` line 209 — lists CocoaPods support as a
  current `Projects/` purpose; remove.
- `Projects/Resources/P256K/Shared.xcconfig` line 130 — technical rationale
  cites the podspec; reword without weakening the prelink explanation.
- `Development/Specs/004-audit-hardening/tasks.md` lines 650–653 — future
  release task still tells maintainers to update a Podfile pin; correct in
  place.
- `SECURITY.md` — no CocoaPods text today, but must explicitly state that
  security fixes ship only through supported non-CocoaPods channels.

Retained manual binary lane:

- `.github/workflows/xcframework-release.yml` lines 1–148 — archive build,
  license packaging, verification, and release-asset upload.
- `bitrise.yml` lines 150–174 — independent XCFramework assembly, verifier
  run, and intermediate-artifact upload; no CocoaPods reference.
- `Scripts/verify-p256k-xcframework.sh` — checks slice count, unsigned slices,
  export allowlists, real consumer builds, macOS tests, and iOS Simulator
  execution.
- `Scripts/XCFrameworkTest/Package.swift` — staged consumer manifest using the
  artifact as a binary target with no source fallback.
- `Tests/XCFrameworkTests/XCFrameworkTests.swift` — real binary-consumer test.

Retained history:

- `CHANGELOG.md` lines 109, 134, and 241 — historical distribution facts.
- ADR 0004 — the XCFramework verification decision remains true for manual
  distribution.
- ADR 0009 — the fixed small-profile binary contract remains true.
- Completed specs and task files except the forward-looking spec-004 line
  named above.

Inert or irrelevant:

- `.gitignore` lines 65–71 are generic commented `Pods/` guidance, not
  operational machinery. Leave them in the first pass because the file already
  carries unrelated dirty local edits; optional later cleanup.
- `docs/*.doccarchive` directories are ignored local generated output;
  `git ls-files 'docs/**'` returns zero tracked files.
- `.github/workflows/docc-release.yml`, `.github/dependabot.yml`, `.spi.yml`,
  `lefthook.yml`, `vendir.yml`, and `Package.swift` contain no CocoaPods
  publishing machinery.

## 8. Local verification already performed during planning

- A temporary SwiftPM consumer depending on
  `.package(url: "https://github.com/21-DOT-DEV/swift-secp256k1", .upToNextMinor(from: "0.25.1"))`
  resolved revision `ba04e9db3567bf345af7334b8e9be5727a73cc42` and completed
  `swift build` successfully in 6.60 seconds.
- The `0.25.1` archive downloaded directly from GitHub hashed to
  `98ae10faf5655da4240355432add79f5733dc666a162ed06ed0d5f051a48dbaa`.
- Its framework binaries are static `ar` archives. Manual-integration docs must
  therefore say to link the framework but not embed it as a dynamic framework.
