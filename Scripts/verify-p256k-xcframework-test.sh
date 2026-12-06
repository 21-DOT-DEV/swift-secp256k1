#!/usr/bin/env bash
# verify-p256k-xcframework-test.sh — self-test for the simulator leg of Scripts/verify-p256k-xcframework.sh: fault
# retry, rescan, the re-staging wait, and simulator ownership. Each case runs the verifier against a hollow one-slice
# artifact with xcrun, xcodebuild, swift and nm stubbed on PATH. The stubs answer simctl from a fixture device list,
# play back one canned result-bundle summary per test run, and log the simctl calls that change state, so the cases
# need neither Xcode nor a simulator. Summaries carry the failure texts real bundles recorded.
#
# usage: verify-p256k-xcframework-test.sh [substring] — no args runs every case; an arg runs only cases whose name
# contains it.
# Exit: 0 every selected case passed · 1 any case failed · 2 the suite couldn't run.
set -euo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
SCRIPT=$HERE/verify-p256k-xcframework.sh
[[ -f "$SCRIPT" ]] || {
    echo "error: verifier not found at $SCRIPT" >&2
    exit 2
}
command -v jq >/dev/null || {
    echo "error: jq required" >&2
    exit 2
}
ONLY=${1:-}

T=$(mktemp -d "${TMPDIR:-/tmp}/verify-p256k-xcframework-test.XXXXXX") || exit 2
trap 'rm -rf "$T"' EXIT

# Stubs. The verifier cd's into its scratch consumer, so every path here is absolute. STUB_DIR is the case directory:
# devices.json (simctl list), devices-after-scan.json (swapped in by scan-and-mount), images.json (simctl runtime list;
# none means no images) or runtime-list-fails (makes it fail), runs (one "<exit> <summary> [crash-report]" line per
# test run; crash-report makes the run leave an xctest crash report), and calls.log. sleep only logs, so a settle wait
# costs nothing. HOME is the case directory, so crash reports land there.
mkdir -p "$T/bin"
cat >"$T/bin/xcrun" <<'EOF'
#!/bin/bash
d=$STUB_DIR
case "$*" in
"--sdk "*" --show-sdk-version") echo 27.0 ;;
"simctl list --json") cat "$d/devices.json" ;;
"simctl runtime list -j")
    if [[ -f "$d/runtime-list-fails" ]]; then
        echo "stub: runtime list unavailable" >&2
        exit 1
    fi
    if [[ -f "$d/images.json" ]]; then cat "$d/images.json"; else echo '{}'; fi
    ;;
"simctl runtime scan-and-mount")
    echo scan-and-mount >>"$d/calls.log"
    if [[ -f "$d/devices-after-scan.json" ]]; then cp "$d/devices-after-scan.json" "$d/devices.json"; fi
    ;;
"simctl shutdown "*) echo "shutdown $3" >>"$d/calls.log" ;;
"xcresulttool get test-results summary --path "*) cat "$6/summary.json" ;;
*)
    echo "stub xcrun: unexpected call: $*" >&2
    exit 64
    ;;
esac
EOF
cat >"$T/bin/xcodebuild" <<'EOF'
#!/bin/bash
d=$STUB_DIR
[[ $1 == build-for-testing ]] && exit 0
[[ $1 == test-without-building ]] || {
    echo "stub xcodebuild: unexpected call: $*" >&2
    exit 64
}
while (($#)); do
    case $1 in
    -destination) echo "test $2" >>"$d/calls.log" ;;
    -resultBundlePath) bundle=$2 ;;
    esac
    shift
done
read -r rc summary report <"$d/runs" || {
    echo "stub xcodebuild: no scripted run left" >&2
    exit 64
}
tail -n +2 "$d/runs" >"$d/runs.next" && mv "$d/runs.next" "$d/runs"
mkdir -p "$bundle" && cp "$T_SUMMARIES/$summary.json" "$bundle/summary.json"
if [[ $report == crash-report ]]; then
    mkdir -p "$HOME/Library/Logs/DiagnosticReports" && : >"$HOME/Library/Logs/DiagnosticReports/xctest-run.ips"
