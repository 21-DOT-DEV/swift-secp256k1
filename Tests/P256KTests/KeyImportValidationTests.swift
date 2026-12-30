//
//  KeyImportValidationTests.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

import Foundation
@testable import P256K
import Testing

// swiftlint:disable line_length
/// Static test-only key containers. The private-key material in these fixtures is not a
/// user secret: it was generated throwaway with OpenSSL solely for input-validation
/// tests, then frozen as bytes so the tests are deterministic. Never reuse it.
private enum KeyImportFixture {
    static let opensslSecp256k1PKCS8: String = "MIGEAgEAMBAGByqGSM49AgEGBSuBBAAKBG0wawIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4ahRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZ"
    static let opensslSecp256k1SEC1: String = "MHQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoUQDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let opensslSecp256k1SPKICompressed: String = "MDYwEAYHKoZIzj0CAQYFK4EEAAoDIgADg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQ="
    static let opensslSecp256k1SPKIUncompressed: String = "MFYwEAYHKoZIzj0CAQYFK4EEAAoDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let opensslSecp256k1CompressedPoint: String = "A4NXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0"
    static let sec1ShortScalar: String = "MC0CAQEEH8g/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+gBwYFK4EEAAo="
    static let sec1LongScalar: String = "MC8CAQEEIcg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GAKAHBgUrgQQACg=="
    static let sec1InvalidEmbeddedPublicKey: String = "MFQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoSQDIgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQ="
    static let opensslP256PKCS8: String = "MIGHAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBG0wawIBAQQgkZrUX/udJru86vwkG2HtASikqUMOQe1dFTV/VpF5gmShRANCAARHjjCyC+scZzQ3OAUJ0oWKqZHNoVttn412V4TI/+cg6xvK2HccDzCn3vVHG0dPpJ7ldcDYgRlVxy5HSIOgucag"
    static let opensslP256SEC1: String = "MHcCAQEEIJGa1F/7nSa7vOr8JBth7QEopKlDDkHtXRU1f1aReYJkoAoGCCqGSM49AwEHoUQDQgAER44wsgvrHGc0NzgFCdKFiqmRzaFbbZ+NdleEyP/nIOsbyth3HA8wp971RxtHT6Se5XXA2IEZVccuR0iDoLnGoA=="
    static let opensslBrainpoolPKCS8: String = "MIGIAgEAMBQGByqGSM49AgEGCSskAwMCCAEBBwRtMGsCAQEEIGz/To+BmBm1PlX7IBrCtgI7Hd01wp+xuTDyeYm7iq+1oUQDQgAEWDmIKNo9zoFdk/r/egS3bBeUUBGjgLI+eubuoIaFV/xCSyJeHjYE4HACAdRUoPYnnzW1qgVbu8a6M2bkt/yNcg=="
    static let opensslSM2PKCS8: String = "MIGHAgEAMBMGByqGSM49AgEGCCqBHM9VAYItBG0wawIBAQQgg1L7zZSYYu2jsCX5WwGy7JDrN+p14kM2kjX4E/7scMWhRANCAAStAmn/MfvXhGL+Jz8aWnGovJIpbVLXRwmSzJin/IuMDPmG0QnFYjN6ck8Jaxb8zl4S7gRQLm+cY0O2k+4I3oIy"
    static let opensslP256SPKICompressed: String = "MDkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDIgACqjvQfH6NoIK9OcXQL+rhpJKYgf8XD0rBWhw6AczGTmU="
    static let opensslP256SPKIUncompressed: String = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEqjvQfH6NoIK9OcXQL+rhpJKYgf8XD0rBWhw6AczGTmUJknTfouto2Jv/bgdCiG5sUiOuHp0w4mdgY60AFLcMTg=="
    static let spkiP256CurveOID: String = "MDkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDIgADg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQ="
    static let spkiMissingParameters: String = "MC8wCQYHKoZIzj0CAQMiAAODVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNA=="
    static let spkiImplicitNullParameters: String = "MDEwCwYHKoZIzj0CAQUAAyIAA4NXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0"
    static let spkiEmptySpecifiedParameters: String = "MDEwCwYHKoZIzj0CATAAAyIAA4NXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0"
    static let spkiECDHAlgorithm: String = "MDQwDgYFK4EEAQwGBSuBBAAKAyIAA4NXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0"
    static let spkiECDHP256Parameters: String = "MDcwEQYFK4EEAQwGCCqGSM49AwEHAyIAA4NXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0"
    static let spkiNonMinimalOID: String = "MFcwEQYIKoCGSM49AgEGBSuBBAAKA0IABOA/rKQqi4EXWSEdSbad0OCmhrKP97WBd4mi+ABQeRM1vzTPSVApB13iVgP9Vt087zbuhQO587DBNAyOQBLaMmc="
    static let spkiHybridPublicKey: String = "MFYwEAYHKoZIzj0CAQYFK4EEAAoDQgAHg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let spkiHybridEvenPublicKey: String = "MFYwEAYHKoZIzj0CAQYFK4EEAAoDQgAG6Owku+wiy4+1CuIBmjKirRHcRn0imWeofhdxIFMts5tLhVObA3HcO4lf84LLwXjLfgw5pgf9+w3cKZwV8tGF3A=="
    static let spkiTrailingGarbage: String = "MDYwEAYHKoZIzj0CAQYFK4EEAAoDIgADg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQA"
    static let sec1OmitParameters: String = "MGsCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoUQDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let sec1OmitParametersAndPublicKey: String = "MCUCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+G"
    static let sec1ImplicitNullParameters: String = "MG8CAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAIFAKFEA0IABINXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0Jk1y8HLrJL7JOgqAaQ+IEq50MBbe/1D8sGcAp+2IyFk="
    static let sec1EmptySpecifiedParameters: String = "MG8CAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAIwAKFEA0IABINXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0Jk1y8HLrJL7JOgqAaQ+IEq50MBbe/1D8sGcAp+2IyFk="
    static let sec1CompressedPublicKey: String = "MFQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoSQDIgADg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQ="
    static let sec1CompressedMismatchedPublicKey: String = "MFQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoSQDIgACeb5mfvncu6xVoGKVzocLBwKb/NstzijZWfKBWxb4F5g="
    static let sec1CompressedNegatedPublicKey: String = "MFQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoSQDIgACg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQ="
    static let sec1UncompressedNegatedPublicKey: String = "MHQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoUQDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTTZso0PjRTbQTbF9X+W8HftUYvP6SEArwNPmP9XEncz1g=="
    static let sec1NoPublicKey: String = "MC4CAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAK"
    static let sec1MismatchedPublicKey: String = "MHQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoUQDQgAEeb5mfvncu6xVoGKVzocLBwKb/NstzijZWfKBWxb4F5hIOtp3JqPEZV2k+/wOEQio/Re0SKaFVBmcR9CP+xDUuA=="
    static let sec1HybridPublicKey: String = "MHQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoUQDQgAHg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let sec1HybridEvenPublicKey: String = "MHQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+HoAcGBSuBBAAKoUQDQgAG6Owku+wiy4+1CuIBmjKirRHcRn0imWeofhdxIFMts5tLhVObA3HcO4lf84LLwXjLfgw5pgf9+w3cKZwV8tGF3A=="
    static let sec1NonMinimalCurveOID: String = "MHUCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAgGBiuAgQQACqFEA0IABINXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0Jk1y8HLrJL7JOgqAaQ+IEq50MBbe/1D8sGcAp+2IyFk="
    static let sec1TrailingGarbage: String = "MHQCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoAcGBSuBBAAKoUQDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQA="
    static let pkcs8InnerParameters: String = "MIGNAgEAMBAGByqGSM49AgEGBSuBBAAKBHYwdAIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4agBwYFK4EEAAqhRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZ"
    static let pkcs8CompressedPublicKey: String = "MGQCAQAwEAYHKoZIzj0CAQYFK4EEAAoETTBLAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhqEkAyIAA4NXH6VPwpHLqBciV0V7rolai+O1vz1pCBePNhpBD2E0"
    static let pkcs8CompressedMismatchedPublicKey: String = "MGQCAQAwEAYHKoZIzj0CAQYFK4EEAAoETTBLAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhqEkAyIAAnm+Zn753LusVaBilc6HCwcCm/zbLc4o2VnygVsW+BeY"
    static let pkcs8NoPublicKey: String = "MD4CAQAwEAYHKoZIzj0CAQYFK4EEAAoEJzAlAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhg=="
    static let pkcs8OuterP256InnerSecp256k1: String = "MIGQAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHYwdAIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4agBwYFK4EEAAqhRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZ"
    static let pkcs8OuterSecp256k1InnerP256: String = "MIGQAgEAMBAGByqGSM49AgEGBSuBBAAKBHkwdwIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4agCgYIKoZIzj0DAQehRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZ"
    static let pkcs8MissingOuterParameters: String = "MH0CAQAwCQYHKoZIzj0CAQRtMGsCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoUQDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let pkcs8ImplicitNullOuterParameters: String = "MH8CAQAwCwYHKoZIzj0CAQUABG0wawIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4ahRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZ"
    static let pkcs8ECDHAlgorithm: String = "MIGCAgEAMA4GBSuBBAEMBgUrgQQACgRtMGsCAQEEIMg/qJTg6P1M4udEW85ZMaT2xSqfIKN2F9Y2kZNOGq+GoUQDQgAEg1cfpU/CkcuoFyJXRXuuiVqL47W/PWkIF482GkEPYTQmTXLwcuskvsk6CoBpD4gSrnQwFt7/UPywZwCn7YjIWQ=="
    static let pkcs8MismatchedPublicKey: String = "MIGEAgEAMBAGByqGSM49AgEGBSuBBAAKBG0wawIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4ahRANCAAR5vmZ++dy7rFWgYpXOhwsHApv82y3OKNlZ8oFbFvgXmEg62ncmo8RlXaT7/A4RCKj9F7RIpoVUGZxH0I/7ENS4"
    static let pkcs8TrailingGarbage: String = "MIGEAgEAMBAGByqGSM49AgEGBSuBBAAKBG0wawIBAQQgyD+olODo/Uzi50RbzlkxpPbFKp8go3YX1jaRk04ar4ahRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZAA=="
    static let pkcs8V2OneAsymmetricKeyUnsupported: String = "MGICAQEwEAYHKoZIzj0CAQYFK4EEAAoEJzAlAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhoEiAAODVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNA=="
    static let pkcs8OneAttribute: String = "MFkCAQAwEAYHKoZIzj0CAQYFK4EEAAoEJzAlAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhqAZMBcGCSqGSIb3DQEJFDEKDAhyZXZpZXctYQ=="
    static let pkcs8TwoAttributes: String = "MG4CAQAwEAYHKoZIzj0CAQYFK4EEAAoEJzAlAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhqAuMBMGCSqGSIb3DQEJFTEGBAQBAgMEMBcGCSqGSIb3DQEJFDEKDAhyZXZpZXctYQ=="
    static let pkcs8MalformedAttribute: String = "ME0CAQAwEAYHKoZIzj0CAQYFK4EEAAoEJzAlAgEBBCDIP6iU4Oj9TOLnRFvOWTGk9sUqnyCjdhfWNpGTThqvhqANMAsGCSqGSIb3DQEJFA=="
    static let pkcs8ZeroScalar: String = "MIGEAgEAMBAGByqGSM49AgEGBSuBBAAKBG0wawIBAQQgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAChRANCAASDVx+lT8KRy6gXIldFe66JWovjtb89aQgXjzYaQQ9hNCZNcvBy6yS+yToKgGkPiBKudDAW3v9Q/LBnAKftiMhZ"
}

