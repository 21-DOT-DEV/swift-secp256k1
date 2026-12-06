//
//  UInt256ArithmeticRegressionTests.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

#if Xcode || ENABLE_UINT256

    import Foundation
    @testable import P256K
    import Testing

    // swiftlint:disable line_length type_body_length file_length
    /// Oracle-backed regression coverage for the trait-gated 256-bit arithmetic reports.
    ///
    /// Expected quotient, remainder, and modular-addition limbs in this file were generated
    /// with Python arbitrary-precision integers and then hard-coded. Test inputs are built
    /// directly from limbs so the integer-literal implementation under test cannot contaminate
    /// the arithmetic fixtures.
    struct UInt256ArithmeticRegressionTests {
        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private typealias SignedDivisionCase = UnsignedDivisionCase

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private struct UnsignedDivisionCase {
            var dividendHigh: UInt128, dividendLow: UInt128
            var divisorHigh: UInt128, divisorLow: UInt128
            var quotientHigh: UInt128, quotientLow: UInt128
            var remainderHigh: UInt128, remainderLow: UInt128

            init(
                dividend: (UInt128, UInt128),
                divisor: (UInt128, UInt128),
                quotient: (UInt128, UInt128),
                remainder: (UInt128, UInt128)
            ) {
                (self.dividendHigh, self.dividendLow) = dividend
                (self.divisorHigh, self.divisorLow) = divisor
                (self.quotientHigh, self.quotientLow) = quotient
                (self.remainderHigh, self.remainderLow) = remainder
            }
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private struct AddModCase {
            var leftHigh: UInt128, leftLow: UInt128
            var rightHigh: UInt128, rightLow: UInt128
            var modulusHigh: UInt128, modulusLow: UInt128
            var expectedHigh: UInt128, expectedLow: UInt128

            init(
                left: (UInt128, UInt128),
                right: (UInt128, UInt128),
                modulus: (UInt128, UInt128),
                expected: (UInt128, UInt128)
            ) {
                (self.leftHigh, self.leftLow) = left
                (self.rightHigh, self.rightLow) = right
                (self.modulusHigh, self.modulusLow) = modulus
                (self.expectedHigh, self.expectedLow) = expected
            }
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private struct SignedFullWidthDivisionCase {
            var dividendHighHigh: UInt128, dividendHighLow: UInt128
            var dividendLowHigh: UInt128, dividendLowLow: UInt128
            var divisorHigh: UInt128, divisorLow: UInt128
            var quotientHigh: UInt128, quotientLow: UInt128
            var remainderHigh: UInt128, remainderLow: UInt128

            init(
                dividendHigh: (UInt128, UInt128),
                dividendLow: (UInt128, UInt128),
                divisor: (UInt128, UInt128),
                quotient: (UInt128, UInt128),
                remainder: (UInt128, UInt128)
            ) {
                (self.dividendHighHigh, self.dividendHighLow) = dividendHigh
                (self.dividendLowHigh, self.dividendLowLow) = dividendLow
                (self.divisorHigh, self.divisorLow) = divisor
                (self.quotientHigh, self.quotientLow) = quotient
                (self.remainderHigh, self.remainderLow) = remainder
            }
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private func unsigned(_ highLimb: UInt128, _ lowLimb: UInt128) -> UInt256 {
            UInt256(_low: lowLimb, _high: highLimb)
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private func signed(_ highLimb: UInt128, _ lowLimb: UInt128) -> Int256 {
            Int256(_low: lowLimb, _high: Int128(bitPattern: highLimb))
        }

        @Test("Signed division and remainder match Python truncating-division oracle")
        func signedDivisionOracle() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let cases: [SignedDivisionCase] = [
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_000A), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_000A), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD), quotient: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0007), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0002), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0007), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD), quotient: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFE), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), quotient: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_3039), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0001_0000_0011), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_FFFF_FFEF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_315A)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_3ADE_68B1), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_0003), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_FFFF_FFFF_FFFF_FFFD), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_3ADE_68BA)),
                .init(dividend: (0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_0000_0001), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x8000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividend: (0x0000_0000_0000_0100_0000_0000_0000_0002, 0x0000_0000_0000_0000_0000_0000_075B_CD15), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFE_FFFF_FFFF_FFFF_FFFF_FFFF_FFB3), quotient: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FEFF_FFFF_FFFF_FFFF_FFFE_0000_4D01), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_FFFF_FFFF_FFFF_FF66_0772_F662)),
                .init(dividend: (0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), quotient: (0x8000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000))
            ]

            for testCase in cases {
                let dividend: Int256 = signed(testCase.dividendHigh, testCase.dividendLow)
                let divisor: Int256 = signed(testCase.divisorHigh, testCase.divisorLow)
                let quotient: Int256 = signed(testCase.quotientHigh, testCase.quotientLow)
                let remainder: Int256 = signed(testCase.remainderHigh, testCase.remainderLow)

                #expect(dividend / divisor == quotient)
                #expect(dividend % divisor == remainder)
                let reportedQuotient: (partialValue: Int256, overflow: Bool) = dividend.dividedReportingOverflow(by: divisor)
                let reportedRemainder: (partialValue: Int256, overflow: Bool) = dividend.remainderReportingOverflow(dividingBy: divisor)
                #expect(reportedQuotient.overflow == false)
                #expect(reportedQuotient.partialValue == quotient)
                #expect(reportedRemainder.overflow == false)
                #expect(reportedRemainder.partialValue == remainder)
            }
        }

        @Test("Unsigned division and remainder match Python floor-division oracle")
        func unsignedDivisionOracle() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let cases: [UnsignedDivisionCase] = [
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_000A), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_3039), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0001_0000_0011), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_FFFF_FFEF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_315A)),
                .init(dividend: (0x0000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_3ADE_68B1), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_0003), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_FFFF_FFFF_FFFF_FFFD), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_3ADE_68BA)),
                .init(dividend: (0x0000_0000_0000_0100_0000_0000_0000_0002, 0x0000_0000_0000_0000_0000_0000_075B_CD15), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0001_0000_0000_0000_0000_0000_004D), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0100_0000_0000_0000_0001_FFFF_B2FF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_FFFF_FFFF_FFFF_FF66_0772_F662)),
                .init(dividend: (0x8000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_0000_0001), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x8000_0000_0000_0000_0000_0000_0000_0003), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFC), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_000D)),
                .init(dividend: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), quotient: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividend: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividend: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_0000_0001), quotient: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000))
            ]

            for testCase in cases {
                let dividend: UInt256 = unsigned(testCase.dividendHigh, testCase.dividendLow)
                let divisor: UInt256 = unsigned(testCase.divisorHigh, testCase.divisorLow)
                let quotient: UInt256 = unsigned(testCase.quotientHigh, testCase.quotientLow)
                let remainder: UInt256 = unsigned(testCase.remainderHigh, testCase.remainderLow)

                #expect(dividend / divisor == quotient)
                #expect(dividend % divisor == remainder)
                #expect(dividend.dividedReportingOverflow(by: divisor) == (quotient, false))
                #expect(dividend.remainderReportingOverflow(dividingBy: divisor) == (remainder, false))
            }
        }

        @Test("Reporting division operations are nontrapping for division by zero")
        func reportingDivisionByZero() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let tenValue: Int256 = signed(0, 10)
            let negativeTen: Int256 = signed(0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFF6)
            let unsignedTen: UInt256 = unsigned(0, 10)

            #expect(tenValue.dividedReportingOverflow(by: .zero) == (tenValue, true))
            #expect(tenValue.remainderReportingOverflow(dividingBy: .zero) == (tenValue, true))
            #expect(negativeTen.dividedReportingOverflow(by: .zero) == (negativeTen, true))
            #expect(negativeTen.remainderReportingOverflow(dividingBy: .zero) == (negativeTen, true))
            #expect(unsignedTen.dividedReportingOverflow(by: .zero) == (unsignedTen, true))
            #expect(unsignedTen.remainderReportingOverflow(dividingBy: .zero) == (unsignedTen, true))
        }

        @Test("Reporting division operations expose signed minimum divided by negative one")
        func reportingSignedOverflow() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let minimum: Int256 = signed(0x8000_0000_0000_0000_0000_0000_0000_0000, 0)
            let negativeOne: Int256 = signed(0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF)

            #expect(minimum.dividedReportingOverflow(by: negativeOne) == (minimum, true))
            #expect(minimum.remainderReportingOverflow(dividingBy: negativeOne) == (.zero, true))
        }

        @Test("Signed double-width division accepts the negative minimum quotient boundary")
        func signedDividingFullWidthNegativeMinimumBoundary() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let divisor: Int256 = signed(0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFE)
            let result: (quotient: Int256, remainder: Int256) = divisor.dividingFullWidth((high: signed(0, 1), low: unsigned(0, 0)))
            let minimum: Int256 = signed(0x8000_0000_0000_0000_0000_0000_0000_0000, 0)
            #expect(result.quotient == minimum)
            #expect(result.remainder == .zero)
        }

        @Test("Signed double-width division matches Python oracle for nonzero high dividends")
        func signedDividingFullWidthOracle() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let cases: [SignedFullWidthDivisionCase] = [
                .init(dividendHigh: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_1000_0000_0000), dividendLow: (0x0000_0000_0000_0700_0000_0000_0000_0000, 0x0003_0398_0000_0000_0000_0000_0001_5192), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0010_0000_0000_0000_0000_0000_0007), quotient: (0x0000_0000_0000_0100_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_3039), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0008_0000_0000_0000_0000_0000_0003)),
                .init(dividendHigh: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_EFFF_FFFF_FFFF), dividendLow: (0xFFFF_FFFF_FFFF_F8FF_FFFF_FFFF_FFFF_FFFF, 0xFFFC_FC67_FFFF_FFFF_FFFF_FFFF_FFFE_AE6E), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0010_0000_0000_0000_0000_0000_0007), quotient: (0xFFFF_FFFF_FFFF_FEFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_CFC7), remainder: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFF7_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD)),
                .init(dividendHigh: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_EFFF_FFFF_FFFF), dividendLow: (0xFFFF_FFFF_FFFF_F8FF_FFFF_FFFF_FFFF_FFFF, 0xFFFC_FC67_FFFF_FFFF_FFFF_FFFF_FFFE_AE6E), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFEF_FFFF_FFFF_FFFF_FFFF_FFFF_FFF9), quotient: (0x0000_0000_0000_0100_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_3039), remainder: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFF7_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD)),
                .init(dividendHigh: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_1000_0000_0000), dividendLow: (0x0000_0000_0000_0700_0000_0000_0000_0000, 0x0003_0398_0000_0000_0000_0000_0001_5192), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFEF_FFFF_FFFF_FFFF_FFFF_FFFF_FFF9), quotient: (0xFFFF_FFFF_FFFF_FEFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_CFC7), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0008_0000_0000_0000_0000_0000_0003)),
                .init(dividendHigh: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), dividendLow: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), quotient: (0x5555_5555_5555_5555_5555_5555_5555_5555, 0x5555_5555_5555_5555_5555_5555_5555_5555), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividendHigh: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001), dividendLow: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD), quotient: (0xAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 0xAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAB), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(dividendHigh: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), dividendLow: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0002), quotient: (0x8000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), remainder: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(dividendHigh: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), dividendLow: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), divisor: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), quotient: (0xAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA, 0xAAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAB), remainder: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF)),
                .init(dividendHigh: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), dividendLow: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000), divisor: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFD), quotient: (0x5555_5555_5555_5555_5555_5555_5555_5555, 0x5555_5555_5555_5555_5555_5555_5555_5555), remainder: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF))
            ]

            for (index, testCase) in cases.enumerated() {
                let dividendHigh: Int256 = signed(testCase.dividendHighHigh, testCase.dividendHighLow)
                let dividendLow: UInt256 = unsigned(testCase.dividendLowHigh, testCase.dividendLowLow)
                let divisor: Int256 = signed(testCase.divisorHigh, testCase.divisorLow)
                let quotient: Int256 = signed(testCase.quotientHigh, testCase.quotientLow)
                let remainder: Int256 = signed(testCase.remainderHigh, testCase.remainderLow)
                let result: (quotient: Int256, remainder: Int256) = divisor.dividingFullWidth((high: dividendHigh, low: dividendLow))
                #expect(result.quotient == quotient, "case \(index) quotient")
                #expect(result.remainder == remainder, "case \(index) remainder")
            }
        }

        @Test("Integer literals preserve all significant upper 128 bits")
        func integerLiteralUpperBits() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let positiveMaximum: Int256 = 0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF
            #expect(positiveMaximum == signed(0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF))

            let negativeMinimum: Int256 = -0x8000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000
            #expect(negativeMinimum == signed(0x8000_0000_0000_0000_0000_0000_0000_0000, 0))

            let positiveUpperPayload: Int256 = 0x7F01_2345_6789_ABCD_EF01_2345_6789_ABCD_0123_4567_89AB_CDEF_0123_4567_89AB_CDEF
            #expect(positiveUpperPayload == signed(0x7F01_2345_6789_ABCD_EF01_2345_6789_ABCD, 0x0123_4567_89AB_CDEF_0123_4567_89AB_CDEF))

            let negativeUpperPayload: Int256 = -0x4000_0000_0000_0001_0000_0000_0000_0001_0000_0000_0000_0001_0000_0000_0000_0001
            #expect(negativeUpperPayload == signed(0xBFFF_FFFF_FFFF_FFFE_FFFF_FFFF_FFFF_FFFE, 0xFFFF_FFFF_FFFF_FFFE_FFFF_FFFF_FFFF_FFFF))

            let unsignedPowerOf255: UInt256 = 0x8000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000
            #expect(unsignedPowerOf255 == unsigned(0x8000_0000_0000_0000_0000_0000_0000_0000, 0))

            let unsignedMaximum: UInt256 = 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF
            #expect(unsignedMaximum == unsigned(0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF))
        }

        @Test("Modular addition fully reduces arbitrary operands")
        func addModOracle() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let cases: [AddModCase] = [
                .init(left: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0002), right: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0064), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0005)),
                .init(left: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0062), right: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0003), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0064), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)),
                .init(left: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0096), right: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0096), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0064), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(left: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), right: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0064), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0046)),
                .init(left: (0x0000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_0000_0063), right: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_004D), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0001_0000_0000_0000_0000_0000_000B), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_FFFF_FFF5_0000_00B0)),
                .init(left: (0x0000_0000_0000_0100_0000_0000_0000_0000, 0x0000_0000_0000_0002_0000_0000_0000_0000), right: (0x0000_0000_0000_0080_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_0000), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0001, 0x0000_0000_0000_0000_0000_0000_0000_0061), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0xFFFF_FFFF_FFFF_6E83_0000_0000_0000_0061)),
                .init(left: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), right: (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), modulus: (0x8000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0001_0000_0000_0000_0001), expected: (0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFC_FFFF_FFFF_FFFF_FFFB)),
                .init(left: (0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF), right: (0x7FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFE), modulus: (0x4000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0063), expected: (0x3FFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FED4)),
                .init(left: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0028), right: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_003C), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0064), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)),
                .init(left: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0096), right: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0032), modulus: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0064), expected: (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000))
            ]

            for testCase in cases {
                let left: UInt256 = unsigned(testCase.leftHigh, testCase.leftLow)
                let right: UInt256 = unsigned(testCase.rightHigh, testCase.rightLow)
                let modulus: UInt256 = unsigned(testCase.modulusHigh, testCase.modulusLow)
                let expected: UInt256 = unsigned(testCase.expectedHigh, testCase.expectedLow)
                #expect(left.addMod(right, modulus: modulus) == expected)
            }
        }

        @Test("Unsigned double-width division matches Python oracle for a nonzero high dividend")
        func unsignedDividingFullWidthOracle() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let dividendHigh: UInt256 = unsigned(0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_1000_0000_0000)
            let dividendLow: UInt256 = unsigned(0x0000_0000_0000_0700_0000_0000_0000_0000, 0x0003_0398_0000_0000_0000_0000_0001_5192)
            let divisor: UInt256 = unsigned(0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0010_0000_0000_0000_0000_0000_0007)
            let result: (quotient: UInt256, remainder: UInt256) = divisor.dividingFullWidth((high: dividendHigh, low: dividendLow))
            #expect(result.quotient == unsigned(0x0000_0000_0000_0100_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_3039))
            #expect(result.remainder == unsigned(0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0008_0000_0000_0000_0000_0000_0003))

            let largeDivisor: UInt256 = unsigned(0x8000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0063)
            let largeDividendHigh: UInt256 = unsigned(0x8000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)
            let largeDividendLow: UInt256 = unsigned(0x0123_4567_89AB_CDEF_FEDC_BA98_7654_3210, 0x0123_4567_89AB_CDEF_FEDC_BA98_7654_3210)
            let largeResult: (quotient: UInt256, remainder: UInt256) = largeDivisor.dividingFullWidth((high: largeDividendHigh, low: largeDividendLow))
            #expect(largeResult.quotient == unsigned(0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FF3A))
            #expect(largeResult.remainder == unsigned(0x0123_4567_89AB_CDEF_FEDC_BA98_7654_3210, 0x0123_4567_89AB_CDEF_FEDC_BA98_7654_7EA2))
        }

        #if compiler(>=6.2) && (os(macOS) || os(Linux) || os(Windows) || os(FreeBSD) || os(OpenBSD))
            private func multiplicationLeakPattern<T: BinaryInteger>(for maximum: T) -> String {
                "'\(maximum)' * '\(T(2))'"
            }

            private func expectTrapOutput(_ result: ExitTest.Result?, contains expected: String, forbidden: [String]) {
                #if DEBUG
                    let stderr: String = .init(bytes: result?.standardErrorContent ?? [], encoding: .utf8) ?? ""
                    #expect(stderr.contains(expected))
                    for forbiddenText in forbidden {
                        #expect(!stderr.contains(forbiddenText))
                    }
                #endif
            }

            @Test("Negative signed dividends match truncating-division oracle in an isolated process")
            func signedNegativeDividendsExitNormallyAndMatchOracle() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                await #expect(processExitsWith: .success) {
                    if Int256(-10) / Int256(3) != Int256(-3) {
                        fatalError("negative dividend quotient mismatch")
                    }
                    if Int256(-10) % Int256(3) != Int256(-1) {
                        fatalError("negative dividend remainder mismatch")
                    }
                    if Int256(-10) / Int256(-3) != Int256(3) {
                        fatalError("negative dividend negative-divisor quotient mismatch")
                    }
                    if Int256(-10) % Int256(-3) != Int256(-1) {
                        fatalError("negative dividend negative-divisor remainder mismatch")
                    }
                    if Int256(-7) / Int256(3) != Int256(-2) {
                        fatalError("truncation quotient mismatch")
                    }
                    if Int256(-7) % Int256(3) != Int256(-1) {
                        fatalError("truncation remainder mismatch")
                    }
                }
            }

            @Test("Extreme signed quotients match truncating-division oracle in an isolated process")
            func signedExtremeQuotientsExitNormallyAndMatchOracle() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                await #expect(processExitsWith: .success) {
                    if Int256.min / Int256(1) != Int256.min {
                        fatalError("signed minimum divided by one quotient mismatch")
                    }
                    if Int256.min % Int256(1) != Int256.zero {
                        fatalError("signed minimum divided by one remainder mismatch")
                    }
                    if Int256.min / Int256(2) != (-0x4000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000_0000 as Int256) {
                        fatalError("signed minimum divided by two quotient mismatch")
                    }
                    if Int256.min % Int256(2) != Int256.zero {
                        fatalError("signed minimum divided by two remainder mismatch")
                    }
                    if (Int256.min + Int256(1)) / Int256(3) != (-0x2AAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA_AAAA as Int256) {
                        fatalError("signed minimum plus one quotient mismatch")
                    }
                    if (Int256.min + Int256(1)) % Int256(3) != Int256(-1) {
                        fatalError("signed minimum plus one remainder mismatch")
                    }
                    if Int256.max / Int256(1) != Int256.max {
                        fatalError("signed maximum divided by one quotient mismatch")
                    }
                    if Int256.max % Int256(1) != Int256.zero {
                        fatalError("signed maximum divided by one remainder mismatch")
                    }
                }
            }

            @Test("Zero divided by nonzero signed divisor exits normally")
            func signedZeroDividedByNonzeroExitsNormally() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                await #expect(processExitsWith: .success) {
                    _ = Int256() / Int256(3)
                    _ = Int256() % Int256(3)
                }
            }

            @Test("Signed ordinary division by zero traps")
            func signedDivisionByZeroTraps() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                let divisionResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = Int256(10) / Int256()
                }
                expectTrapOutput(divisionResult, contains: "Division by zero", forbidden: ["'10' / '0'"])

                let remainderResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = Int256(10) % Int256()
                }
                expectTrapOutput(remainderResult, contains: "Division by zero in remainder operation", forbidden: ["'10' % '0'"])
            }

            @Test("Unsigned ordinary division by zero traps")
            func unsignedDivisionByZeroTraps() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                let divisionResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = UInt256(10) / UInt256()
                }
                expectTrapOutput(divisionResult, contains: "Division by zero", forbidden: ["'10' / '0'"])

                let remainderResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = UInt256(10) % UInt256()
                }
                expectTrapOutput(remainderResult, contains: "Division by zero in remainder operation", forbidden: ["'10' % '0'"])
            }

            @Test("Signed minimum divided by negative one traps in ordinary operators")
            func signedMinimumOverflowTraps() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                let divisionResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = Int256.min / (Int256.zero - Int256(1))
                }
                expectTrapOutput(divisionResult, contains: "Division results in an overflow", forbidden: [])

                let remainderResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = Int256.min % (Int256.zero - Int256(1))
                }
                expectTrapOutput(remainderResult, contains: "Division results in an overflow in remainder operation", forbidden: [])
            }

            @Test("Multiplication overflow traps without exposing operands")
            func multiplicationOverflowTraps() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                let unsignedLeak: String = multiplicationLeakPattern(for: UInt256.max)
                let unsignedResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = UInt256.max * UInt256(2)
                }
                expectTrapOutput(unsignedResult, contains: "Multiplication overflow", forbidden: [unsignedLeak])

                let signedLeak: String = multiplicationLeakPattern(for: Int256.max)
                let signedResult: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = Int256.max * Int256(2)
                }
                expectTrapOutput(signedResult, contains: "Multiplication overflow", forbidden: [signedLeak])
            }

            @Test("Signed double-width division traps when a positive quotient is not representable")
            func signedDividingFullWidthPositiveQuotientOverflowTraps() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                let result: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = Int256(2).dividingFullWidth((high: Int256(1), low: UInt256()))
                }
                expectTrapOutput(result, contains: "Quotient overflow", forbidden: [])
            }

            @Test("Signed double-width division traps when a negative quotient is not representable")
            func signedDividingFullWidthNegativeQuotientOverflowTraps() async {
                guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                    return
                }
                let result: ExitTest.Result? = await #expect(
                    processExitsWith: .failure,
                    observing: [\.standardErrorContent]
                ) {
                    _ = (Int256.zero - Int256(2)).dividingFullWidth((high: Int256(1), low: UInt256(2)))
                }
                expectTrapOutput(result, contains: "Quotient overflow", forbidden: [])
            }
        #endif
    }
    // swiftlint:enable line_length type_body_length

#endif
