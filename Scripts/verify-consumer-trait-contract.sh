#!/bin/bash
# verify-consumer-trait-contract.sh — proves that downstream packages, not
# merely this package's own tests, can link and execute a narrowed-trait
# consumer and the default-trait control (ADR 0011). The control exercises
# one API from each default module rather than merely creating a key pair.
#
# This is the old-toolchain validation entry point: the package can compile
# itself while still dropping trait-conditional settings in Xcode's package
# integration, so the matrix in apple-builds.yml runs this script on the
# supported floor and boundary Xcodes.
#
# Usage: Scripts/verify-consumer-trait-contract.sh   (run from the repository root)
# Exit:  0 = both consumers built, linked, and executed; 1 = failure.

set -euo pipefail
cd "$(dirname "$0")/.."

repo_root=$PWD
repo_root_swift_string=$(printf '%s' "$repo_root" | sed 's/\\/\\\\/g; s/"/\\"/g')
package_identity=$(basename "$repo_root")
package_identity=${package_identity%.git}
package_identity=$(printf '%s' "$package_identity" | tr '[:upper:]' '[:lower:]')
package_identity_swift_string=$(printf '%s' "$package_identity" | sed 's/\\/\\\\/g; s/"/\\"/g')
probe_dir=$(mktemp -d)
trap 'rm -rf "$probe_dir"' EXIT
failures=0

write_consumer() {
    local directory="$1" name="$2" trait_suffix="$3" module_probe="$4"

    mkdir -p "$directory/Sources/$name"
    cat >"$directory/Package.swift" <<EOF
// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "$name",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(path: "$repo_root_swift_string"$trait_suffix)
    ],
    targets: [
        .executableTarget(
            name: "$name",
            dependencies: [.product(name: "P256K", package: "$package_identity_swift_string")]
        )
    ],
    swiftLanguageModes: [.v6]
)
EOF

    if [[ "$module_probe" == "default" ]]; then
        cat >"$directory/Sources/$name/main.swift" <<'EOF'
import Foundation
import P256K

let first = try P256K.KeyAgreement.PrivateKey()
let second = try P256K.KeyAgreement.PrivateKey()
precondition(
    first.sharedSecretFromKeyAgreement(with: second.publicKey)
        == second.sharedSecretFromKeyAgreement(with: first.publicKey)
)

let message = Data(repeating: 4, count: 32)
let schnorrKey = try P256K.Schnorr.PrivateKey()
let schnorrSignature = try schnorrKey.signature(message: message)
precondition(schnorrKey.xonly.isValid(schnorrSignature, for: message))

let aggregate = try P256K.MuSig.aggregate([schnorrKey.publicKey])
precondition(aggregate.xonly.dataRepresentation.count == 32)

let recoveryKey = try P256K.Recovery.PrivateKey()
let recoverySignature = recoveryKey.signature(for: message)
let recoveredKey = try P256K.Recovery.PublicKey(message, signature: recoverySignature)
precondition(recoveredKey.dataRepresentation == recoveryKey.publicKey.dataRepresentation)
print("default-modules-ok")
EOF
    else
        cat >"$directory/Sources/$name/main.swift" <<'EOF'
import P256K

let first = try P256K.KeyAgreement.PrivateKey()
let second = try P256K.KeyAgreement.PrivateKey()
precondition(
    first.sharedSecretFromKeyAgreement(with: second.publicKey)
        == second.sharedSecretFromKeyAgreement(with: first.publicKey)
)
print("ecdh-ok")
EOF
    fi
}

run_consumer() {
    local label="$1" name="$2" trait_suffix="$3" module_probe="$4" marker="$5"
    local directory="$probe_dir/$name"
    local swift_log xcode_log rc=0

    write_consumer "$directory" "$name" "$trait_suffix" "$module_probe"
    swift_log=$(mktemp "$probe_dir/swift-run.XXXXXX")
    xcode_log=$(mktemp "$probe_dir/xcodebuild.XXXXXX")

    if (cd "$directory" && swift run >"$swift_log" 2>&1); then
        if grep -qxF "$marker" "$swift_log"; then
            echo "PASS $label: swift consumer linked and executed"
        else
            echo "FAIL $label: swift consumer exited successfully without its execution marker — output follows"
            cat "$swift_log"
            failures=1
        fi
    else
        rc=$?
        echo "FAIL $label: swift consumer failed (exit $rc) — output follows"
        cat "$swift_log"
        failures=1
    fi

    rc=0
    if (cd "$directory" && xcodebuild -skipMacroValidation build -scheme "$name" -destination 'platform=macOS' -derivedDataPath "$directory/DerivedData" CODE_SIGNING_ALLOWED=NO -quiet >"$xcode_log" 2>&1); then
        echo "PASS $label: xcodebuild consumer linked for macOS"
    else
        rc=$?
        echo "FAIL $label: xcodebuild consumer failed (exit $rc) — output follows"
        cat "$xcode_log"
        failures=1
    fi
}

run_consumer "narrowed ecdh consumer" "NarrowedEcdhConsumer" ', traits: ["ecdh"]' "narrowed" "ecdh-ok"
run_consumer "default-trait consumer" "DefaultTraitConsumer" '' "default" "default-modules-ok"

exit $failures
