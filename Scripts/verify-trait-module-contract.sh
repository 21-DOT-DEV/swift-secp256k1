#!/bin/bash
# verify-trait-module-contract.sh — proves that each package-trait selection
# compiles the same optional modules into the C objects and Swift compilation
# conditions that the Swift tests are allowed to reference (ADR 0011).
#
# Why measurement: trait-conditional build settings are easy to lose in an
# Xcode integration layer, and the original failure was a Swift/C mismatch
# invisible to a compile-only check. For each narrowed selection this script
# first builds the P256K target, compares the uppercase module defines and
# lowercase automatic trait conditions in SwiftPM's generated build
# description, inspects every freshly produced amalgamated object for one
# externally defined symbol per optional C module, then runs the link-bearing
# test suite. The native build system is selected explicitly because SwiftPM's
# Swift Build backend does not emit that description. `--build-system native`
# is deprecated on Swift 6.4; if it is removed before Swift Build exposes
# equivalent machine-readable compile settings, this script must fail rather
# than skip the Swift half. Every amalgamated C object and generated
# description is deleted before its case: a no-op build must never reuse
# output from a prior trait selection.
#
# Swift 6.2.0–6.2.3 deliberately behaves differently: Package.swift makes the
# four default modules unconditional there because Xcode 26.0–26.2 can drop
# default traits in app projects. The script probes the active compiler with
# the same #if compiler boundary and expects that widened symbol set only on
# affected toolchains.
#
# Usage: Scripts/verify-trait-module-contract.sh   (run from the repository root)
# Exit:  0 = every trait selection produced the expected module set; 1 = mismatch.
# Builds run in a temporary scratch path so a prior compiler or trait selection
# cannot contaminate the measurement. EXPECTED_COMPILER_MODE may be set to
# affected or unaffected; CI lanes set it so a mislabeled Xcode cannot silently
# exercise the wrong side of the fallback boundary.

set -euo pipefail
cd "$(dirname "$0")/.."

failures=0
probe_dir=$(mktemp -d)
trap 'rm -rf "$probe_dir"' EXIT

cat >"$probe_dir/compiler-boundary.swift" <<'EOF'
#if compiler(>=6.2) && compiler(<6.2.4)
print("affected")
#else
print("unaffected")
#endif
EOF

compiler_probe_log="$probe_dir/compiler-boundary.log"
if ! swiftc "$probe_dir/compiler-boundary.swift" -o "$probe_dir/compiler-boundary" >"$compiler_probe_log" 2>&1; then
    echo "FAIL compiler fallback probe: swiftc failed — compiler output follows"
    cat "$compiler_probe_log"
    exit 1
fi
if ! compiler_mode=$("$probe_dir/compiler-boundary"); then
    echo "FAIL compiler fallback probe: compiled probe did not execute"
    exit 1
fi
case "$compiler_mode" in
    affected|unaffected) ;;
    *)
        echo "FAIL compiler fallback probe: unexpected result '$compiler_mode'"
        exit 1
        ;;
esac
expected_compiler_mode=${EXPECTED_COMPILER_MODE:-}
case "$expected_compiler_mode" in
    ""|affected|unaffected) ;;
    *)
        echo "FAIL compiler fallback probe: EXPECTED_COMPILER_MODE must be affected or unaffected, got '$expected_compiler_mode'"
        exit 1
        ;;
esac
scratch_path="$probe_dir/build"
echo "compiler fallback probe: $compiler_mode"
if [ -n "$expected_compiler_mode" ] && [ "$compiler_mode" != "$expected_compiler_mode" ]; then
    echo "FAIL compiler fallback probe: expected $expected_compiler_mode for this lane, got $compiler_mode"
    exit 1
fi

