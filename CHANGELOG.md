# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

- **Breaking**: the default multiplication table profile is now small (`ECMULT_WINDOW_SIZE=8`, 2 KiB signing table) — binaries shrink by roughly 1 MiB at a cost of about 6–11% slower signing and verification. A desktop-size profile is available as the `performanceTables` package trait — window 15 with the largest pregenerated signing table, close to but not identical with the previous accidental layout, which is dropped.
- **Added**: `performanceTables` and `liteTables` package traits — opt-in lookup-table profiles trading binary size against operation speed (`traits: [.defaults, "performanceTables"]`). When both are enabled, `liteTables` wins by documented precedence.

<!-- each breaking change lands with its replacement named here; tag cut after the last breaking change, never between -->

## [0.25.1] - 2026-11-12

### Fixed

- `P256K.MuSig.PublicKey.add(_:format:)` no longer terminates the process on `format: .uncompressed` — the method fed the caller's *output* format length into `secp256k1_ec_pubkey_parse` as `inputlen` while parsing the key's *stored* serialization (33-byte compressed on every cache-carrying key), so the parse rejected a valid key and the reachable rejection was misclassified as unreachable, escaping through `P256K.invariantFailure`'s `fatalError` in 0.25.0 (earlier releases threw `secp256k1Error.underlyingCryptoError` for the same call — uncompressed tweak output had never worked). The reparse is deleted outright — `secp256k1_musig_pubkey_ec_tweak_add` writes the tweaked key purely from the key-aggregation cache, so the parse's result was never consumed; it existed only to fail. `format` now sizes the output buffer only, and a `.uncompressed`-stored tweaked key chains correctly under the default format. Reported as GHSA-7g3x-fj89-693j by Gleb Lizunov (@hokvo)

## [0.25.0] - 2026-11-08

### Migrating from 0.24.x