fi
exit "$rc"
EOF
printf '#!/bin/bash\nexit 0\n' >"$T/bin/swift"
printf '#!/bin/bash\nexit 0\n' >"$T/bin/nm"
# shellcheck disable=SC2016 # expanded by the stub, not here
printf '#!/bin/bash\necho "sleep $1" >>"$STUB_DIR/calls.log"\n' >"$T/bin/sleep"
chmod +x "$T/bin/"*

# A one-slice artifact: the stubs never read the binary.
mkdir -p "$T/P256K.xcframework/ios-arm64_x86_64-simulator/P256K.framework"
: >"$T/P256K.xcframework/ios-arm64_x86_64-simulator/P256K.framework/P256K"

# Result-bundle summaries, as `xcresulttool get test-results summary --compact` writes them.
export T_SUMMARIES=$T/summaries
mkdir -p "$T_SUMMARIES"
failure() { # <testName> <failureText>
    jq -nc --arg name "$1" --arg text "$2" '{result: "Failed", totalTestCount: 1, passedTests: 0, failedTests: 1,
        testFailures: [{testName: $name, targetName: "XCFrameworkTests", failureText: $text}]}'
}
xctest_error='xctest (21674) encountered an error'
bootstrap='Early unexpected exit, operation never finished bootstrapping - no restart will be attempted.'
jq -nc '{result: "Passed", totalTestCount: 1, passedTests: 1, failedTests: 0, testFailures: []}' >"$T_SUMMARIES/pass.json"
# Every fault text a bundle recorded on fork CI (xcode-27 image 20261123, Xcode 27.0).
faults=(fault-term fault-kill fault-exit-0 fault-hung fault-channel fault-launchd-sim fault-runtime-bundle fault-boot-timeout)
failure "$xctest_error" "$bootstrap (Underlying Error: Test crashed with signal term before establishing connection.)" \
    >"$T_SUMMARIES/fault-term.json"
failure "$xctest_error" "$bootstrap (Underlying Error: Test crashed with signal kill while preparing to run tests.)" \
    >"$T_SUMMARIES/fault-kill.json"
failure "$xctest_error" "$bootstrap (Underlying Error: The test runner exited with code 0 before establishing connection.)" \
    >"$T_SUMMARIES/fault-exit-0.json"
failure "$xctest_error" 'The test runner hung before establishing connection.' >"$T_SUMMARIES/fault-hung.json"
failure "$xctest_error" 'Failed to establish communication with the test runner. (Underlying Error: Channel disconnected)' \
    >"$T_SUMMARIES/fault-channel.json"
runtime_root='/private/var/run/com.apple.security.cryptexd/mnt/tvOS_24J360/Library/Developer/CoreSimulator/Profiles/Runtimes/tvOS 27.0.simruntime/Contents/Resources/RuntimeRoot'
failure "$xctest_error" "Failed to prepare device 'Apple TV 4K (3rd generation) (at 1080p)' for impending launch. (Underlying Error: Unable to locate launchd_sim in $runtime_root: (
    \"/usr/appleinternal/sbin/launchd_sim.development\",
    \"/usr/local/sbin/launchd_sim.development\",
    \"/sbin/launchd_sim\",
    \"/usr/libexec/launchd_sim\"
))" >"$T_SUMMARIES/fault-launchd-sim.json"
failure "$xctest_error" 'Failed to install or launch the test runner. (Underlying Error: Unable to boot device because we cannot determine the runtime bundle. No such file or directory)' \
    >"$T_SUMMARIES/fault-runtime-bundle.json"
failure "$xctest_error" 'Failed to establish communication with the test runner. (Underlying Error: Timed out waiting 120 seconds for simulator to boot, current state is 1.)' \
    >"$T_SUMMARIES/fault-boot-timeout.json"
# Xcode 27.2, iOS 27.2 simulator: a C constructor linked into the test bundle calls abort().
failure "$xctest_error" 'The test runner crashed while preparing to run tests: xctest at static xctest.main()' \
    >"$T_SUMMARIES/load-crash.json"
