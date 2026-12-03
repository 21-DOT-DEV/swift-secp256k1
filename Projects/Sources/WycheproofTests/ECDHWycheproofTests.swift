//
//  ECDHWycheproofTests.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

import Foundation
import P256K
import Testing

/// Wycheproof ECDH test vectors for secp256k1
@Suite("Wycheproof ECDH")
struct ECDHWycheproofTests {
    /// Loaded test file
    let testFile: WycheproofECDH

    init() throws {
        let loader = TestVectorLoader<WycheproofECDH>(bundle: Bundle.module)
        self.testFile = try loader.load(from: "ecdh_secp256k1_test")
    }

    @Test("All ECDH vectors pass")
    func allECDHVectors() {
        #expect(!testFile.testGroups.isEmpty, "No ECDH test groups loaded")

        var passed = 0
        var failed = 0

        for group in testFile.testGroups {
            for vector in group.tests {
                let result = testVector(vector)
                let expected = shouldPass(vector: vector)

                if result == expected {
                    passed += 1
                } else {
                    failed += 1
                }

                let expectedOutcome = expected ? "acceptance" : "rejection"
                #expect(
                    result == expected,
                    "tcId=\(vector.tcId): expected \(expectedOutcome), Wycheproof verdict \(vector.result); comment: \(vector.comment)"
                )
            }
        }

        print("ECDH Results: \(passed) passed, \(failed) failed")
    }

    @Test("Valid ECDH vectors succeed")
    func validVectors() {
        let validVectors = testFile.testGroups.flatMap { $0.tests }.filter { $0.result == .valid }
        #expect(!validVectors.isEmpty, "No valid ECDH vectors found")

        for vector in validVectors {
            let result = testVector(vector)
            #expect(result, "Valid vector tcId=\(vector.tcId) should pass: \(vector.comment)")
        }
    }

    @Test("Invalid ECDH vectors are rejected")
    func invalidVectors() {
        let invalidVectors = testFile.testGroups.flatMap { $0.tests }.filter { $0.result == .invalid }
        #expect(!invalidVectors.isEmpty, "No invalid ECDH vectors found")

        for vector in invalidVectors {
            let result = testVector(vector)
            #expect(!result, "Invalid vector tcId=\(vector.tcId) should fail: \(vector.comment)")
        }
    }

    @Test("Acceptable-vector flags have explicit local policy")
    func acceptableVectorFlagsHaveExplicitPolicy() {
        let acceptableFlagSets = Set(testFile.testGroups.flatMap { $0.tests }.filter { $0.result == .acceptable }.map { Set($0.flags) })
        let recognizedFlagSets: Set<Set<String>> = [
            ["InvalidAsn"],
            ["CompressedPublic", "CompressedPoint"],
            ["WrongOrder", "UnusedParam", "UnnamedCurve"],
            ["ModifiedGenerator", "UnusedParam", "UnnamedCurve"],
            ["ModifiedCofactor", "UnusedParam", "UnnamedCurve"],
            ["Modified curve parameter", "UnusedParam", "UnnamedCurve"]
        ]
        let unclassifiedFlagSets = acceptableFlagSets.subtracting(recognizedFlagSets)

        #expect(unclassifiedFlagSets.isEmpty, "Unclassified acceptable-vector flag sets: \(unclassifiedFlagSets)")
    }

    @Test("Unnamed-curve public keys are rejected")
    func unnamedCurveVectorsRejected() throws {
        let unnamedCurveVectors = testFile.testGroups.flatMap { $0.tests }.filter { $0.flags.contains("UnnamedCurve") }
        #expect(!unnamedCurveVectors.isEmpty, "No unnamed-curve ECDH vectors found")

        for vector in unnamedCurveVectors {
            let derBytes = try vector.public.bytes
            #expect(
                throws: CryptoKitASN1Error.invalidASN1Object,
                "Unnamed-curve vector tcId=\(vector.tcId) should be rejected: \(vector.comment)"
            ) {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("Wrong-curve public keys are rejected")
    func wrongCurveVectorsRejected() throws {
        let wrongCurveVectors = testFile.testGroups.flatMap { $0.tests }.filter { $0.flags.contains("WrongCurve") }
        #expect(!wrongCurveVectors.isEmpty, "No wrong-curve ECDH vectors found")

        for vector in wrongCurveVectors {
            let derBytes = try vector.public.bytes
            #expect("Wrong-curve vector tcId=\(vector.tcId) should be rejected: \(vector.comment)") {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: derBytes)
            } throws: { error in
                if let asn1Error = error as? CryptoKitASN1Error {
                    return asn1Error == .invalidASN1Object
                }
                if let keyError = error as? secp256k1Error {
                    return keyError == .underlyingCryptoError
                }
                return false
            }
        }
    }

    @Test("Malformed-ASN1 public keys are rejected")
    func invalidASN1VectorsRejected() throws {
        let invalidASN1Vectors = testFile.testGroups.flatMap { $0.tests }.filter { $0.flags.contains("InvalidAsn") }
        #expect(!invalidASN1Vectors.isEmpty, "No malformed-ASN1 ECDH vectors found")

        for vector in invalidASN1Vectors {
            let derBytes = vector.public.isEmpty ? [] : try vector.public.bytes
            #expect(throws: (any Error).self, "Malformed-ASN1 vector tcId=\(vector.tcId) should be rejected: \(vector.comment)") {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: derBytes)
            }
        }
    }

    // MARK: - Private Helpers

    private func shouldPass(vector: ECDHTestVector) -> Bool {
        let policyRejectFlags: Set = ["InvalidAsn", "WrongCurve", "UnnamedCurve"]

        if !Set(vector.flags).isDisjoint(with: policyRejectFlags) {
            return false
        }

        return vector.result != .invalid
    }

    private func testVector(_ vector: ECDHTestVector) -> Bool {
        do {
            let derBytes = try vector.public.bytes
            let publicKey = try P256K.KeyAgreement.PublicKey(derRepresentation: derBytes)

            let privateKeyBytes = try normalizePrivateKey(hex: vector.private)
            let expectedShared = try vector.shared.bytes

            let privateKey = try P256K.KeyAgreement.PrivateKey(dataRepresentation: privateKeyBytes)
            let sharedSecret = privateKey.sharedSecretFromKeyAgreement(with: publicKey, format: .compressed)

            // libsecp256k1 returns compressed format: version byte + x-coordinate
            // Wycheproof expects just the x-coordinate (32 bytes)
            let computedX = Array(sharedSecret.bytes.dropFirst())

            return computedX == expectedShared
        } catch {
            return false
        }
    }

    private func normalizePrivateKey(hex: String) throws -> [UInt8] {
        var bytes = try hex.bytes
        if bytes.count == 33, bytes[0] == 0x00 {
            bytes = Array(bytes.dropFirst())
        }
        if bytes.count < 32 {
            bytes = [UInt8](repeating: 0, count: 32 - bytes.count) + bytes
        }
        return bytes
    }
}