- **Breaking**: `P256K.Recovery.PublicKey.init(_:signature:format:)` (both `Data` and `Digest` overloads) now `throws` — `secp256k1Error.underlyingCryptoError` when `secp256k1_ecdsa_recover` rejects the signature — where a failed recovery previously reached `fatalError` and terminated the process
- **Breaking**: `P256K.Signing.XonlyKey.init(dataRepresentation:keyParity:)`, `P256K.Schnorr.XonlyKey.init(dataRepresentation:keyParity:)`, and `P256K.MuSig.XonlyKey.init(dataRepresentation:keyParity:)` now `throws` — the coordinate is validated with `secp256k1_xonly_pubkey_parse` at construction (length **and** curve-point membership), so a malformed x-only key is no longer representable: wrong byte counts throw `secp256k1Error.incorrectKeySize` and an X coordinate with no curve point throws `secp256k1Error.underlyingCryptoError`. Downstream APIs lean on the invariant instead — `init(xonlyKey:)` on all three public-key types remains non-throwing
- **Breaking**: `P256K.Signing.ECDSASignature.dataRepresentation` now stores the canonical 64-byte `r || s` big-endian wire form — identical to `compactRepresentation` — instead of the platform-dependent opaque layout of the `secp256k1_ecdsa_signature` C struct. `init(dataRepresentation:)` validates through `secp256k1_ecdsa_signature_parse_compact` before storing: a wrong byte count throws `secp256k1Error.incorrectParameterSize`; `r`/`s` scalars at or above the curve order throw `secp256k1Error.underlyingCryptoError`. **Do not reload `dataRepresentation` bytes persisted by ≤0.24.0**: they are a different format — old bytes may still parse but decode as a different `(r, s)` pair, so verification would fail or the initializer would throw. The migration path is `compactRepresentation` (already canonical under ≤0.24.0) re-supplied through `init(dataRepresentation:)`
- **Breaking**: `P256K.Recovery.ECDSASignature.dataRepresentation` is now `private(set)` (it can no longer be mutated after initialization) and stores the canonical 65-byte `r || s || recoveryId` wire form — big-endian `r || s` plus one recovery-ID byte, i.e. what `secp256k1_ecdsa_recoverable_signature_serialize_compact` produces — instead of the platform-dependent opaque layout of the `secp256k1_ecdsa_recoverable_signature` C struct (a limb-order memory dump on 64-bit platforms). Both initializers (`init(dataRepresentation:)` and `init(compactRepresentation:recoveryId:)`) now validate through `secp256k1_ecdsa_recoverable_signature_parse_compact` before storing: wrong byte counts throw `secp256k1Error.incorrectParameterSize`; a recovery ID outside `0...3` or `r`/`s` scalars at or above the curve order throw `secp256k1Error.underlyingCryptoError`. **Do not reload `dataRepresentation` bytes persisted by ≤0.24.0**: they are a different format — old bytes may still parse but decode as a different `(r, s)` pair, so recovery would return the wrong public key or throw. The migration path is `compactRepresentation` (already canonical under ≤0.24.0) re-supplied through `init(compactRepresentation:recoveryId:)`
- **Breaking**: `P256K.Schnorr.PartialSignature` is now a self-describing envelope — `private(set) dataRepresentation` stores the canonical 32-byte wire form produced by `secp256k1_musig_partial_sig_serialize` (previously the 36-byte opaque `secp256k1_musig_partial_sig` struct, 32 wire bytes followed by 4 unused bytes), alongside new `publicKey` and `nonce` members carrying the signer's `P256K.Schnorr.PublicKey` and `P256K.Schnorr.Nonce` — the public material exchanged in BIP-327 rounds 0–1. `init(dataRepresentation:publicKey:nonce:)` replaces `init(dataRepresentation:)` and validates the signature through `secp256k1_musig_partial_sig_parse` before storing: a wrong byte count throws `secp256k1Error.incorrectParameterSize`, an out-of-range scalar throws `secp256k1Error.underlyingCryptoError`. No opaque `secp256k1_musig_session` state is carried — it is rebuilt from the declared (aggregate nonce, message, key-aggregation cache) triple at each use site. **Do not reload `dataRepresentation` bytes persisted by ≤0.24.0** — they include the trailing padding and are rejected
- **Breaking**: `HashDigest.init(_:)` — also reachable via the `SHA256Digest` typealias — now `throws`: anything other than exactly 32 bytes throws `secp256k1Error.incorrectParameterSize`, where previously fewer than 32 bytes trapped on out-of-range slicing and more than 32 silently kept only the first 32. `SHA256.hash`/`taggedHash` produce their digest through an internal validated initializer instead
- **Breaking**: `HashDigest.byteCount` no longer has a public setter — the setter existed only to `fatalError`, so the property is now get-only, matching the `Digest` protocol's requirement
- **Breaking**: The `ContiguousBytes.bytes` convenience accessor is renamed `byteArray` and gated on the new public `CopyableBytes` marker protocol. The rename removes a collision with Foundation's `Data.bytes` (`RawSpan`) on newer SDKs, where `Data`'s own member shadows any extension; the gate keeps the accessor from materializing a never-zeroed `[UInt8]` copy of secret storage (`SecureBytes`, which backs `SharedSecret` and the MuSig `SecureNonce`, is internal and deliberately non-conforming). Reading `.byteArray` on a non-conforming type fails to compile with "requires that … conform to 'CopyableBytes'"; `.bytes` remains as a `@available(deprecated, renamed: "byteArray")` alias on conforming types. Conformances ship for `Data`, `Array`, `ArraySlice`, `SharedSecret`, `HashDigest`, `P256K.Signing.ECDSASignature`, `P256K.Recovery.ECDSASignature`, `P256K.Schnorr.SchnorrSignature`, `P256K.Schnorr.Nonce`, `P256K.MuSig.Nonce`, `P256K.MuSig.AggregateSignature`, and `P256K.Schnorr.PartialSignature` — every public non-secret `ContiguousBytes` type in the package. Other conformers — consumer-defined types, `String.UTF8View`, `DispatchData`, CryptoKit types — lose the member; the migration is `withUnsafeBytes { Array($0) }` at the call site, or `extension MyType: CopyableBytes` to restore it
- **Breaking**: `P256K.Schnorr.PrivateKey.signature(message:auxiliaryRand:strict:)` is replaced by named-intent methods — `signature(message:)` and `signature(message:auxiliaryRand:)` require an exactly-32-byte message and throw `secp256k1Error.incorrectParameterSize` otherwise; `signature(customMessage:)` and `signature(customMessage:auxiliaryRand:)` sign arbitrary-length messages (upstream's `secp256k1_schnorrsig_sign_custom`). The `inout` message array, the `UnsafeMutableRawPointer?` aux pointer, and the `strict` flag are gone; `nil` aux — silent deterministic nonce derivation — is unexpressible, and a zeroed 32-byte container reproduces the all-zero-aux semantics explicitly. `signature(for:auxiliaryRand:)` is retyped from `[UInt8]` to `some ContiguousBytes` — existing `[UInt8]` call sites compile unchanged, and the aux bytes are now borrowed for the C call instead of copied into un-zeroed heap storage
- **Breaking**: `P256K.Schnorr.XonlyKey.isValid(_:for:)` is retyped from `inout [UInt8]` to `some ContiguousBytes` — the method never mutated the buffer, so the inout requirement is gone. Call sites passing `&array` drop the `&` and compile unchanged, as do `[UInt8]` and `Data` arguments; `ArraySlice` and other `ContiguousBytes` conformers are now accepted. `isValidSignature(_:for:)` keeps its `Digest` signature — it verifies the digest's bytes at natural length through the same method and no longer copies them into a mutable array first
- **Breaking**: `P256K.MuSig.XonlyKey.isValid(_:for:)` is retyped from `inout [UInt8]` to `some ContiguousBytes`, mirroring the Schnorr verifier — the method never mutated the buffer, so the inout requirement is gone. Call sites passing `&array` drop the `&` and compile unchanged, as do `[UInt8]` and `Data` arguments; `ArraySlice` and other `ContiguousBytes` conformers are now accepted. `isValidSignature(_:for:)` keeps its `Digest` signature — it verifies the digest's bytes at natural length through the same method (the `msg32` reduction is dropped; see the message-length entries below) and no longer copies them into a mutable array first
- **Breaking**: `P256K.Schnorr.PrivateKey.partialSignature(for:…)` and both `P256K.MuSig.Nonce.generate(…msg32:…)` overloads now require an exactly-32-byte message — `secp256k1Error.incorrectParameterSize` otherwise — where a non-32-byte input was previously SEC1-normalized (left-padded or truncated to its leftmost 32 bytes) and silently committed the signing session to the wrong message. Both parameters are retyped: `partialSignature`'s `for:` input is now `some ContiguousBytes` (parameter `message`, previously `D: Digest`) and `msg32:` is now `(any ContiguousBytes)?` — `[UInt8]` and `Digest` arguments compile unchanged, and `nil` still means "message not yet known" (the existential spelling is required — `(some ContiguousBytes)?` cannot accept a `nil` literal). Hash arbitrary-length application messages to 32 bytes first — variable-length BIP-327 messages are unsupported by libsecp256k1's fixed-`msg32` API. The consumed `secureNonce` is destroyed on every `partialSignature` exit including the new throw — a rejected message requires regenerating the nonce pair; likewise `SessionSecretRand` on `Nonce.generate`, so a rejected `msg32`/`extraInput32` requires fresh session randomness
- **Breaking**: `P256K.MuSig.XonlyKey.isValidSignature(_:for:)` no longer reduces the digest to a 32-byte `msg32` — it verifies the digest's bytes at their natural length through `secp256k1_schnorrsig_verify`'s arbitrary-length message API, matching `P256K.Schnorr.XonlyKey.isValidSignature(_:for:)`. A signature that previously verified against a non-32-byte digest's truncated form now fails closed — pass the exact 32-byte message the signing session bound
- **Breaking**: `P256K.MuSig.aggregate(_:)` no longer sorts the input keys internally — it now preserves the caller's key order, matching BIP-327's ordered `KeyAgg` where the second distinct key takes coefficient `1`, so different orderings of the same key multiset generally produce different aggregates. Consumers relying on the previous order-independent behavior must sort explicitly first: `P256K.MuSig.aggregate(P256K.MuSig.sortedPublicKeys(pubkeys))` reproduces the ≤0.24.0 result exactly
- **Breaking**: `P256K.MuSig.PublicKey.isValidSignature(_:publicKey:nonce:for:)` is replaced by `isValidSignature(_:for:publicNonceAggregate:) throws -> Bool` — the `publicKey:`/`nonce:` parameters are gone because the `PartialSignature` envelope carries them, and the `for:` parameter (previously `D: Digest`, documented "not consulted") is retyped to `some ContiguousBytes` and is now consulted: the method rebuilds the signing session via `secp256k1_musig_nonce_process` from the required `publicNonceAggregate:` (the `P256K.MuSig.Nonce` already held from the signing round), the 32-byte message, and the aggregate key's aggregation cache — upstream's documented verifier flow — then calls `secp256k1_musig_partial_sig_verify` with the envelope's bundled identity. Verification is also gated on membership, matching BIP-327's `PartialSigVerify` where the signer is selected by index from the participant list the aggregate key retains internally: a partial signature bundled with a key that is not a session participant returns `false` regardless of its algebra — upstream's `keyaggcoef` assigns a coefficient to any public key, so a stranger can craft one that verifies — as does a partial produced over a different message or a different session's aggregate nonce. One limit is inherent and documented: a single partial cannot prove its bundled nonce contributed to `publicNonceAggregate` (membership is unrecoverable from a point sum), so a participant partial signed under the declared session with an unpublished nonce pair still verifies `true` — `aggregateSignatures` closes that gap by re-aggregating the bundled nonce set, and a `true` here followed by a throw there identifies exactly that shape of disruptive signer. The new `throws` reports the one malformed-input case truthfully: a non-32-byte `for:` input throws `secp256k1Error.incorrectParameterSize` like the package's other fixed-`msg32` inputs (write `(try? …) ?? false` to recover Bool-only semantics)
- **Breaking**: `P256K.MuSig.aggregateSignatures(_:)` is replaced by `aggregateSignatures(_:for:publicNonceAggregate:xonlyKeyAggregate:)`, with a `publicKeyAggregate:` convenience overload mirroring `partialSignature`'s pair — the caller re-declares the signing session's three inputs (the 32-byte message, the aggregated public nonce, and the key aggregate carrying its aggregation cache), the method rebuilds the session via `secp256k1_musig_nonce_process`, and every partial signature is verified against it with its bundled signer key and public nonce before aggregation — BIP-327's "Identifying Disruptive Signers". The submitted signer identities must equal the session's participant list as a multiset (duplicate keys in `P256K.MuSig.aggregate(_:)` are legal and keep their own slots): a wrong contribution count throws `secp256k1Error.incorrectParameterSize`, while a foreign identity, an over-contributing duplicate, or a contribution that fails verification throws the new `secp256k1Error.invalidMuSigContribution(index:)` naming its position — signatures produced over a different message, nonce set, or key aggregate, previously aggregated silently under the first signature's session, are now rejected with attribution. The bundled public nonces are additionally re-aggregated and required to equal `publicNonceAggregate` — `partial_sig_verify` cannot prove the nonce it is handed was contributed, so a participant partial signed under the declared session with an unpublished nonce pair (or the same partial resubmitted under a duplicated participant key) previously passed verification and corrupted the aggregate into the verify-after-aggregate failure channel; the nonce-set mismatch now throws `secp256k1Error.underlyingCryptoError` without an index, a set-level property the coordinator can attribute offline against its round-1 nonce records. The produced 64-byte aggregate is verified via `secp256k1_schnorrsig_verify` before returning (see Changed), so a `partial_sig_agg` failure or a `partial_sig_parse` failure on construction-validated bytes is unreachable and reports through `P256K.invariantFailure` instead of throwing
- **Breaking**: `P256K.Schnorr.PrivateKey.partialSignature(for:pubnonce:…)` now validates the `pubnonce:` parameter — previously documented "not consulted", it is byte-compared against the companion public nonce `SecureNonce` retains from its `Nonce.generate` pair and throws `secp256k1Error.underlyingCryptoError` on mismatch before the nonce reaches upstream, so a caller's nonce-bookkeeping error surfaces at the signer where it is provable instead of as an unattributed session failure downstream. Signing is also gated on session membership — BIP-327's `Sign` raises for a signer key outside the participant list, while upstream's `keyaggcoef` would produce a partial that verifies yet can never aggregate — so a signing key absent from the aggregate's retained participant list throws `secp256k1Error.underlyingCryptoError` before signing begins
- **Breaking**: The opaque `secp256k1_musig_keyagg_cache` blob no longer crosses the public API — upstream ships no serialization for it and does not guarantee its layout across versions. The `cache:` parameter is removed from `P256K.Schnorr.XonlyKey.init(dataRepresentation:keyParity:cache:)`, `P256K.MuSig.XonlyKey.init(dataRepresentation:keyParity:cache:)`, and `P256K.MuSig.PublicKey.init(dataRepresentation:format:cache:)`, becoming `init(dataRepresentation:keyParity:)` and `init(dataRepresentation:format:)` respectively, and the public `cache` accessors on both x-only types are removed; `P256K.MuSig.PublicKey.init(xonlyKey:)` keeps restoring session state in-process. A key rebuilt from serialized bytes is **verification-only** — partial signing and MuSig tweaks throw `secp256k1Error.underlyingCryptoError` — so consumers who persisted cache bytes to resume a signing session now keep the participant public keys and re-run `P256K.MuSig.aggregate(_:)` (re-applying any tweaks), the deterministic path upstream designed
- **Breaking**: `keyParity:` retypes `Int32 → Bool` on all three x-only initializers — `P256K.Signing.XonlyKey.init(dataRepresentation:keyParity:)`, `P256K.Schnorr.XonlyKey.init(dataRepresentation:keyParity:)`, and `P256K.MuSig.XonlyKey.init(dataRepresentation:keyParity:)` — now `keyParity: Bool = false`, where `false` is the canonical BIP-340 even-Y lift (parity cannot be recovered from the X coordinate alone, so the default is the honest value when it was never persisted). Callers passing `0`/`1` switch to `false`/`true`; the type now matches the `parity` accessor, so `keyParity: key.parity` round-trips without a `? 1 : 0` conversion
- **Deprecated**: `P256K.Signing.XonlyKey.bytes`, `P256K.Schnorr.XonlyKey.bytes`, and `P256K.MuSig.XonlyKey.bytes` are renamed `dataRepresentation` — now returning `Data` instead of `[UInt8]`, matching the library-wide `dataRepresentation` convention. The old names remain as `@available(*, deprecated, renamed:)` forwarders until 1.0; applying the rename fix-it leaves a `Data` where `[UInt8]` was consumed, so sites feeding a concrete-`[UInt8]` parameter (e.g. `add(_:)`) wrap the result with `Array(...)` — `Data`-native handling (`.count`, `==`, `contains`) needs no adaptation
- **Deprecated**: `P256K.Recovery.ECDSASignature.normalize` is renamed `signature` — it calls `secp256k1_ecdsa_recoverable_signature_convert`, which produces the standard non-recoverable form and never performs the lower-S normalization the old name implied (`secp256k1_ecdsa_signature_normalize` remains a separate call when lower-S form is required). `normalize` remains as a `renamed:` forwarding alias until 1.0
- **Deprecated**: `P256K.Context.create()` — every returned `OpaquePointer` carried an unenforced `secp256k1_context_destroy` pairing, so independently created contexts leaked unless callers honored the contract in prose. The managed `P256K.Context()` value owns its context — same create → callbacks → randomize sequence — and destroys it on release, with `withUnsafeContextPointer(_:)` as the scoped raw-pointer interop path; `create()` keeps working until 1.0 for callers that destroy what they create, and the shared `rawRepresentation` global is unchanged (process-lifetime by design)

### Added

- `P256K.setInvariantViolationHandler(_:)` — installs (or clears, with `nil`) an optional `(@Sendable (String) -> Void)` reporter invoked when the library detects a state the libsecp256k1 API contract makes unreachable (e.g. `secp256k1_ecdsa_sign` failing on an already-validated key, which can only indicate memory corruption or a defect in this library). The handler is for observability only — logging, metrics, crash artifacts — and the process still terminates via `fatalError` after it returns, following libsodium's `sodium_set_misuse_handler` model where proven-impossible states fail-stop rather than continue with undefined cryptographic state. Installs are serialized under an internal lock and may happen at any time; the handler is invoked at most once per process, and a concurrent violation on another thread waits for the first report to complete before the process terminates (the dispatching thread holds the lock through the handler and `fatalError`, matching libsodium's `sodium_crit` behavior). Contexts created by `P256K.Context()` or `P256K.Context.create()` also route libsecp256k1's own illegal-argument (`ARG_CHECK`) and internal-error callbacks through the same reporter, so those are observed identically rather than aborting anonymously to stderr
- `P256K.Schnorr.PrivateKey.signature(message:)` and `signature(message:auxiliaryRand:)` — Schnorr signing over an exactly-32-byte message (throws `secp256k1Error.incorrectParameterSize` otherwise), with fresh or caller-supplied auxiliary randomness — plus `signature(customMessage:)` and `signature(customMessage:auxiliaryRand:)` for arbitrary-length messages, completing the {digest, 32-byte, arbitrary} × {fresh, caller-supplied} randomness matrix so no signing intent requires caller-generated randomness
- `P256K.MuSig.sortedPublicKeys(_:)` — sorts signer public keys into the canonical lexicographic order `secp256k1_ec_pubkey_sort` produces (the same ordering BIP-390 `musig()` descriptors use), so callers can opt into order-independent aggregation: `aggregate(sortedPublicKeys(keys))` yields the same aggregate for every assembly order of the same key multiset. Each returned key keeps its stored serialization format — sorting compares the parsed points, not the wire forms
- `secp256k1Error.invalidMuSigContribution(index: Int)` — thrown by `P256K.MuSig.aggregateSignatures` to name the submission position of a partial signature whose bundled signer is not a session participant, over-contributes a duplicate participant key, or fails `secp256k1_musig_partial_sig_verify` against the rebuilt session — BIP-327's "output the index of exactly one malicious signer"; `catch` it and read `partialSignatures[index].publicKey` to identify the culprit. **Source-breaking**: a new case on the public `secp256k1Error` enum breaks consumer `switch`es that were exhaustive
- `secp256k1Error` now declares explicit `Equatable` and `Hashable` conformances — previously implicit on a payload-free enum, they are declared so the associated value on `invalidMuSigContribution(index:)` does not silently drop them
- `P256K.Context.init()` — creates an independently owned, pre-randomized `secp256k1_context` behind a `Sendable` value type: the same `secp256k1_context_create` → illegal/error callbacks → `secp256k1_context_randomize` sequence `create()` performs, with `secp256k1_context_destroy` called from the owning storage's `deinit` so the pairing is enforced rather than documented. `P256K.Context.withUnsafeContextPointer(_:)` borrows the raw `OpaquePointer` for direct `libsecp256k1` interop — the rust-secp256k1 `ctx()` equivalent — scoped so the pointer's validity is tied to the owner by convention (a `withUnsafe*`-style borrow rather than a freely storable property)
- Two DocC how-to guides — *Signing Fixed-Size Messages with Schnorr* (the exactly-32-byte `signature(message:)` flow Nostr-style event signing and Taproot sighashes share) and *Deriving Keys from a Shared Secret* (ECDH → HKDF composition in the NIP-44 v2 shape) — each exercised by a compile-and-run test so the recipes cannot drift from the API

