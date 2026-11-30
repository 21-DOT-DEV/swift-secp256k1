# Research — 008 · table profiles

Measured and external evidence behind the plan. Benchmarks: upstream v0.7.1
sources under CMake, Release `-O2`, arm64 macOS, AppleClang 21, ~3,000
iterations per operation; approximate.

## Table sizes (raw table bytes)

| Configuration | `precomputed_ecmult.o` | `precomputed_ecmult_gen.o` | Total |
|---|---:|---:|---:|
| window 15, comb 11/6 (today's accidental fallback) | 1,048,576 B | 22,528 B | ~1,046 KiB |
| window 8, comb 2/5 (small, chosen default) | 8,192 B | 2,048 B | ~10 KiB |
| window 4, comb 2/5 (tiny) | 512 B | 2,048 B | ~2.5 KiB |
| window 15, comb 43/6 (performance) | 1,048,576 B | 88,064 B | ~1,110 KiB |

Formulas: verification tables are two copies of `2^(window-2) * 64` bytes;
the signing comb table is `COMB_BLOCKS * 2^(COMB_TEETH-1) * 64` bytes.
Compiled objects carry several KiB of toolchain metadata on top of the raw
tables — measured `precomputed_ecmult.o`/`precomputed_ecmult_gen.o` on arm64
macOS: 12,968/6,736 small; 1,053,368/92,752 performance; 5,288/6,736 lite.
The verification script therefore asserts wide size bands, not exact bytes.

## Speed, small vs today's configuration

| Operation | window 15 + comb 11/6 | window 8 + comb 2/5 | Delta |
|---|---:|---:|---:|
| ECDSA verify | 16.6 µs | 17.8 µs | +7.2% |
| Schnorr verify | 16.5 µs | 17.6 µs | +6.7% |
| ECDSA sign | 12.7 µs | 13.5 µs | +6.3% |
| Schnorr sign | 8.97 µs | 9.81 µs | +9.4% |
| pubkey generation | 8.30 µs | 9.25 µs | +11.4% |
| ECDH | 15.2 µs | 15.2 µs | unchanged |

Window 4 verify is ~19.8–19.9 µs (~20% penalty vs today) — the steep cost that
ruled out tiny-as-default. Diminishing returns across window values were already
documented upstream (bitcoin-core/secp256k1#614: window 3→15 is at most an 18%
verification speedup, half captured by window 6).

Correctness: upstream `secp256k1_tests` and `secp256k1_noverify_tests` pass
under the small configuration. Tables change multiplication performance and
memory layout only — constant-time signing behavior, key formats, signature
formats, and results are unchanged.

## External practice

- **Upstream v0.7.1** desktop defaults: window 15 + 86 KiB comb (43/6). Only
  three comb layouts ship pregenerated tables (2/5, 11/6, 43/6); anything else
  hits `#error Configuration mismatch`. The 11/6 layout is merely the
  header-level fallback when a build defines nothing — upstream's own build
  systems always pass explicit values.
- **Bitcoin Core** does not override; uses upstream performance defaults.
- **rust-secp256k1** (rust-bitcoin/rust-secp256k1#139): integer-valued cargo
  features are impossible — the same constraint as Swift traits. Maintainers
  rejected environment variables and shipped exactly one coarse switch:
  `lowmemory` (window 4 + comb 2/5). No intermediate or independent controls.
- **curve25519-dalek**: mutually exclusive backend features caused real
  dependency-graph failures (signalapp/libsignal#453); maintainers converged on
  explicit-overrides-default precedence, and 4.0 abandoned feature-based backend
  selection. Direction of evidence: precedence over errors where possible,
  errors only for genuine contradictions.
- **bitchat**: window 8 + comb 2/5 in production mobile use — the configuration
  that prompted this work (permissionlesstech/bitchat#1923).
- **apple/swift-crypto**: no consumer-facing size/speed knobs at all; fixed
  per-platform compile settings, used for correctness not performance tuning.
- **SE-0450**: any combination of traits must be supported; mutually exclusive
  traits are a documented rare exception with a compile error; `.defaults`
  re-includes default traits — passing a trait set replaces, never adds.
  Future directions anticipate app-only "globally configured traits".

## Empirical findings from this repository

- Macro redefinition on the compiler command line is **last-wins with a
  warning** in both clang and GCC (verified locally) — the override mechanism
  the design relies on.
- A scratch consumer depending with `traits: ["uint256"]` (no `.defaults`)
  **failed to link**: `_secp256k1_ecdh`, `_secp256k1_ecdsa_recover` missing —
  proof that the traits parameter replaces the default set. With
  `[.defaults, "uint256"]` the same consumer builds.
- The `Xcode` compilation condition **is defined even in command-line
  `swift build`** on the current toolchain (verified with a minimal probe), so
  `#if Xcode || ENABLE_MODULE_*` guards compile all Swift module code regardless
  of trait state — misconfiguration surfaces as linker errors, and verification
  must measure compiled C objects.

## Speed, measured with upstream's own bench binary

Upstream's `bench` (upstream ref 1a53f4961f337b4d166c25fce72ef0dc88806618)
compiled out-of-tree once per profile with the exact macro configuration each
trait emits; medians in microseconds on Apple silicon:

| Profile | `ecdsa_verify` | `ecdsa_sign` |
|---|---:|---:|
| small (window 8, comb 2/5) | 17.8 | 13.7 |
| performance (window 15, comb 43/6) | 16.6 | 12.5 |
| lite (window 4, comb 2/5) | 19.9 | 13.8 |

Versus the small default: performanceTables is ~7% faster verifying and ~9%
faster signing; liteTables is ~12% slower verifying with signing unchanged.
These are the figures README.md and GettingStarted.md carry.
