#!/bin/bash
# verify-table-profiles.sh — proves which multiplication lookup tables each
# table-profile trait combination actually compiles, by measuring the
# resulting object files rather than trusting build flags (ADR 0009).
#
# Why measurement: the profile override relies on compile-definition ordering
# (last-wins macro redefinition), which SwiftPM does not document as a
# contract. If ordering ever breaks, the wrong tables compile silently —
# sizes here are orders of magnitude apart, so the failure cannot hide.
#
# Usage: Scripts/verify-table-profiles.sh   (run from the repository root)
# Exit:  0 = every combination compiled the expected tables; 1 = mismatch.

set -euo pipefail
cd "$(dirname "$0")/.."

obj_bytes() {
    # macOS stat vs GNU stat
    stat -f%z "$1" 2>/dev/null || stat -c%s "$1" 2>/dev/null || echo 0
}

find_obj() {
    # SwiftPM's native backend (Swift 6.1–6.3) emits <source>.c.o under
    # .build/<triple>/; the SwiftBuild backend (Swift 6.4+) emits <source>.o
    # under .build/out. check() deletes every match before each build, so the
    # object this run compiled is normally the only one — newest-first is
    # belt-and-braces, not the mechanism that guarantees freshness.
    local hits
    hits=$(find .build -type f \( -name "$1.o" -o -name "$1.c.o" \) 2>/dev/null)
    [ -z "$hits" ] && return 0
    echo "$hits" | xargs ls -t 2>/dev/null | head -1
}

ecmult_size() {
    local obj
    obj=$(find_obj precomputed_ecmult)
    [ -n "$obj" ] && obj_bytes "$obj" || echo 0
}

gen_size() {
    local obj
    obj=$(find_obj precomputed_ecmult_gen)
    [ -n "$obj" ] && obj_bytes "$obj" || echo 0
}

failures=0

check() {
    local label="$1" traits="$2" min_ecmult="$3" max_ecmult="$4" min_gen="$5" max_gen="$6"
    # Delete every matching object before building. A no-op build (flags
    # unchanged) does not rewrite its objects, so without this a newer object
    # left in a dirty tree by another configuration or backend could win the
    # newest-first pick and mismeasure. Deletion also forces recompilation,
    # leaving the just-compiled object as the only match.
    find .build -type f \( -name "precomputed_ecmult.o" -o -name "precomputed_ecmult.c.o" -o -name "precomputed_ecmult_gen.o" -o -name "precomputed_ecmult_gen.c.o" \) -delete 2>/dev/null || true
    # Capture the build log so a failed profile build reports compiler
    # diagnostics and a PASS/FAIL label instead of dying silently under set -e.
    local blog rc=0
    blog=$(mktemp)
    if [ -n "$traits" ]; then
        swift build --traits "default,$traits" >"$blog" 2>&1 || rc=$?
    else
        swift build >"$blog" 2>&1 || rc=$?
    fi
    if [ "$rc" -ne 0 ]; then
        echo "FAIL $label: build failed (exit $rc) — compiler output follows"
        cat "$blog"
        rm -f "$blog"
        failures=1
        return
    fi
    rm -f "$blog"
    local e g
    e=$(ecmult_size)
    g=$(gen_size)
    if [ "$e" -ge "$min_ecmult" ] && [ "$e" -le "$max_ecmult" ] && \
       [ "$g" -ge "$min_gen" ] && [ "$g" -le "$max_gen" ]; then
        echo "PASS $label: precomputed_ecmult.o=$e precomputed_ecmult_gen.o=$g"
    else
        echo "FAIL $label: precomputed_ecmult.o=$e (expected $min_ecmult..$max_ecmult) precomputed_ecmult_gen.o=$g (expected $min_gen..$max_gen)"
        failures=1
    fi
}

# Thresholds bracket the pure table sizes with wide margins for object-file
# metadata across toolchains: small window-8 tables are ~8 KiB, lite window-4
# tables ~512 B, performance window-15 tables ~1 MiB; comb tables are ~2 KiB
# (small/lite) or ~86 KiB (performance).
check "default (small)"        ""                  9500   40000  3000  20000
check "performanceTables"      "performanceTables" 900000 1200000 60000 130000
check "liteTables"             "liteTables"        1500   8500   3000  20000

# Both profiles together are not an error: liteTables wins by documented
# precedence (ADR 0009), so the pair must build and produce lite tables.
check "precedence: both profiles" "performanceTables,liteTables" 1500 8500 3000 20000

# Leave the tree in the default configuration.
swift build >/dev/null 2>&1 || true

exit $failures