### Changed

- `Digest` parameters feeding fixed 32-byte upstream `msg32` reads are now normalized per SEC1 §4.1.3 instead of rejected or read out of bounds — a digest longer than 32 bytes contributes its leftmost 32 bytes and a shorter digest contributes its integer value (left-padded with zeros). Applies to `P256K.Signing.PrivateKey.signature(for:)` and `isValidSignature(_:for:)`, `P256K.Recovery.PrivateKey.signature(for:)` and `Recovery.PublicKey.init(_:signature:format:)` — matching how Go `crypto/ecdsa`, OpenSSL, and FIPS 186-5 treat the message representative. `isValidSignature(_:for:)` verifies the normalized digest honestly rather than failing closed. MuSig's message inputs are the exception — they no longer normalize at all: `partialSignature(for:…)` and `Nonce.generate(…msg32:)` require exactly 32 bytes, and `MuSig.XonlyKey.isValidSignature(_:for:)` checks the digest at natural length (see Breaking). Fixed-size *non-digest* inputs — ECDSA/Schnorr/MuSig tweaks, Schnorr `auxiliaryRand`, MuSig `extraInput32`, `SessionSecretRand` — still throw `secp256k1Error.incorrectParameterSize` on the wrong byte count
- Every trap guarding a state the libsecp256k1 API contract makes unreachable — upstream serialize/parse/key-generation calls on already-validated values — now routes through `P256K.invariantFailure`, which notifies the handler installed via `P256K.setInvariantViolationHandler(_:)` before terminating, instead of bare `fatalError`/`precondition`. Unreachable-class calls that shared a `guard` with reachable ones inside throwing methods — keypair creation and accessors in Schnorr/MuSig tweaks, MuSig key aggregation and nonce generation, Schnorr and MuSig signing, key combination and derivation — are now split into per-call checks, so only genuinely reachable failures (invalid tweaks, point-at-infinity results, malformed caller-supplied bytes) still throw `secp256k1Error.underlyingCryptoError`
- `P256K.Schnorr.PrivateKey` signing methods now verify each produced signature against the key's own `xonly` identity via `secp256k1_schnorrsig_verify` before returning it — BIP-340 footnote 14's verify-after-sign check, which upstream's `secp256k1_schnorrsig.h` explicitly delegates to callers and which Bitcoin Core performs in `KeyPair::SignSchnorr`. A verification failure is unreachable after input validation — it can only indicate output corruption or a library defect — so it reports through `P256K.invariantFailure` and terminates rather than letting a corrupt signature escape. Signing now costs roughly one signature verification more than before; the produced 64-byte signature is unchanged
- `P256K.Signing.PrivateKey` ECDSA signing methods now verify each produced signature against the key's own `publicKey` via `secp256k1_ecdsa_verify` before returning it — the verify-after-sign check Bitcoin Core applies in `CKey::Sign` (PR #22934). A verification failure is unreachable after input validation — it can only indicate output corruption or a library defect — so it reports through `P256K.invariantFailure` and terminates rather than letting a corrupt signature escape. Signing now costs roughly one signature verification more than before; the produced 64-byte signature is unchanged
- `P256K.Recovery.PrivateKey` signing methods now verify each produced recoverable signature before returning it — the serialized 65-byte wire form is re-parsed, its signer key recovered via `secp256k1_ecdsa_recover`, and compared to the key's own `publicKey` with `secp256k1_ec_pubkey_cmp` — the same check Bitcoin Core applies in `CKey::SignCompact`. Re-parsing the wire form re-validates the recovery ID at the boundary upstream reserves for it — inside the opaque signature struct the ID is only masked `recid & 3` in release builds, so a corrupt ID could otherwise alias a valid one and recover the same key — and a successful recovery itself guarantees the (r, s) pair verifies for the recovered key. A failure is unreachable after input validation — it can only indicate output corruption or a library defect — so it reports through `P256K.invariantFailure` and terminates rather than letting a corrupt signature escape. Signing now costs roughly one key recovery more than before; the produced 65-byte signature is unchanged
- `P256K.Schnorr.PrivateKey.partialSignature(for:…)` now verifies each produced partial signature before returning it — the serialized 32-byte wire form is re-parsed and verified via `secp256k1_musig_partial_sig_verify` under the session rebuilt in the same call, the companion public nonce stored inside the consumed `SecureNonce`, and the signing key's public half — the check BIP-327's reference `Sign` ends with (`assert partial_sig_verify_internal`) and upstream `secp256k1_musig.h` explicitly delegates to callers. A verification failure is unreachable after input validation — it can only indicate output corruption or a library defect — so it reports through `P256K.invariantFailure` and terminates rather than letting a corrupt signature escape. Signing now costs roughly one partial-signature verification more than before; the produced 32-byte partial signature is unchanged
- `P256K.MuSig.aggregateSignatures` now verifies the produced 64-byte aggregate signature via `secp256k1_schnorrsig_verify` against the aggregate x-only key derived from the declared key aggregation cache — the final check upstream's `doc/musig.md` prescribes for the aggregator, since `secp256k1_musig_partial_sig_agg` returning 1 does not guarantee a valid aggregate (a tweaked key aggregation is handled automatically — `secp256k1_musig_pubkey_get` yields the tweaked point). A verification failure after input validation indicates output corruption or a library defect — the one residual is a negligible-probability effective-nonce-at-infinity session, where upstream substitutes `G` for a point-at-infinity `R₁ + b·R₂` sum and which peer input can only force by solving another signer's committed nonce — so it reports through `P256K.invariantFailure` and terminates rather than letting a corrupt signature escape. Aggregation now costs roughly one session rebuild plus one signature verification more than before; the produced 64-byte aggregate signature is unchanged
- `P256K.Schnorr.SecureNonce` retains the companion public nonce emitted alongside it by `Nonce.generate` — upstream's opaque `secp256k1_musig_secnonce` binds the nonce pair's scalars but exposes no public-nonce accessor, so the emitted value is stored rather than recomputed — which `partialSignature` uses to validate the declared `pubnonce:` and to self-verify the produced partial signature