# ADR 0011 forbids the toolchain's Xcode condition as a feature-set
# substitute. This textual gate matters even on unaffected compilers:
# command-line Swift 6.1–6.3 do not define Xcode, so only a Swift 6.4 runner
# would otherwise expose a reintroduced `#if Xcode || …` fallback.
swift_files="$probe_dir/swift-files"
find_log="$probe_dir/find-swift-files.log"
if ! find Sources/P256K Tests Projects/Sources Projects/Benchmarks -type f -name '*.swift' -print0 >"$swift_files" 2>"$find_log"; then
    echo "FAIL static module-contract scan: could not enumerate Swift files — find output follows"
    cat "$find_log"
    exit 1
fi
if ! printf '%s\0' Projects/Package.swift Projects/Project.swift >>"$swift_files"; then
    echo "FAIL static module-contract scan: could not add project manifests to the scan set"
    exit 1
fi

scan_swift_guards() {
    local pattern="$1" exclude_oracle="$2" file scan_failed=0

    while IFS= read -r -d '' file; do
        if [ "$exclude_oracle" = true ] && [ "${file##*/}" = "TraitModuleContractOracle.swift" ]; then
            continue
        fi
        if ! awk -v file="$file" -v pattern="$pattern" '
            /^[[:space:]]*#(if|elseif)[[:space:](]/ {
                expression = $0
                comment_start = index(expression, "//")
                if (comment_start > 0) {
                    expression = substr(expression, 1, comment_start - 1)
                }
                if (expression ~ pattern) {
                    printf "%s:%d:%s\n", file, FNR, $0
                }
            }
        ' "$file"; then
            echo "FAIL static module-contract scan: could not inspect $file" >&2
            scan_failed=1
        fi
    done < "$swift_files"

    [ "$scan_failed" -eq 0 ]
}

if ! scan_swift_guards '(^|[^A-Za-z0-9_])Xcode([^A-Za-z0-9_]|$)' false >"$probe_dir/xcode-guard-scan"; then
    echo "FAIL static module-contract scan: Xcode guard scan could not complete"
    exit 1
fi
if [ -s "$probe_dir/xcode-guard-scan" ]; then
    echo "FAIL static module-contract scan: Xcode may not appear in a Swift compilation guard"
    cat "$probe_dir/xcode-guard-scan"
    exit 1
fi

if ! awk '
    {
        code = $0
        comment_start = index(code, "//")
        if (comment_start > 0) {
            code = substr(code, 1, comment_start - 1)
        }
        if (index(code, "\"Xcode\"") > 0) {
            printf "Projects/Project.swift:%d:%s\n", FNR, $0
        }
    }
' Projects/Project.swift >"$probe_dir/project-xcode-scan"; then
    echo "FAIL static module-contract scan: could not inspect Projects/Project.swift"
    exit 1
fi
if [ -s "$probe_dir/project-xcode-scan" ]; then
    echo "FAIL static module-contract scan: Projects/Project.swift may not define the Xcode condition"
    cat "$probe_dir/project-xcode-scan"
    exit 1
fi

if ! awk '
    {
        code = $0
        comment_start = index(code, "//")
        if (comment_start > 0) {
            code = substr(code, 1, comment_start - 1)
        }
        if (index(code, "\"ENABLE_MODULE_ECDH\"") > 0) ecdh = 1
        if (index(code, "\"ENABLE_MODULE_MUSIG\"") > 0) musig = 1
        if (index(code, "\"ENABLE_MODULE_RECOVERY\"") > 0) recovery = 1
        if (index(code, "\"ENABLE_MODULE_SCHNORRSIG\"") > 0) schnorrsig = 1
        if (index(code, "\"ENABLE_UINT256\"") > 0) uint256 = 1
        if (index(code, "\"SWIFT_ACTIVE_COMPILATION_CONDITIONS\"") > 0 && index(code, "frameworkModuleConditions") > 0) applications++
    }
    END {
        missing = ""
        if (!ecdh) missing = missing " ENABLE_MODULE_ECDH"
        if (!musig) missing = missing " ENABLE_MODULE_MUSIG"
        if (!recovery) missing = missing " ENABLE_MODULE_RECOVERY"
        if (!schnorrsig) missing = missing " ENABLE_MODULE_SCHNORRSIG"
        if (!uint256) missing = missing " ENABLE_UINT256"
        if (missing != "") {
            printf "Projects/Project.swift: missing required module condition(s):%s\n", missing
        }
        if (applications < 3) {
            printf "Projects/Project.swift: fixed module conditions are applied to %d target(s), expected the framework and both test targets\n", applications
        }
    }