# The wording a crash before connecting takes, with a signal the artifact would raise.
failure "$xctest_error" "$bootstrap (Underlying Error: Test crashed with signal abrt before establishing connection.)" \
    >"$T_SUMMARIES/abort-before-connect.json"
failure 'signVerify()' 'Expectation failed: Bool(false)' >"$T_SUMMARIES/test-failure.json"
# A real failure recorded beside a fault must still fail the leg.
jq -sc '.[0] + {testFailures: (map(.testFailures[]))}' "$T_SUMMARIES/fault-term.json" "$T_SUMMARIES/test-failure.json" \
    >"$T_SUMMARIES/fault-and-test-failure.json"

# Device lists, as `simctl list --json` writes them: one iOS 27.0 runtime with one iPhone in <state>, or none at all.
devices() { # <state>
    jq -nc --arg state "$1" '{runtimes: [{platform: "iOS", identifier: "com.apple.CoreSimulator.SimRuntime.iOS-27-0",
        version: "27.0", isAvailable: true, supportedDeviceTypes: [{}, {}]}],
        devices: {"com.apple.CoreSimulator.SimRuntime.iOS-27-0": [{udid: "SIM-1", name: "iPhone 17", state: $state,
        isAvailable: true}]}}'
}
no_devices='{"runtimes": [], "devices": {}}'
# Runtime disk images, as `simctl runtime list -j` writes them: one <platform> image in <state>.
images() { # <SDK name> <state>
    jq -nc --arg p "com.apple.platform.$1" --arg state "$2" '{"IMAGE-1": {platformIdentifier: $p, state: $state}}'
}

pass=0 fail=0
d='' rc=0 misses=()