### Fixed

- `SharedSecret`'s `CustomStringConvertible` no longer prints the ECDH shared secret as hex — `description` (and `String(reflecting:)`/`\(…)` interpolation, which reach it) now reports `SharedSecret representation contains N bytes.`, so `print`, `String(describing:)`, and log calls can no longer disclose the agreed key; byte access stays explicit through `withUnsafeBytes`/`byteArray`. A new redaction-contract test asserts every render channel omits secret bytes for `SharedSecret`, the `Signing`/`KeyAgreement`/`Schnorr`/`Recovery` private keys, and the internal `SecureBytes` storage all of them share
- The internal `SecureBytes` storage every secret-bearing type delegates to now redacts its own render channels by construction rather than incidentally — an explicit `CustomStringConvertible`, `CustomDebugStringConvertible`, and `CustomReflectable` conformance (`SecureBytes+Representation.swift`) prints `SecureBytes representation contains N bytes.` on the string and debug channels and shows no stored properties to `Mirror`/`dump(_:)` consumers, replacing the `SecureBytes(backing: <class>)` render that was safe only because `ManagedBuffer` tail storage is reflection-unreachable — so the pin survives any future upstream restructure of the backing store. The redaction contract also exercises `dump(_:)` for every covered type
- A malformed or unrecoverable 65-byte `P256K.Recovery.ECDSASignature` passed to `P256K.Recovery.PublicKey.init(_:signature:format:)` no longer terminates the process via `fatalError` — it throws `secp256k1Error.underlyingCryptoError` (remote-input DoS)
- A recovery ID outside `0...3` passed to `P256K.Recovery.ECDSASignature.init(compactRepresentation:recoveryId:)` no longer aborts the process inside upstream's `ARG_CHECK` — it is validated before the C call and throws; a compact input shorter than 64 bytes no longer causes an out-of-bounds read
- Public `[UInt8]`/`Digest` parameters feeding fixed 32-byte upstream reads can no longer read out of bounds — digest parameters are normalized per SEC1 §4.1.3 (see Changed), and fixed-size non-digest inputs (ECDSA tweaks `add`/`multiply` ×4, Schnorr tweaks `add` ×2, Schnorr `signature(for:auxiliaryRand:)`, MuSig tweaks) throw `secp256k1Error.incorrectParameterSize` before the call
- `P256K.Signing.ECDSASignature.init(compactRepresentation:)` no longer reads out of bounds on a non-64-byte input — it throws `secp256k1Error.incorrectParameterSize` before reaching `secp256k1_ecdsa_signature_parse_compact`
- An x-only key with the wrong byte count or a coordinate that does not lift to a curve point can no longer be constructed — `XonlyKey.init` parses through `secp256k1_xonly_pubkey_parse` before storing, so the fixed-32-byte upstream read and the `fatalError` reachable through lifting a malformed key into `PublicKey` (`negation`) are both unreachable
- `P256K.MuSig.aggregateSignatures(_:)` and `P256K.MuSig.Nonce.init(aggregating:)` no longer pass an empty collection to upstream's `ARG_CHECK(n > 0)`, which aborts the process — they throw `secp256k1Error.incorrectParameterSize` first. `aggregateSignatures` also parses every partial signature through `secp256k1_musig_partial_sig_parse` and verifies each contribution cryptographically against a session rebuilt from the declared aggregate nonce, message, and aggregate key before upstream aggregation runs
- MuSig key-aggregation-cache blobs are validated by exact size plus upstream magic prefix before reaching `secp256k1_musig_keyagg_cache_load`, whose `ARG_CHECK`s abort the process — malformed persisted state now throws `secp256k1Error.underlyingCryptoError` (or returns `false` from the Boolean partial-signature verifier) at `P256K.MuSig.XonlyKey`/`Schnorr.XonlyKey` construction, `partialSignature(for:…)`, both MuSig tweak methods, `aggregateSignatures`, and partial-signature verification. Session blobs are gone entirely — opaque upstream session state is now process-local and never serialized into a `PartialSignature`
- `P256K.Schnorr.SchnorrSignature.dataRepresentation` and `P256K.MuSig.AggregateSignature.dataRepresentation` are now `private(set)` — reassigning either to fewer than 64 bytes previously let `secp256k1_schnorrsig_verify` read past the end of the buffer
- Internal `secp256k1_pubkey`/`secp256k1_xonly_pubkey` reconstructions now go through the upstream parse entry points with an invariant `precondition` instead of copying serialized bytes into the C struct or ignoring the parse result — the struct's `data` field holds internal field-element encoding, so a failed or bypassed parse previously produced a garbage (or abort-inducing all-zero) point
- `P256K.Schnorr.PartialSignature.init(dataRepresentation:publicKey:nonce:)` takes any `DataProtocol` for the signature bytes alongside the signer's `P256K.Schnorr.PublicKey` and `P256K.Schnorr.Nonce`
- `P256K.Schnorr.SecureNonce` now holds its secret-nonce bytes in auto-zeroing `SecureBytes` storage instead of plain `Data` — the 132-byte `secp256k1_musig_secnonce` is secret key material until `secp256k1_musig_partial_sign` consumes it, so it is zeroed on release rather than left in freed heap
- `P256K.Schnorr.Nonce` and `P256K.MuSig.Nonce` public `withUnsafeBytes`/`makeIterator` accessors now expose the stable 66-byte BIP-327 wire form (identical to `dataRepresentation`) instead of the platform-dependent 132-byte internal struct dump
- `P256K.MuSig.aggregateSignatures(_:)` rejects contributions whose bundled signer key is not a session participant, whose submitted set does not equal the aggregate's participant multiset, whose signature does not verify against the rebuilt session, or whose bundled nonces do not re-aggregate to the declared aggregate nonce — partial signatures from a different session previously aggregated silently, producing an invalid result with no error. Identity and verification rejections throw `secp256k1Error.invalidMuSigContribution(index:)` naming the offending entry; a nonce-set mismatch throws `secp256k1Error.underlyingCryptoError` without an index
- `HashDigest.init(_:)` no longer terminates the process on fewer than 32 bytes or silently discards bytes past the 32nd — it throws `secp256k1Error.incorrectParameterSize` (a public byte-consuming initializer reachable with attacker-supplied length)
- Under `-Ounchecked` builds, `precondition`-guarded upstream calls were skipped entirely because the condition expression is not evaluated — `secp256k1_context_randomize` never ran (leaving the shared context unblinded against side channels) and serialization calls wrote nothing, returning zeroed buffers as if valid. Those checks now go through `P256K.invariantFailure`, which is never elided
- `P256K.Context.create()` no longer leaves the 32-byte blinding seed in un-zeroed memory — no copy is taken at all now: `secp256k1_context_randomize` reads the seed through a pointer borrowed from `SecureBytes` storage
- MuSig `SessionSecretRand.init(bytes:)` rejects an all-zero seed with `secp256k1Error.underlyingCryptoError` — the same value `secp256k1_musig_nonce_gen` rejects as a faulty-RNG defense; `init()` reports an all-zero system-CSPRNG result through the invariant handler as an operating-system entropy defect. The all-zero test ORs every byte in place rather than copying or short-circuiting on the secret, matching upstream's `secp256k1_is_zero_array`
- `P256K.Schnorr.PrivateKey.partialSignature(for:…)` consuming a `SecureNonce` bound to a different public key no longer aborts inside `secp256k1_musig_partial_sign`'s `ARG_CHECK` — `SecureNonce` now records the public key it was generated for and the mismatch throws `secp256k1Error.underlyingCryptoError`; `P256K.MuSig.Nonce.generate(…)` likewise throws when a provided `secretKey` disagrees with `publicKey`
- A point-at-infinity `P256K.MuSig.aggregate(_:)` result — which upstream declares unreachable ("negligible probability" via hash-derived coefficients) and guards only with a `VERIFY_CHECK` compiled out in release builds — can no longer serialize into a bogus key: the zeroed point trips `secp256k1_pubkey_load`'s `ARG_CHECK` inside `secp256k1_ec_pubkey_serialize`, reporting through the invariant handler before the process terminates