' Projects/Project.swift >"$probe_dir/project-required-scan"; then
    echo "FAIL static module-contract scan: could not inspect Projects/Project.swift module conditions"
    exit 1
fi
if [ -s "$probe_dir/project-required-scan" ]; then
    echo "FAIL static module-contract scan: Projects/Project.swift must define the fixed framework module set"
    cat "$probe_dir/project-required-scan"
    exit 1
fi

# The same contract forbids feature-selecting guards on SwiftPM's automatic
# lowercase trait names. TraitModuleContractOracle.swift is excluded because
# it compares the vocabularies as a diagnostic; every other module guard must
# use the uppercase C/Swift contract.
if ! scan_swift_guards '(^|[^A-Za-z0-9_])(ecdh|ellswift|musig|recovery|schnorrsig|uint256)([^A-Za-z0-9_]|$)' true >"$probe_dir/lowercase-guard-scan"; then
    echo "FAIL static module-contract scan: lowercase trait scan could not complete"
    exit 1
fi
if [ -s "$probe_dir/lowercase-guard-scan" ]; then
    echo "FAIL static module-contract scan: lowercase automatic trait names may not select module API"
    cat "$probe_dir/lowercase-guard-scan"
    exit 1
fi

find_c_objects() {
    find "$1" -type f \( \
        -name "libsecp256k1.o" -o \
        -name "libsecp256k1.c.o" -o \
        -name "secp256k1.o" -o \
        -name "secp256k1.c.o" \
    \) -print 2>/dev/null | sort
}

contains_trait() {
    case ",$1," in
        *",$2,"*) return 0 ;;
        *) return 1 ;;
    esac
}

expected_trait_condition() {
    local module="$1" traits="$2"

    # An empty selection means the default trait set. Unlike the uppercase
    # module contract, these automatic conditions always describe the real
    # trait selection, including on compilers covered by the fallback.
    case "$module" in
        ecdh|musig|recovery|schnorrsig)
            [ -z "$traits" ] && return 0
            ;;
    esac

    case "$module" in
        ecdh)
            contains_trait "$traits" ecdh
            ;;
        ellswift)
            contains_trait "$traits" ellswift
            ;;
        musig)
            contains_trait "$traits" musig
            ;;
        recovery)
            contains_trait "$traits" recovery
            ;;
        schnorrsig)
            # The musig package trait implies schnorrsig in Package.swift.
            contains_trait "$traits" schnorrsig || contains_trait "$traits" musig
            ;;
        uint256)
            contains_trait "$traits" uint256
            ;;
        *)
            return 1
            ;;
    esac
}

expected_module() {
    local module="$1" traits="$2"

    # ADR 0011's bounded Swift 6.2 fallback widens the four default C modules:
    # correct default linking takes precedence over narrowing them on Xcode
    # 26.0–26.2-era compilers. Opt-in ellswift is in neither set.
    case "$module" in
        ecdh|musig|recovery|schnorrsig)
            [ "$compiler_mode" = "affected" ] && return 0
            ;;
    esac

    expected_trait_condition "$module" "$traits"
}

symbol_present() {
    local object="$1" symbol="$2" nm_output

    if ! nm_output=$(nm -g --defined-only "$object" 2>&1); then
        echo "nm inspection failed for $object:" >&2
        printf '%s\n' "$nm_output" >&2
        return 2
    fi
    grep -Eq "[[:space:]]_?${symbol}$" <<<"$nm_output"
}