# setup <case> <device list> <run>... — a fresh case directory with its device list and scripted test runs.
setup() {
    d=$T/cases/$1
    mkdir -p "$d"
    printf '%s\n' "$2" >"$d/devices.json"
    shift 2
    if (($#)); then printf '%s\n' "$@" >"$d/runs"; else : >"$d/runs"; fi
    : >"$d/calls.log"
    misses=()
}
# verify [VAR=value]... — the verifier under VERIFY_BASH (default: macOS /bin/bash 3.2, which runs it in the release
# pipelines) with the stubs first on PATH; CI is unset unless given.
verify() {
    rc=0
    env CI= "$@" STUB_DIR="$d" HOME="$d" PATH="$T/bin:$PATH" "${VERIFY_BASH:-/bin/bash}" "$SCRIPT" "$T/P256K.xcframework" \
        "iOS Simulator" >"$d/out" 2>&1 || rc=$?
}
want_exit() { ((rc == $1)) || misses+=("exit $rc, want $1"); }
want_output() { grep -qF -- "$1" "$d/out" || misses+=("output lacks: $1"); }
# A regex the fault list can't compile makes jq fail quietly into "not a fault"; its error is the only trace.
want_no_jq_error() { ! grep -q 'jq: error' "$d/out" || misses+=("jq reported an error"); }
want_calls() { # <count> <call log line>
    local n
    n=$(grep -cxF -- "$2" "$d/calls.log" || true)
    ((n == $1)) || misses+=("$n '$2' call(s), want $1")
}
verdict() {
    if ((${#misses[@]} == 0)); then
        pass=$((pass + 1))
        echo "ok   $1"
    else
        fail=$((fail + 1))
        echo "FAIL $1"
        printf '     %s\n' "${misses[@]}"
        sed 's/^/     | /' "$d/out"
    fi
}
selected() { [[ -z "$ONLY" || "$1" == *"$ONLY"* ]]; }

for fault in "${faults[@]}"; do
    name=$fault-retried-until-pass
    if selected "$name"; then
        setup "$name" "$(devices Shutdown)" "65 $fault" "65 $fault" "0 pass"
        verify
        want_exit 0
        want_calls 3 "test platform=iOS Simulator,id=SIM-1"
        want_output "retrying (run 3 of 3)"
        want_no_jq_error
        # Shut down before each retry and after the pass: this run booted it.
        want_calls 3 "shutdown SIM-1"
        verdict "$name"
    fi
done

name='fault-on-every-run-fails'
if selected $name; then
    setup $name "$(devices Shutdown)" "65 fault-term" "65 fault-term" "65 fault-term"
    verify
    want_exit 65
    want_calls 3 "test platform=iOS Simulator,id=SIM-1"
    want_output "failed before any test ran on all 3 runs"
    # Two before the retries, one from the exit trap.
    want_calls 3 "shutdown SIM-1"
    verdict $name
fi

for failed in test-failure fault-and-test-failure load-crash abort-before-connect; do
    name=$failed-not-retried
    if selected "$name"; then
        setup "$name" "$(devices Shutdown)" "65 $failed"
        verify
        want_exit 65
        want_calls 1 "test platform=iOS Simulator,id=SIM-1"
        want_no_jq_error
        # The exit trap shuts down the device this run booted.
        want_calls 1 "shutdown SIM-1"
        verdict "$name"
    fi
done

name='crash-report-overrides-fault-text'
if selected $name; then
    setup $name "$(devices Shutdown)" "65 fault-channel crash-report"
    verify
    want_exit 65
    want_calls 1 "test platform=iOS Simulator,id=SIM-1"
    want_output "xctest wrote a crash report during the run"
    verdict $name
fi

name='stale-crash-report-ignored'
if selected $name; then
    setup $name "$(devices Shutdown)" "65 fault-channel" "0 pass"
    mkdir -p "$d/Library/Logs/DiagnosticReports"
    touch -t 202001010000 "$d/Library/Logs/DiagnosticReports/xctest-old.ips"
    verify
    want_exit 0
    want_calls 2 "test platform=iOS Simulator,id=SIM-1"
    verdict $name
fi

name='rescan-on-ci'
if selected $name; then
    setup $name "$no_devices" "0 pass"
    devices Shutdown >"$d/devices-after-scan.json"
    verify CI=true
    want_exit 0
    want_calls 1 scan-and-mount
    verdict $name
fi

name='no-rescan-off-ci'
if selected $name; then
    setup $name "$no_devices"
    devices Shutdown >"$d/devices-after-scan.json"
    verify
    want_exit 1
    want_calls 0 scan-and-mount
    want_output "no available iPhone simulator"
    verdict $name
fi

name='already-booted-left-running'
if selected $name; then
    setup $name "$(devices Booted)" "65 fault-term" "0 pass"
    verify
    want_exit 0
    want_calls 2 "test platform=iOS Simulator,id=SIM-1"
    want_calls 0 "shutdown SIM-1"
    verdict $name
fi

name='already-booted-left-running-on-failure'
if selected $name; then
    setup $name "$(devices Booted)" "65 test-failure"
    verify
    want_exit 65
    want_calls 0 "shutdown SIM-1"
    verdict $name
fi

name='re-staging-image-waited-out'
if selected $name; then
    setup $name "$(devices Shutdown)" "0 pass"
    images iphonesimulator Deleting >"$d/images.json"
    verify
    want_exit 0
    want_output "iphonesimulator runtime images still re-staging after 120s"
    # settle_limit / settle_poll polls of 5 s each before the cap.
    want_calls 24 "sleep 5"
    verdict $name
fi

name='other-platform-image-not-waited-on'
if selected $name; then
    setup $name "$(devices Shutdown)" "0 pass"
    images appletvsimulator Copying >"$d/images.json"
    verify
    want_exit 0
    want_calls 0 "sleep 5"
    verdict $name
fi

name='unreadable-image-state-warns'
if selected $name; then
    setup $name "$(devices Shutdown)" "0 pass"
    : >"$d/runtime-list-fails"
    verify
    want_exit 0
    want_output "could not read runtime image states"
    want_output "stub: runtime list unavailable"
    verdict $name
fi

echo "$pass passed, $fail failed"
((fail == 0 && pass > 0)) || exit 1