## [0.24.0] - 2026-10-19

### Added

- swift-crypto's `LICENSE.txt`/`NOTICE.txt` now ship in the XCFramework zip
- A `MigratingToP256K` DocC guide covering the `import secp256k1` → `import P256K` rename across the GigaBitcoin lineage — and how to tell when the move is a port, not a rename

### Changed

- **Breaking**: `P256K.MuSig.Nonce.generate(sessionID:secretKey:publicKey:msg32:extraInput32:)` replaced by `generate(sessionSecretRand:secretKey:publicKey:msg32:extraInput32:)` taking the new `~Copyable` `P256K.MuSig.SessionSecretRand`, which is consumed by the call so session randomness cannot be reused and stores its bytes in auto-zeroing `SecureBytes` (the buffer handed to `secp256k1_musig_nonce_gen` is the value's own storage — zeroed in place on success and again on release); `msg32` is now `(any ContiguousBytes)?` (`nil` = message not yet known, matching upstream's `NULL msg32`) in both `generate` overloads
- Replaced git-subtree vendoring with vendir — upstream sources sync directly into `Sources/`/`Projects/` per `vendir.yml` + `vendir.lock.yml`; `libsecp256k1Tests` compiles the shipped `Sources/libsecp256k1` tree instead of a duplicated copy
- The shipped `P256K.xcframework` is now built on Xcode 27 (Bitrise stack and release workflow pinned — the previous pipeline generated an Xcode project and used the runner default) and verified end-to-end before shipping — per-slice export allowlists plus real consumer builds on every platform (`Scripts/verify-p256k-xcframework.sh`) — instead of post-editing module interfaces; emitted interfaces carry Xcode 27's `P256K::P256K` module-selector spelling, so binary consumers (CocoaPods) need a Swift ≥6.3 toolchain to read them — source and SwiftPM builds are unaffected

