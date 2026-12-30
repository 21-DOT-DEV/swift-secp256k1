# Projects

Tuist-managed test targets for swift-secp256k1 library validation.

## Test Targets

| Target | Description | Framework |
|--------|-------------|-----------|
| **P256KTests** | Core library unit tests | swift-testing |
| **BindingsTests** | Low-level C binding tests | swift-testing |
| **SchnorrVectorTests** | BIP-340 Schnorr signature vectors | swift-testing |
| **WycheproofTests** | Google Wycheproof ECDH/ECDSA edge cases | swift-testing |
| **SecurityTests** | Security regression tests (vulnerability classes) | swift-testing |
| **MuSig2VectorTests** | BIP-0327 MuSig2 protocol vectors | swift-testing |
| **libsecp256k1Tests** | Native C test runner (macOS only) | Command line |

## Running Tests

### Generate Xcode Project
```bash
swift package --disable-sandbox tuist generate -p Projects/ --no-open
```

### Run All Tests (macOS)
```bash
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme P256K -destination 'platform=macOS'
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme BindingsTests -destination 'platform=macOS'
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme SchnorrVectorTests -destination 'platform=macOS'
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme WycheproofTests -destination 'platform=macOS'
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme SecurityTests -destination 'platform=macOS'
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme MuSig2VectorTests -destination 'platform=macOS'
```

### Run Individual Test Target
```bash
xcodebuild test -workspace Projects/XCFramework.xcworkspace -scheme <SchemeName> -destination 'platform=macOS'
```

Scheme names, not target names: `P256KTests` runs inside the `P256K` scheme — there is no `P256KTests` scheme; every other test target has an own-name scheme. `xcodebuild -list -workspace Projects/XCFramework.xcworkspace` prints the full set.

### Run libsecp256k1Tests (upstream C suite)

`libsecp256k1Tests` is a `.commandLineTool`, not a test bundle — `xcodebuild test` will not run it. Build the scheme, then execute the binary:

```bash
xcodebuild -workspace Projects/XCFramework.xcworkspace -scheme libsecp256k1Tests -destination 'platform=macOS' -derivedDataPath /tmp/libsecp256k1Tests-dd build
/tmp/libsecp256k1Tests-dd/Build/Products/Debug/libsecp256k1Tests
```

Exit code 0 means the upstream suite passed.

## Benchmarks

`Projects/Package.swift` is the standalone benchmark package; it is never part of a library consumer's graph. Run it from this directory:

```bash
swift package benchmark
```

The package depends on the root library with `traits: ["uint256"]` because the benchmark target exercises only the opt-in fixed-width integer arithmetic. That narrow selection is intentional: the uppercase `ENABLE_*` module contract keeps the Swift and C module sets in lockstep (ADR 0011), so on toolchains outside the bounded Swift 6.2 fallback the benchmark does not compile or link unrelated default-module wrappers. Swift 6.3- and 6.4-generation toolchains both build and run it in that configuration.

## Test Vector Sources

- **BIP-340**: [bitcoin/bips/bip-0340](https://github.com/bitcoin/bips/blob/master/bip-0340/test-vectors.csv)
- **BIP-0327**: [bitcoin/bips/bip-0327/vectors](https://github.com/bitcoin/bips/tree/master/bip-0327/vectors)
- **Wycheproof**: [google/wycheproof](https://github.com/google/wycheproof)
- **Security**: Internal vectors derived from libsecp256k1/src/tests.c

## Test Coverage Details

### SecurityTests (57 tests)

| Category | ID | Description |
|----------|-----|-------------|
| **Point Validation** | PV-001 | Reject point at infinity |
| | PV-002 | Reject twist curve points |
| | PV-003 | Reject invalid x-coordinate |
| | PV-004 | Reject invalid y-coordinate |
| **Scalar Validation** | SV-001 | Reject zero private key |
| | SV-002 | Reject scalar ≥ curve order |
| | SV-003 | Accept maximum valid scalar |
| **Signature Malleability** | SM-001 | Reject high-s signatures |
| | SM-002 | Library generates low-s only |
| **Zero Signature** | ZS-001 | Reject r=0 signatures |
| | ZS-002 | Reject s=0 signatures |
| | ZS-003 | Reject psychic signature (CVE-2022-21449) |
| | ZS-004 | Reject Schnorr zero R point |
| **DER Encoding** | DE-001 | Reject BER padding |
| | DE-002 | Reject unnecessary 0x00 prefix |
| | DE-003 | Reject non-minimal length |
| | DE-004 | Accept strict DER |
| **Nonce Security** | NS-001 | Deterministic ECDSA nonces (RFC 6979) |
| | NS-002 | SecureNonce compile-time protection |
| | NS-003 | Constant session ID determinism |
| **Invalid Curve Attack** | IC-001 | Reject truncated keys |
| | IC-002 | Reject invalid header bytes |
| | IC-003 | Reject twist curve point (y²=x³+9) |
| | IC-004 | Reject x-overflow (x=p+1) |
| | IC-005 | Reject x=-1 mod p |
| | IC-006 | Reject x=0 with invalid y |

### WycheproofTests

| Suite | Vectors | Coverage |
|-------|---------|----------|
| **ECDH** | 752 | Key agreement, invalid points, ASN.1 edge cases |
| **ECDSA Bitcoin** | 463 | Signature verification, malleability rejection |

### SchnorrVectorTests (BIP-340)

| Category | Vectors | Description |
|----------|---------|-------------|
| Signing | 4 | Private key → signature generation |
| Verification | 15 | Public key + signature validation |
| Invalid | 6 | Malformed signatures rejected |

### MuSig2VectorTests (BIP-0327)

| Suite | Vectors | Description |
|-------|---------|-------------|
| Key Sort | 1 fixture (6 keys) | Canonical pubkey ordering |
| Key Aggregation | 4 valid + 2 error | Multi-party key aggregation |
| Tweaking | 5 | Plain and x-only tweaks |
| Nonce Generation | 4 | Deterministic nonce derivation |
| Nonce Aggregation | 4 valid + 1 error | Multi-party nonce combining |
| Signing | 6 | Partial signature generation |
| Signature Aggregation | 4 valid + 4 error | Final signature assembly |

## Known Limitations

| Area | Limitation | Reason |
|------|------------|--------|
| **Wycheproof ECDH** | `UnnamedCurve`, `WrongCurve`, and `InvalidAsn` vectors use project-specific rejection expectations | The API supports only named secp256k1 parameters and strict ASN.1 encodings, so these vectors are expected to fail key import; all vectors still run in the generic comparison and dedicated import tests assert the rejections |
| **MuSig2 Secnonce** | BIP-0327 vectors are 97 bytes; library uses 132 bytes | Verified field-wise via upstream's own mapping (`k1‖k2` at struct offset 4, pubkey at offset 68); raw byte equality is not applicable |
| **MuSig2 Nonce Gen** | Exact `expected_pubnonce`/`expected_secnonce` verification covers 1 of 4 cases | `aggpk`→`keyagg_cache` input not exposed (1 case — vendored C suite covers it); 0- and 38-byte messages not expressible in 32-byte `msg32` (2 cases — upstream skips them too) |
| **NS-002** | Compile-time guarantee only | `SecureNonce` uses `~Copyable` to prevent reuse; no runtime test possible |
| **SM-003** | Skipped | Signature normalization API not exposed in Swift wrapper |

## Platforms

All test targets support: iOS, iPadOS, macOS, watchOS, tvOS, visionOS