require_symbol() {
    local object="$1" module="$2" symbol="$3" traits="$4" label="$5"
    local expectation actual symbol_status=0

    if expected_module "$module" "$traits"; then
        expectation=present
    else
        expectation=absent
    fi

    symbol_present "$object" "$symbol" || symbol_status=$?
    case "$symbol_status" in
        0)
            actual=present
            ;;
        1)
            actual=absent
            ;;
        *)
            echo "FAIL $label: could not inspect $module symbol $symbol in $object (traits='${traits:-default}', compiler=$compiler_mode)"
            failures=$((failures + 1))
            return
            ;;
    esac

    if [ "$actual" != "$expectation" ]; then
        echo "FAIL $label: $module symbol $symbol is $actual, expected $expectation in $object (traits='${traits:-default}', compiler=$compiler_mode)"
        failures=$((failures + 1))
    fi
}

swift_define_present() {
    local target_description="$1" define="$2"

    grep -Fq -- "\"-D$define\"" <<<"$target_description"
}

require_swift_define() {
    local target_description="$1" module="$2" define="$3" traits="$4" label="$5"
    local expectation actual

    if expected_module "$module" "$traits"; then
        expectation=present
    else
        expectation=absent
    fi

    if swift_define_present "$target_description" "$define"; then
        actual=present
    else
        actual=absent
    fi

    if [ "$actual" != "$expectation" ]; then
        echo "FAIL $label: Swift define $define is $actual, expected $expectation (traits='${traits:-default}', compiler=$compiler_mode)"
        failures=$((failures + 1))
    fi
}

require_swift_trait_condition() {
    local target_description="$1" module="$2" traits="$3" label="$4"
    local expectation actual

    if expected_trait_condition "$module" "$traits"; then
        expectation=present
    else
        expectation=absent
    fi

    if swift_define_present "$target_description" "$module"; then
        actual=present
    else
        actual=absent
    fi

    if [ "$actual" != "$expectation" ]; then
        echo "FAIL $label: Swift trait condition $module is $actual, expected $expectation (traits='${traits:-default}', compiler=$compiler_mode)"
        failures=$((failures + 1))
    fi
}

