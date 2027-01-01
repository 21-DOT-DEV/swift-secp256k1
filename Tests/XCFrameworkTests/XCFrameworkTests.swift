//
//  XCFrameworkTests.swift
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

struct XCFrameworkTestSuite {
    @Test("Compressed Key pair test with raw data")
    func compressedKeypairImplementationWithRaw() throws {
        let expectedPrivateKey = "7da12cc39bb4189ac72d34fc2225df5cf36aaacdcac7e5a43963299bc8d888ed"
        let expectedPublicKey = "023521df7b94248ffdf0d37f738a4792cc3932b6b1b89ef71cddde8251383b26e7"
        let privateKeyBytes = try expectedPrivateKey.bytes
        let privateKey = try P256K.Signing.PrivateKey(dataRepresentation: privateKeyBytes)

        #expect(String(bytes: privateKey.dataRepresentation) == expectedPrivateKey)
        #expect(String(bytes: privateKey.publicKey.dataRepresentation) == expectedPublicKey)
    }

    @Test("ECDH key agreement uses the shipped framework")
    func ecdhModuleIsPresent() throws {
        let first = try P256K.KeyAgreement.PrivateKey()
        let second = try P256K.KeyAgreement.PrivateKey()

        #expect(first.sharedSecretFromKeyAgreement(with: second.publicKey) == second.sharedSecretFromKeyAgreement(with: first.publicKey))
    }

    @Test("Schnorr signing uses the shipped framework")
    func schnorrModuleIsPresent() throws {
        let message = Data(repeating: 4, count: 32)
        let privateKey = try P256K.Schnorr.PrivateKey()
        let signature = try privateKey.signature(message: message)

        #expect(privateKey.xonly.isValid(signature, for: message))
    }

    @Test("MuSig key aggregation uses the shipped framework")
    func muSigModuleIsPresent() throws {
        let signer = try P256K.Schnorr.PrivateKey()
        let aggregate = try P256K.MuSig.aggregate([signer.publicKey])

        #expect(aggregate.xonly.dataRepresentation.count == 32)
    }

    @Test("Recoverable ECDSA uses the shipped framework")
    func recoveryModuleIsPresent() throws {
        let message = Data("xcframework recovery".utf8)
        let privateKey = try P256K.Recovery.PrivateKey()
        let signature = privateKey.signature(for: message)
        let recovered = try P256K.Recovery.PublicKey(message, signature: signature)

        #expect(recovered.dataRepresentation == privateKey.publicKey.dataRepresentation)
    }

    @Test("UInt256 arithmetic uses the shipped framework")
    func uint256ModuleIsPresent() {
        if #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) {
            let lhs: UInt256 = 1
            let rhs: UInt256 = 2

            #expect(lhs + rhs == 3)
        }
    }
}