### Fixed

- `P256K.MuSig.Nonce.generate` no longer reads (and, for `sessionID`, writes) past the end of short input arrays — `sessionSecretRand` is a 32-byte type invariant, and `msg32`/`extraInput32` must be exactly 32 bytes when present or `secp256k1Error.incorrectParameterSize` is thrown before reaching libsecp256k1
- MuSig `partialSignature(for:…)` and both `MuSig` tweak methods now throw `secp256k1Error.incorrectParameterSize` on non-32-byte digest/tweak inputs instead of an out-of-bounds C read
- `secretKey: nil` no longer crashes on a force unwrap in `P256K.MuSig.Nonce.generate` — `nil` reaches upstream as `NULL` as documented, and a non-`nil` key is read from its `SecureBytes` backing rather than a temporary copy
- Internally generated session randomness is now the correct 32 bytes (was 133 — the extra bytes were never read upstream)

### Removed

- **Breaking**: The `ZKP` and `libsecp256k1_zkp` products, the `zkp` bundle trait and its eight module traits, and the `SharedSourcesPlugin` build tool (spec 003 / ADR 0008) — the package now ships `P256K` + `libsecp256k1` with zero build plugins, so Xcode, headless CI, and Xcode Cloud build with no trust prompt or `-skipPackagePluginValidation`. Vanilla-surface consumers switch `.product(name: "ZKP")` / `import ZKP` to `P256K` (identical API); consumers of the zkp-only C modules pin `exact: "0.23.2"` with `traits: ["zkp"]` — `0.23.x` receives no security fixes, so pin only until a dedicated `swift-secp256k1-zkp` package ships — see the `MigratingToP256K` article and [SECURITY.md](SECURITY.md)
- The `Vendor/` mirror, `subtree.yaml`, the `update-subtree.yml`/`check-subtree-updates.yml` workflows, and the `swift-plugin-subtree` dev dependency