run_case() {
    local label="$1" traits="$2"

    # Force every amalgamated C object variant to be recreated. A no-op build
    # must never let a symbol measurement come from the prior trait selection.
    # The generated description is per-selection state too: deleting it makes
    # the missing-description check prove SwiftPM regenerated it for this case.
    find "$scratch_path" -type f \( \
        -name "secp256k1.o" -o \
        -name "secp256k1.c.o" -o \
        -name "libsecp256k1.o" -o \
        -name "libsecp256k1.c.o" -o \
        -name "liblibsecp256k1.a" \
    \) -delete 2>/dev/null || true
    find "$scratch_path" -type f -path '*/debug/description.json' -delete 2>/dev/null || true

    local build_log test_log rc=0
    build_log=$(mktemp "$probe_dir/swift-build.XXXXXX")
    test_log=$(mktemp "$probe_dir/swift-test.XXXXXX")

    if [ -n "$traits" ]; then
        swift build --build-system native --scratch-path "$scratch_path" --target P256K --traits "$traits" >"$build_log" 2>&1 || rc=$?
    else
        swift build --build-system native --scratch-path "$scratch_path" --target P256K >"$build_log" 2>&1 || rc=$?
    fi

    if [ "$rc" -ne 0 ]; then
        echo "FAIL $label: swift build --target P256K failed (exit $rc) — compiler output follows"
        cat "$build_log"
        failures=$((failures + 1))
        return
    fi

    local failures_before=$failures
    local description_json swift_target_description
    description_json=$(find "$scratch_path" -type f -path '*/debug/description.json' -print 2>/dev/null | sort | head -n 1)

    if [ -z "$description_json" ]; then
        echo "FAIL $label: SwiftPM build description not found after successful target build"
        failures=$((failures + 1))
    elif ! swift_target_description=$(awk '
        /^    "C\.P256K-/ { in_target = 1 }
        in_target { print }
        in_target && /^    \},?$/ { in_target = 0 }
    ' "$description_json"); then
        echo "FAIL $label: could not inspect SwiftPM build description at $description_json"
        failures=$((failures + 1))
    elif [ -z "$swift_target_description" ]; then
        echo "FAIL $label: P256K target not found in SwiftPM build description at $description_json"
        failures=$((failures + 1))
    else
        require_swift_define "$swift_target_description" ecdh ENABLE_MODULE_ECDH "$traits" "$label"
        require_swift_define "$swift_target_description" ellswift ENABLE_MODULE_ELLSWIFT "$traits" "$label"
        require_swift_define "$swift_target_description" musig ENABLE_MODULE_MUSIG "$traits" "$label"
        require_swift_define "$swift_target_description" recovery ENABLE_MODULE_RECOVERY "$traits" "$label"
        require_swift_define "$swift_target_description" schnorrsig ENABLE_MODULE_SCHNORRSIG "$traits" "$label"
        require_swift_define "$swift_target_description" uint256 ENABLE_UINT256 "$traits" "$label"
        require_swift_trait_condition "$swift_target_description" ecdh "$traits" "$label"
        require_swift_trait_condition "$swift_target_description" ellswift "$traits" "$label"
        require_swift_trait_condition "$swift_target_description" musig "$traits" "$label"
        require_swift_trait_condition "$swift_target_description" recovery "$traits" "$label"
        require_swift_trait_condition "$swift_target_description" schnorrsig "$traits" "$label"
        require_swift_trait_condition "$swift_target_description" uint256 "$traits" "$label"
    fi

    local c_objects object_count=0 c_object
    c_objects=$(find_c_objects "$scratch_path")
    while IFS= read -r c_object; do
        [ -n "$c_object" ] || continue
        object_count=$((object_count + 1))
        require_symbol "$c_object" ecdh secp256k1_ecdh "$traits" "$label"
        require_symbol "$c_object" ellswift secp256k1_ellswift_create "$traits" "$label"
        require_symbol "$c_object" musig secp256k1_musig_nonce_gen "$traits" "$label"
        require_symbol "$c_object" recovery secp256k1_ecdsa_sign_recoverable "$traits" "$label"
        require_symbol "$c_object" schnorrsig secp256k1_schnorrsig_sign32 "$traits" "$label"
    done <<< "$c_objects"

    if [ "$object_count" -eq 0 ]; then
        echo "FAIL $label: amalgamated secp256k1 object not found after successful target build"
        failures=$((failures + 1))
    fi

    rc=0
    if [ -n "$traits" ]; then
        swift test --build-system native --scratch-path "$scratch_path" --traits "$traits" >"$test_log" 2>&1 || rc=$?
    else
        swift test --build-system native --scratch-path "$scratch_path" >"$test_log" 2>&1 || rc=$?
    fi

    if [ "$rc" -ne 0 ]; then
        echo "FAIL $label: swift test failed (exit $rc) — compiler output follows"
        cat "$test_log"
        failures=$((failures + 1))
    fi

    if [ "$failures" -eq "$failures_before" ]; then
        echo "PASS $label: Swift defines/trait conditions matched, tests linked, and $object_count C object module set(s) matched traits='${traits:-default}'"
    else
        echo "CHECKED $label: target or test build passed; failures reported above"
    fi
}

run_case "ecdh only" "ecdh"
run_case "ellswift only" "ellswift"
run_case "recovery only" "recovery"
run_case "schnorrsig only" "schnorrsig"
run_case "musig only (implies schnorrsig)" "musig"
run_case "uint256 only" "uint256"
run_case "default traits" ""
run_case "all module traits explicit" "ecdh,ellswift,musig,recovery,schnorrsig,uint256"

if [ "$failures" -eq 0 ]; then
    exit 0
fi
exit 1