// swiftlint:enable line_length

private func fixtureData(_ base64: String) throws -> Data {
    try #require(Data(base64Encoded: base64))
}

private func fixturePEM(type: String, base64: String) -> String {
    var lines: [String] = []
    var remaining: Substring = base64[...]
    while remaining.isEmpty == false {
        lines.append(String(remaining.prefix(64)))
        remaining = remaining.dropFirst(64)
    }
    return (["-----BEGIN \(type)-----"] + lines + ["-----END \(type)-----"]).joined(separator: "\n")
}

struct KeyImportContainerBoundaryTests {
    @Test("Hybrid public keys are rejected in key containers but accepted as raw bytes")
    func hybridPublicKeyContainerBoundary() throws {
        let publicDER: Data = try fixtureData(KeyImportFixture.spkiHybridPublicKey)
        let privateDER: Data = try fixtureData(KeyImportFixture.sec1HybridPublicKey)
        let rawHybridBytes: [UInt8] = Array(publicDER.suffix(65))

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PublicKey(derRepresentation: publicDER)
        }
        #if ENABLE_MODULE_ECDH
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: publicDER)
            }
        #endif
        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: privateDER)
        }
        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PublicKey(
                pemRepresentation: fixturePEM(type: "PUBLIC KEY", base64: KeyImportFixture.spkiHybridPublicKey)
            )
        }
        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(
                pemRepresentation: fixturePEM(type: "EC PRIVATE KEY", base64: KeyImportFixture.sec1HybridPublicKey)
            )
        }
        let evenPublicDER: Data = try fixtureData(KeyImportFixture.spkiHybridEvenPublicKey)
        let evenPrivateDER: Data = try fixtureData(KeyImportFixture.sec1HybridEvenPublicKey)
        let rawEvenHybridBytes: [UInt8] = Array(evenPublicDER.suffix(65))

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PublicKey(derRepresentation: evenPublicDER)
        }
        #if ENABLE_MODULE_ECDH
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: evenPublicDER)
            }
        #endif
        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: evenPrivateDER)
        }
        _ = try P256K.Signing.PublicKey(dataRepresentation: rawHybridBytes, format: .uncompressed)
        _ = try P256K.Signing.PublicKey(x963Representation: rawHybridBytes)
        _ = try P256K.Signing.PublicKey(x963Representation: rawEvenHybridBytes)
        #if ENABLE_MODULE_ECDH
            _ = try P256K.KeyAgreement.PublicKey(dataRepresentation: rawHybridBytes, format: .uncompressed)
            _ = try P256K.KeyAgreement.PublicKey(x963Representation: rawHybridBytes)
            _ = try P256K.KeyAgreement.PublicKey(x963Representation: rawEvenHybridBytes)
        #endif
    }

    @Test("Non-minimally encoded SEC1 curve identifiers are rejected")
    func nonMinimalSEC1CurveIdentifierRejected() throws {
        let derBytes: Data = try fixtureData(KeyImportFixture.sec1NonMinimalCurveOID)

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
        }
    }
}

