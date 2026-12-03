//
//  PKCS8PrivateKey.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Modifications Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//
//
//  NOTICE: THIS FILE HAS BEEN MODIFIED BY Timechain Software Initiative, Inc.
//  UNDER COMPLIANCE WITH THE APACHE 2.0 LICENSE FROM THE
//  ORIGINAL WORK OF THE COMPANY Apple Inc.
//
//  THE FOLLOWING IS THE COPYRIGHT OF THE ORIGINAL DOCUMENT:
//
//
//===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftCrypto open source project
//
// Copyright (c) 2019-2020 Apple Inc. and the SwiftCrypto project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.md for the list of SwiftCrypto project authors
//
// SPDX-License-Identifier: Apache-2.0
//
//===----------------------------------------------------------------------===//
#if CRYPTO_IN_SWIFTPM && !CRYPTO_IN_SWIFTPM_FORCE_BUILD_API
    @_exported import CryptoKit
#else
    #if CRYPTOKIT_NO_ACCESS_TO_FOUNDATION
        import SwiftSystem
    #else
        #if canImport(FoundationEssentials)
            import FoundationEssentials
        #else
            import Foundation
        #endif
    #endif

    @available(macOS 10.15, iOS 13, watchOS 6, tvOS 13, macCatalyst 13, visionOS 1.0, *)
    extension ASN1 {
        /// A PKCS#8 private key is one of two formats, depending on the version:
        ///
        /// For PKCS#8 we need the following for the private key:
        ///
        /// PrivateKeyInfo ::= SEQUENCE {
        ///   version                   Version,
        ///   privateKeyAlgorithm       PrivateKeyAlgorithmIdentifier,
        ///   privateKey                PrivateKey,
        ///   attributes           [0]  IMPLICIT Attributes OPTIONAL }
        ///
        /// Version ::= INTEGER
        ///
        /// PrivateKeyAlgorithmIdentifier ::= AlgorithmIdentifier
        ///
        /// PrivateKey ::= OCTET STRING
        ///
        /// Attributes ::= SET OF Attribute
        ///
        /// We disregard the attributes because we don't support them anyway.
        ///
        /// The private key octet string contains (surprise!) a SEC1-encoded private key! So we recursively invoke the
        /// ASN.1 parser and go again.
        struct PKCS8PrivateKey: ASN1ImplicitlyTaggable {
            static var defaultIdentifier: ASN1.ASN1Identifier {
                .sequence
            }

            var algorithm: RFC5480AlgorithmIdentifier

            var privateKey: ASN1.SEC1PrivateKey

            init(asn1Encoded rootNode: ASN1.ASN1Node, withIdentifier identifier: ASN1.ASN1Identifier) throws(CryptoKitMetaError) {
                self = try ASN1.sequence(rootNode, identifier: identifier) { nodes throws(CryptoKitMetaError) in
                    let version = try Int(asn1Encoded: &nodes)
                    guard version == 0 else {
                        throw error(CryptoKitASN1Error.invalidASN1Object)
                    }

                    let algorithm = try ASN1.RFC5480AlgorithmIdentifier(asn1Encoded: &nodes)
                    let privateKeyBytes = try ASN1.ASN1OctetString(asn1Encoded: &nodes)

                    // We ignore the attribute values, but consume the implicit SET OF
                    // and validate each attribute's generic shape.
                    try Self.consumeImplicitAttributes(from: &nodes)

                    let sec1PrivateKeyNode = try ASN1.parse(privateKeyBytes.bytes)
                    let sec1PrivateKey = try ASN1.SEC1PrivateKey(asn1Encoded: sec1PrivateKeyNode)
                    if let innerAlgorithm = sec1PrivateKey.algorithm, innerAlgorithm != algorithm {
                        throw error(CryptoKitASN1Error.invalidASN1Object)
                    }

                    return try .init(algorithm: algorithm, privateKey: sec1PrivateKey)
                }
            }

            /// Consumes the optional `[0] IMPLICIT Attributes` field.
            ///
            /// Attributes are a SET OF Attribute. IMPLICIT tagging replaces the SET OF
            /// tag with constructed context-specific tag 0, leaving each Attribute as a
            /// direct child. The values themselves are extensible and intentionally unused
            /// here, but each attribute still has the X.501 shape
            /// `SEQUENCE { type OBJECT IDENTIFIER, values SET OF ANY }`.
            private static func consumeImplicitAttributes(
                from nodes: inout ASN1.ASN1NodeCollection.Iterator
            ) throws(CryptoKitMetaError) {
                var remainingNodes = nodes
                guard let attributesNode = remainingNodes.next() else {
                    return
                }

                let implicitAttributesIdentifier = ASN1.ASN1Identifier(
                    tagWithNumber: 0,
                    tagClass: .contextSpecific,
                    constructed: true
                )
                guard attributesNode.identifier == implicitAttributesIdentifier else {
                    return
                }

                guard case let .constructed(attributes) = attributesNode.content else {
                    throw error(CryptoKitASN1Error.invalidASN1Object)
                }
                for attribute in attributes {
                    try validateAttribute(attribute)
                }
                nodes = remainingNodes
            }

            /// Validates the required shape of one X.501 Attribute without interpreting
            /// its values or extensibility fields.
            private static func validateAttribute(_ attributeNode: ASN1.ASN1Node) throws(CryptoKitMetaError) {
                guard attributeNode.identifier == .sequence,
                      case let .constructed(fields) = attributeNode.content else {
                    throw error(CryptoKitASN1Error.invalidASN1Object)
                }

                var fieldIterator = fields.makeIterator()
                _ = try ASN1.ASN1ObjectIdentifier(asn1Encoded: &fieldIterator)
                guard let valuesNode = fieldIterator.next(), valuesNode.identifier == .set else {
                    throw error(CryptoKitASN1Error.invalidASN1Object)
                }
            }

            private init(algorithm: ASN1.RFC5480AlgorithmIdentifier, privateKey: ASN1.SEC1PrivateKey) throws(CryptoKitMetaError) {
                self.privateKey = privateKey
                self.algorithm = algorithm
            }

            init(algorithm: ASN1.RFC5480AlgorithmIdentifier, privateKey: [UInt8], publicKey: [UInt8]) {
                self.algorithm = algorithm

                // We nil out the private key here. I don't really know why we do this, but OpenSSL does, and it seems
                // safe enough to do: it certainly avoids the possibility of disagreeing on what it is!
                self.privateKey = ASN1.SEC1PrivateKey(privateKey: privateKey, algorithm: nil, publicKey: publicKey)
            }

            func serialize(into coder: inout ASN1.Serializer, withIdentifier identifier: ASN1.ASN1Identifier) throws(CryptoKitMetaError) {
                try coder.appendConstructedNode(identifier: identifier) { coder throws(CryptoKitMetaError) in
                    try coder.serialize(0) // version
                    try coder.serialize(self.algorithm)

                    // Here's a weird one: we recursively serialize the private key, and then turn the bytes into an octet string.
                    var subCoder = ASN1.Serializer()
                    try subCoder.serialize(self.privateKey)
                    let serializedKey = ASN1.ASN1OctetString(contentBytes: subCoder.serializedBytes[...])

                    try coder.serialize(serializedKey)
                }
            }
        }
    }

#endif // Linux or !SwiftPM
