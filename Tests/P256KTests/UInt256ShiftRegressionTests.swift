//
//  UInt256ShiftRegressionTests.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

#if Xcode || ENABLE_UINT256

    @testable import P256K
    import Testing

    /// Regression coverage for Swift's smart-shift and masking-shift contracts.
    struct UInt256ShiftRegressionTests {
        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private func unsigned(_ highLimb: UInt128, _ lowLimb: UInt128) -> UInt256 {
            UInt256(_low: lowLimb, _high: highLimb)
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private func signed(_ highLimb: UInt128, _ lowLimb: UInt128) -> Int256 {
            Int256(_low: lowLimb, _high: Int128(bitPattern: highLimb))
        }

        @Test("Regular shifts clamp oversized amounts instead of wrapping")
        func regularOvershiftsClampToZeroOrSign() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let oneValue: UInt256 = 1
            #expect(oneValue << 256 == .zero)
            #expect(oneValue >> 256 == .zero)
            #expect(oneValue << 300 == .zero)
            #expect(oneValue >> 300 == .zero)

            var unsignedCompound: UInt256 = 1
            unsignedCompound <<= 256
            #expect(unsignedCompound == .zero)
            unsignedCompound = 1
            unsignedCompound >>= 256
            #expect(unsignedCompound == .zero)

            let positive: Int256 = 1
            let negativeOne: Int256 = .zero - 1
            #expect(positive << 256 == .zero)
            #expect(positive >> 256 == .zero)
            #expect(negativeOne << 256 == .zero)
            #expect(negativeOne >> 256 == negativeOne)
            #expect(Int256.min >> 256 == negativeOne)

            var signedCompound: Int256 = 1
            signedCompound >>= 256
            #expect(signedCompound == .zero)
            signedCompound = .zero - 1
            signedCompound >>= 256
            #expect(signedCompound == negativeOne)
        }

        @Test("Regular shifts reverse direction for negative amounts")
        func regularNegativeShiftAmountsReverseDirection() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let eight: UInt256 = 8
            #expect(eight << -3 == 1)
            #expect(eight >> -3 == 64)

            let negativeEight: Int256 = .zero - 8
            #expect(negativeEight << -3 == .zero - 1)
            #expect(negativeEight >> -3 == .zero - 64)

            var compound: UInt256 = 8
            compound <<= -3
            #expect(compound == 1)
            compound = 8
            compound >>= -3
            #expect(compound == 64)
        }

        @Test("Regular shifts accept large amounts and amounts from other integer types")
        func regularShiftAmountsAcrossIntegerTypes() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let oneValue: UInt256 = 1
            let highBit: UInt256 = unsigned(0x8000_0000_0000_0000_0000_0000_0000_0000, 0)
            #expect(oneValue << UInt256(255) == highBit)
            #expect(highBit >> UInt8(255) == oneValue)
            #expect(oneValue << UInt256.max == .zero)
            #expect(oneValue >> UInt256.max == .zero)
            #expect(oneValue << Int256.min == .zero)
            #expect(oneValue >> Int256.min == .zero)
            #expect(oneValue >> (Int256.zero - 1) == 2)

            let signedHighBit: Int256 = signed(0x8000_0000_0000_0000_0000_0000_0000_0000, 0)
            #expect(signedHighBit >> UInt256(255) == .zero - 1)
            #expect(Int256(1) << UInt128(255) == signedHighBit)
        }

        @Test("Signed regular right shifts preserve the sign bit")
        func signedRegularRightShiftsPreserveSign() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let negativeOne: Int256 = .zero - 1
            let minimumShifted: Int256 = signed(0xC000_0000_0000_0000_0000_0000_0000_0000, 0)
            #expect(Int256.min >> 1 == minimumShifted)
            #expect(Int256.min >> 255 == negativeOne)
            #expect(negativeOne >> 1 == negativeOne)
            #expect(negativeOne >> 255 == negativeOne)
        }

        @Test("Masking shifts use only the low eight bits of the amount")
        func maskingShiftsUseLowEightBitsWithoutTrapping() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let oneValue: UInt256 = 1
            let high63Amount: UInt256 = unsigned(0, UInt128(1) << 63)
            #expect(oneValue &<< high63Amount == oneValue)
            #expect(oneValue &>> high63Amount == oneValue)
            #expect(oneValue &<< UInt256(256) == oneValue)
            #expect(oneValue &>> UInt256(256) == oneValue)

            let signedOne: Int256 = 1
            let signedHigh63Amount: Int256 = signed(0, UInt128(1) << 63)
            #expect(signedOne &<< signedHigh63Amount == signedOne)
            #expect(signedOne &>> signedHigh63Amount == signedOne)

            let negativeAmount: Int256 = .zero - 1
            #expect(signedOne &<< negativeAmount == Int256.min)
            #expect(Int256.min &>> negativeAmount == .zero - 1)

            var compound: UInt256 = 1
            compound &<<= high63Amount
            #expect(compound == oneValue)
            compound &>>= high63Amount
            #expect(compound == oneValue)
        }

        @Test("Masking left shifts carry bits across the 128-bit limb boundary")
        func maskingLeftShiftsCross128BitLaneBoundary() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let pattern: UInt256 = unsigned(
                0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF,
                0x55AA_55AA_AA55_AA55_0123_4567_89AB_CDEF
            )
            let amounts: [UInt256] = [1, 63, 127, 128, 129, 255]
            let expectedCases: [(high: UInt128, low: UInt128)] = [
                (0xFDB9_7530_ECA8_6420_0246_8ACF_1357_9BDE, 0xAB54_AB55_54AB_54AA_0246_8ACF_1357_9BDE),
                (0x0091_A2B3_C4D5_E6F7_AAD5_2AD5_552A_D52A, 0x8091_A2B3_C4D5_E6F7_8000_0000_0000_0000),
                (0xAAD5_2AD5_552A_D52A_8091_A2B3_C4D5_E6F7, 0x8000_0000_0000_0000_0000_0000_0000_0000),
                (0x55AA_55AA_AA55_AA55_0123_4567_89AB_CDEF, 0x0000_0000_0000_0000_0000_0000_0000_0000),
                (0xAB54_AB55_54AB_54AA_0246_8ACF_1357_9BDE, 0x0000_0000_0000_0000_0000_0000_0000_0000),
                (0x8000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0000)
            ]
            for index in amounts.indices {
                #expect(
                    pattern &<< amounts[index] == unsigned(expectedCases[index].high, expectedCases[index].low),
                    "case \(index)"
                )
            }
        }

        @Test("Masking right shifts cross the 128-bit boundary with logical and sign fills")
        func maskingRightShiftsCross128BitLaneBoundary() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let highLimb: UInt128 = 0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF
            let lowLimb: UInt128 = 0x55AA_55AA_AA55_AA55_0123_4567_89AB_CDEF
            let unsignedPattern: UInt256 = unsigned(highLimb, lowLimb)
            let signedPattern: Int256 = signed(highLimb, lowLimb)
            let amounts: [UInt256] = [1, 63, 127, 128, 129, 255]
            let logicalCases: [(high: UInt128, low: UInt128)] = [
                (0x7F6E_5D4C_3B2A_1908_0091_A2B3_C4D5_E6F7, 0xAAD5_2AD5_552A_D52A_8091_A2B3_C4D5_E6F7),
                (0x0000_0000_0000_0001_FDB9_7530_ECA8_6420, 0x0246_8ACF_1357_9BDE_AB54_AB55_54AB_54AA),
                (0x0000_0000_0000_0000_0000_0000_0000_0001, 0xFDB9_7530_ECA8_6420_0246_8ACF_1357_9BDE),
                (0x0000_0000_0000_0000_0000_0000_0000_0000, 0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF),
                (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x7F6E_5D4C_3B2A_1908_0091_A2B3_C4D5_E6F7),
                (0x0000_0000_0000_0000_0000_0000_0000_0000, 0x0000_0000_0000_0000_0000_0000_0000_0001)
            ]
            let arithmeticCases: [(high: UInt128, low: UInt128)] = [
                (0xFF6E_5D4C_3B2A_1908_0091_A2B3_C4D5_E6F7, 0xAAD5_2AD5_552A_D52A_8091_A2B3_C4D5_E6F7),
                (0xFFFF_FFFF_FFFF_FFFF_FDB9_7530_ECA8_6420, 0x0246_8ACF_1357_9BDE_AB54_AB55_54AB_54AA),
                (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFDB9_7530_ECA8_6420_0246_8ACF_1357_9BDE),
                (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF),
                (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFF6E_5D4C_3B2A_1908_0091_A2B3_C4D5_E6F7),
                (0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF, 0xFFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF_FFFF)
            ]
            for index in amounts.indices {
                #expect(
                    unsignedPattern &>> amounts[index] == unsigned(logicalCases[index].high, logicalCases[index].low),
                    "unsigned case \(index)"
                )
                #expect(
                    signedPattern &>> Int256(amounts[index]) == signed(arithmeticCases[index].high, arithmeticCases[index].low),
                    "signed case \(index)"
                )
            }
        }
    }

#endif