struct KeyImportValidationTests {
    @Test("Real OpenSSL secp256k1 private-key containers still import")
    func openSSLPrivateKeysImport() throws {
        let pkcs8: Data = try fixtureData(KeyImportFixture.opensslSecp256k1PKCS8)
        let sec1: Data = try fixtureData(KeyImportFixture.opensslSecp256k1SEC1)
        let innerParameters: Data = try fixtureData(KeyImportFixture.pkcs8InnerParameters)

        let expectedPublicPoint: Data = try fixtureData(KeyImportFixture.opensslSecp256k1CompressedPoint)
        #expect(try P256K.Signing.PrivateKey(derRepresentation: pkcs8).publicKey.dataRepresentation == expectedPublicPoint)
        #expect(try P256K.Signing.PrivateKey(derRepresentation: sec1).publicKey.dataRepresentation == expectedPublicPoint)
        #expect(try P256K.Signing.PrivateKey(derRepresentation: innerParameters).publicKey.dataRepresentation == expectedPublicPoint)
        _ = try P256K.Signing.PrivateKey(
            pemRepresentation: fixturePEM(
                type: "PRIVATE KEY",
                base64: KeyImportFixture.opensslSecp256k1PKCS8
            )
        )
        _ = try P256K.Signing.PrivateKey(
            pemRepresentation: fixturePEM(
                type: "EC PRIVATE KEY",
                base64: KeyImportFixture.opensslSecp256k1SEC1
            )
        )
    }