## [0.23.2] - 2026-05-22

### Added

- `WorkingWithKeys` DocC article consolidating the previous `KeyFormats`, `SerializingKeys`, and `TweakingKeys` articles into a single key-handling guide covering compressed/uncompressed/x-only encoding, PEM/DER serialization, and additive/multiplicative tweak operations (#1128)
- `ECDSASigningAndBitcoinTransactions` DocC article covering DER and compact encoding, low-S normalization, and a BIP-143 sighash recipe (#1128)
- Taproot key-path spend example using `SHA256.taggedHash(tag: "TapSighash", ...)` and BIP-341 reference in the Schnorr documentation (#1128)
- `SharedSourcesPlugin` trust note in the README installation section (#1106)

### Changed

- Moved CocoaPods, Arena, and Xcode plugin-trust instructions out of `README.md` into the Getting Started article; trimmed the README install section to a minimal SPM snippet and a link to the full guide (#1128)
- Tightened DocC terminology across the catalog (e.g., "public key" → "verifying key" where used for verification; "envelope" → "wrapper"/"form" for ASN.1 structures; "party" → "co-signer" in MuSig2 contexts) and replaced plain-text BIP/RFC/paper references with inline markdown links (#1126)
- Updated Docker base image from Swift 6.3.1 to 6.3.2 (#1119)
- Dropped the scheduled trigger from `check-subtree-updates.yml`; subtree updates now run only on manual dispatch or push (#1116)

## [0.23.1] - 2026-04-29

### Added

- DocC catalog articles: `KeyFormats`, `MuSig2MultiSignatures`, `RecoveringPublicKeys`, and `SecurityConsiderations` covering key representations, BIP-327 multi-signatures, ECDSA public-key recovery, and context randomization / nonce reuse / constant-time guidance (#1079)
- `EllipticCurveDiffieHellman` and `SilentPayments` DocC articles with cross-linked examples; DocC links added throughout the README usage snippets (#1103)
- `ChoosingP256KvsZKP` article and expanded `ZKP` landing page in the ZKP DocC catalog (#1096)
- `docc-release.yml` workflow to build and upload DocC archives on tagged releases (#1096)
- DocC validation job in `apple-builds.yml` (`generate-documentation --warnings-as-errors`) (#1096)
- Expanded `///` doc comments across `Sources/Shared/` with upstream citations to libsecp256k1/secp256k1-zkp headers and BIPs 32/137/146/322/324/327/340/341/352, plus `Topics` sections on major types (#1096)

### Changed

- `Package.swift` now excludes development-only dependencies (SwiftFormat, SwiftLint, Tuist, Lefthook, swift-plugin-subtree, swift-docc-plugin) at tagged releases via `Context.gitInformation?.currentTag`, so consumers resolving a tagged version no longer download dev tooling (#1082)
- Hardened workflow `env` usage in `xcframework-release.yml` and `update-subtree.yml` by moving `${{ github.ref_name }}` / `${{ inputs.subtree_name }}` into step-level env blocks (#1082)
- Refreshed all six `AGENTS.md` files to focus on non-inferable content (commands, gotchas, boundaries) (#1082)
- Adopted org-level community health defaults: project now relies on `21-DOT-DEV/.github` for `CODE_OF_CONDUCT.md` and `CONTRIBUTING.md`; project-specific contributor onboarding moved to `AGENTS.md` (#1088)
- Bumped `SECURITY.md` Supported Versions from `0.22.x` to `0.23.x` (#1088)
- Updated vendored swift-crypto from 4.3.0 to 4.5.0 (#1072, #1086, #1094)
- Updated vendored secp256k1-zkp to latest upstream (#1069)
- Updated Docker base image from Swift 6.3.0 to 6.3.1 (#1090)
- Updated `swift-docc-plugin` dev dependency from 1.4.6 to 1.5.0 (#1098)
- Updated `actions/upload-artifact` from 4 to 7 and `actions/download-artifact` from 4 to 8 in benchmark workflows (#1066, #1067)

### Fixed

- DocC: rewrite `SharedSourcesPlugin` paths in release archives so generated documentation resolves source files correctly (#1101)

### Removed

- Top-level `CODE_OF_CONDUCT.md` and `CONTRIBUTING.md` (served from `21-DOT-DEV/.github` going forward) (#1088)

## [0.23.0] - 2026-03-29

### Added

- `benchmark-main.yml` GitHub Actions workflow: records a `package-benchmark` baseline on every push to `main` and uploads it as a 90-day artifact
- `benchmark-pr.yml` GitHub Actions workflow: downloads the cached `main` baseline, runs benchmarks on the PR branch only, and fails on regressions (exit code 2)
- `UInt256` and `Int256` types in a dedicated `Sources/Shared/UInt256/` module (`UInt256.swift`, `UInt256+Representation.swift`, `UInt256+Arithmetic.swift`, `UInt256+FixedWidthInteger.swift`, `UInt256+Modular.swift`)
- `uint256` opt-in SPM trait (not enabled by default) gating all `UInt256`/`Int256` sources and tests behind `#if Xcode || ENABLE_UINT256`; consumers with a conflicting type or awaiting a future stdlib addition can omit it
- DocC documentation catalog with Getting Started guide, API reference, and `swift-docc-plugin` 1.4.6 dependency (#1060)
- `AGENTS.md` files for AI-assisted development guidance (#1038)
- `CONTRIBUTING.md` and `SECURITY.md` project documentation (#1037)

### Changed

- CI (`bitrise.yml`, `Dockerfile`) now runs `swift test --traits ecdh,musig,recovery,schnorrsig,uint256` to cover the `uint256`-gated code paths
- Reduced `throws` propagation and reorganized `Shared` sources into subdirectories (`ECDSA/`, `Keys/`, `MuSig/`, `Recovery/`, `Schnorr/`) (#1034)
- Improved DocC doc comments across public API modules: refined summary lines, discussion sections, parameter/return/throws markup, and cross-references for `P256K.MuSig`, `P256K.Recovery`, `P256K.Signing`, `P256K.Schnorr`, `P256K.KeyAgreement`, and `P256K.Context` (#1060)
- Enabled Swift upcoming features `MemberImportVisibility` and `InternalImportsByDefault` (#1057)
- Updated vendored swift-crypto from 4.2.0 to 4.3.0 (#1042)
- Updated vendored secp256k1-zkp to latest upstream (#1026, #1028, #1036, #1045, #1047, #1051, #1053)
- Updated Docker base image from Swift 6.2.4 to 6.3.0 (#1054)
- Updated Docker registry path from finestructure to SwiftPackageIndex (#1056)
- Marked SPM build stubs as vendored in `.gitattributes` (#1043)
- Updated README with improved structure, table of contents, and clarity (#1037)
- Updated `CODE_OF_CONDUCT.md` to version 2.1 (#1037)

## [0.22.0]

### Added

- Package traits ([SE-0450](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0450-swiftpm-package-traits.md)) for conditional module compilation (Swift 6.1+)
- Automated subtree update workflows for secp256k1 and secp256k1-zkp vendored sources
- SharedSourcesPlugin build plugin replacing symlinks for cross-platform compatibility
- `Sendable` conformance to key types (`PrivateKey`, `PublicKey`, `XonlyKey`, `SharedSecret`)
- Security, Wycheproof, Schnorr vector, and MuSig2 vector test targets via Tuist

### Changed

- Bumped swift-tools-version from 6.0 to 6.1
- Updated vendored swift-crypto from 3.11.1 to 4.2.0
- Updated vendored secp256k1 to v0.7.1
- Updated vendored secp256k1-zkp to latest upstream
- Added `@available` attributes to resolve availability requirements from swift-crypto 4.2.0
- Updated imports to use `FoundationEssentials` conditional pattern matching upstream swift-crypto
- Synced ASN1 files (`ObjectIdentifier.swift`, `SEC1PrivateKey.swift`, `SubjectPublicKeyInfo.swift`) with upstream structure
- Synced utility files (`SafeCompare.swift`, `Zeroization.swift`, `DH.swift`) with upstream patterns
- Migrated platform CI builds from Bitrise to GitHub Actions
- Replaced git submodules with subtrees for vendored dependencies

### Removed

- `@_implementationOnly` attribute from libsecp256k1 imports

## [0.21.1] - 2025-04-29

### Changed

- Added Apple-platform availability guards around `UInt256` and `Asymmetric` APIs in the `ZKP` target so the package builds on Linux where those types are unavailable (#718)
- Extended `bitrise.yml` with platform-specific test invocations (#718)

## [0.21.0] - 2025-04-27

### Added

- `UInt256` fixed-width integer type in the `ZKP` target with arithmetic, modular, and `FixedWidthInteger` conformances; enables `P256K.Signing.PrivateKey(_:)` initialization from a 256-bit integer literal (#561)

## [0.20.0] - 2025-04-24

### Added

- `P256K.xcframework` distribution and CocoaPods support: tagged releases now publish a pre-built XCFramework via `xcframework-release.yml`, and `swift-secp256k1.podspec` is pushed to the CocoaPods Trunk (#671)
- Swift Testing migration for remaining XCTest cases; XCFramework-targeted test suite (#671)

### Changed

- **Breaking:** Renamed the primary module from `secp256k1` to `P256K` and the C-bindings module from `secp256k1_bindings` to `libsecp256k1`. Consumers must update `import secp256k1` to `import P256K` and replace `secp256k1.` type-prefixes with `P256K.` (#671)
- ZKP module directories renamed from `zkp`/`zkp_bindings` to `ZKP`/`libsecp256k1_zkp` to match the new naming convention (#671)

## [0.19.0] - 2025-04-13

### Added

- `Asymmetric` format-conversion helper for translating between compressed and uncompressed public-key representations (#707) — first contribution from @zeugmaster

## [0.18.1] - 2025-03-20

### Changed

- Made `secp256k1.MuSig.aggregate` and `Nonce.pubnonce` / `Nonce.secnonce` public so downstream consumers can drive aggregation and nonce exchange directly (#696) — first contribution from @RubenWaterman
- Added VS Code development configurations (`.vscode/launch.json`, `settings.json`, `tasks.json`) for `swift build`/`swift test` debugging (#615)

## [0.18.0] - 2024-10-16

### Added

- Swift APIs for MuSig2 (BIP-327): `secp256k1.MuSig` namespace with `aggregate`, partial-signature signing/verification, and `Nonce` generation/aggregation; `secnonce` is non-`Copyable` to prevent reuse (#560)

### Changed

- Bumped `swift-tools-version` from 5.8 to 6.0
- README expanded with MuSig2 usage examples (#560)