    @Test("Real OpenSSL secp256k1 compressed and uncompressed SPKI keys still import")
    func openSSLPublicKeysImport() throws {
        let compressed: Data = try fixtureData(KeyImportFixture.opensslSecp256k1SPKICompressed)
        let uncompressed: Data = try fixtureData(KeyImportFixture.opensslSecp256k1SPKIUncompressed)

        _ = try P256K.Signing.PublicKey(derRepresentation: compressed)
        _ = try P256K.Signing.PublicKey(derRepresentation: uncompressed)
        #if ENABLE_MODULE_ECDH
            _ = try P256K.KeyAgreement.PublicKey(derRepresentation: compressed)
            _ = try P256K.KeyAgreement.PublicKey(derRepresentation: uncompressed)
        #endif
        _ = try P256K.Signing.PublicKey(
            pemRepresentation: fixturePEM(
                type: "PUBLIC KEY",
                base64: KeyImportFixture.opensslSecp256k1SPKICompressed
            )
        )
    }

    @Test("Compressed and omitted embedded public keys still import when consistent")
    func validEmbeddedPublicKeyShapesImport() throws {
        for base64 in [
            KeyImportFixture.sec1CompressedPublicKey,
            KeyImportFixture.pkcs8CompressedPublicKey,
            KeyImportFixture.sec1NoPublicKey,
            KeyImportFixture.pkcs8NoPublicKey
        ] {
            let derBytes: Data = try fixtureData(base64)
            _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
        }
    }

    @Test("Wrong-curve OpenSSL private keys are rejected")
    func wrongCurvePrivateKeysRejected() throws {
        for base64 in [
            KeyImportFixture.opensslP256PKCS8,
            KeyImportFixture.opensslP256SEC1,
            KeyImportFixture.opensslBrainpoolPKCS8,
            KeyImportFixture.opensslSM2PKCS8
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(
                pemRepresentation: fixturePEM(
                    type: "PRIVATE KEY",
                    base64: KeyImportFixture.opensslP256PKCS8
                )
            )
        }
    }

    @Test("Wrong-curve compressed and uncompressed public keys are rejected")
    func wrongCurvePublicKeysRejected() throws {
        let compressed: Data = try fixtureData(KeyImportFixture.opensslP256SPKICompressed)
        let uncompressed: Data = try fixtureData(KeyImportFixture.opensslP256SPKIUncompressed)
        let relabeledSecp256k1Point: Data = try fixtureData(KeyImportFixture.spkiP256CurveOID)

        for derBytes in [compressed, uncompressed, relabeledSecp256k1Point] {
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PublicKey(derRepresentation: derBytes)
            }
            #if ENABLE_MODULE_ECDH
                #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                    _ = try P256K.KeyAgreement.PublicKey(derRepresentation: derBytes)
                }
            #endif
        }
    }

    @Test("Missing or non-named SPKI curve parameters are rejected")
    func malformedSPKIParametersRejected() throws {
        for base64 in [
            KeyImportFixture.spkiMissingParameters,
            KeyImportFixture.spkiImplicitNullParameters,
            KeyImportFixture.spkiEmptySpecifiedParameters
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PublicKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("Non-minimally encoded object identifiers are rejected")
    func nonMinimalObjectIdentifiersRejected() throws {
        let derBytes: Data = try fixtureData(KeyImportFixture.spkiNonMinimalOID)

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PublicKey(derRepresentation: derBytes)
        }
        #if ENABLE_MODULE_ECDH
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: derBytes)
            }
        #endif
    }

    @Test("Missing or non-named PKCS8 outer curve parameters are rejected")
    func malformedPKCS8OuterParametersRejected() throws {
        for base64 in [
            KeyImportFixture.pkcs8MissingOuterParameters,
            KeyImportFixture.pkcs8ImplicitNullOuterParameters
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("Mismatched outer and inner PKCS8 curve metadata is rejected")
    func mismatchedPKCS8CurvesRejected() throws {
        for base64 in [
            KeyImportFixture.pkcs8OuterP256InnerSecp256k1,
            KeyImportFixture.pkcs8OuterSecp256k1InnerP256
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("Standalone SEC1 keys must carry the secp256k1 curve label")
    func sec1MissingOrMalformedParametersRejected() throws {
        for base64 in [
            KeyImportFixture.sec1OmitParameters,
            KeyImportFixture.sec1OmitParametersAndPublicKey
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }
        for base64 in [
            KeyImportFixture.sec1ImplicitNullParameters,
            KeyImportFixture.sec1EmptySpecifiedParameters
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.unexpectedFieldType) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(
                pemRepresentation: fixturePEM(
                    type: "EC PRIVATE KEY",
                    base64: KeyImportFixture.sec1OmitParameters
                )
            )
        }
    }

    @Test("The ECDH-restricted algorithm label is accepted only for key agreement")
    func ecdhRestrictedAlgorithmPolicy() throws {
        let publicDER: Data = try fixtureData(KeyImportFixture.spkiECDHAlgorithm)
        let privateDER: Data = try fixtureData(KeyImportFixture.pkcs8ECDHAlgorithm)

        #if ENABLE_MODULE_ECDH
            let wrongCurveDER: Data = try fixtureData(KeyImportFixture.spkiECDHP256Parameters)

            _ = try P256K.KeyAgreement.PublicKey(derRepresentation: publicDER)
        #endif

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PublicKey(derRepresentation: publicDER)
        }
        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: privateDER)
        }
        #if ENABLE_MODULE_ECDH
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.KeyAgreement.PublicKey(derRepresentation: wrongCurveDER)
            }
        #endif
    }

    @Test("Embedded public keys must match the private scalar")
    func mismatchedEmbeddedPublicKeysRejected() throws {
        for base64 in [
            KeyImportFixture.sec1MismatchedPublicKey,
            KeyImportFixture.pkcs8MismatchedPublicKey,
            KeyImportFixture.sec1CompressedMismatchedPublicKey,
            KeyImportFixture.pkcs8CompressedMismatchedPublicKey
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("Wrong-length private scalars in valid containers are rejected by size")
    func wrongLengthContainerScalarsRejected() throws {
        for base64 in [
            KeyImportFixture.sec1ShortScalar,
            KeyImportFixture.sec1LongScalar
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: secp256k1Error.incorrectKeySize) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("Invalid embedded public keys are reported as invalid ASN1 objects")
    func invalidEmbeddedPublicKeyRejected() throws {
        let derBytes: Data = try fixtureData(KeyImportFixture.sec1InvalidEmbeddedPublicKey)

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
        }
    }

    @Test("Embedded public-key parity must match the private scalar")
    func negatedEmbeddedPublicKeysRejected() throws {
        for base64 in [
            KeyImportFixture.sec1CompressedNegatedPublicKey,
            KeyImportFixture.sec1UncompressedNegatedPublicKey
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
            }
        }
    }

    @Test("PKCS8 attributes are ignored without changing key validation")
    func pkcs8AttributesImport() throws {
        let expectedPublicPoint: Data = try fixtureData(KeyImportFixture.opensslSecp256k1CompressedPoint)
        for base64 in [
            KeyImportFixture.pkcs8OneAttribute,
            KeyImportFixture.pkcs8TwoAttributes
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(try P256K.Signing.PrivateKey(derRepresentation: derBytes).publicKey.dataRepresentation == expectedPublicPoint)
        }

        let malformedAttribute: Data = try fixtureData(KeyImportFixture.pkcs8MalformedAttribute)
        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: malformedAttribute)
        }
    }

    @Test("Trailing data after a key container is rejected")
    func trailingDataRejected() throws {
        for base64 in [
            KeyImportFixture.spkiTrailingGarbage,
            KeyImportFixture.sec1TrailingGarbage,
            KeyImportFixture.pkcs8TrailingGarbage
        ] {
            let derBytes: Data = try fixtureData(base64)
            #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
                if base64 == KeyImportFixture.spkiTrailingGarbage {
                    _ = try P256K.Signing.PublicKey(derRepresentation: derBytes)
                } else {
                    _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
                }
            }
        }
    }

    @Test("PKCS8 scalar validation errors are not swallowed by SEC1 fallback")
    func scalarValidationErrorSurvivesContainerSelection() throws {
        let derBytes: Data = try fixtureData(KeyImportFixture.pkcs8ZeroScalar)

        #expect(throws: secp256k1Error.underlyingCryptoError) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
        }
    }

    @Test("Unsupported PKCS8 v2 is rejected before SEC1 container selection")
    func pkcs8V2RejectedBeforeSEC1Selection() throws {
        let derBytes: Data = try fixtureData(KeyImportFixture.pkcs8V2OneAsymmetricKeyUnsupported)

        #expect(throws: CryptoKitASN1Error.invalidASN1Object) {
            _ = try P256K.Signing.PrivateKey(derRepresentation: derBytes)
        }
    }
}
