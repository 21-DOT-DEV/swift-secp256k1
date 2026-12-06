//
//  UInt256WordWidthRegressionTests.swift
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

    /// Regression coverage for platforms whose `UInt` words are 32 or 64 bits wide.
    struct UInt256WordWidthRegressionTests {
        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private var highLimb: UInt128 {
            0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private var lowLimb: UInt128 {
            0x55AA_55AA_AA55_AA55_0123_4567_89AB_CDEF
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private var chunks32: [UInt128] {
            [
                0x89AB_CDEF, 0x0123_4567,
                0xAA55_AA55, 0x55AA_55AA,
                0x89AB_CDEF, 0x0123_4567,
                0x7654_3210, 0xFEDC_BA98
            ]
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private var chunks64: [UInt128] {
            [
                0x0123_4567_89AB_CDEF,
                0x55AA_55AA_AA55_AA55,
                0x0123_4567_89AB_CDEF,
                0xFEDC_BA98_7654_3210
            ]
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private func chunks(for width: Int) -> [UInt128] {
            width == 32 ? chunks32 : chunks64
        }

        @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
        private func assemble(_ chunks: [UInt128], width: Int) -> (low: UInt128, high: UInt128) {
            _UInt256WordAssembler.assemble256(wordBitWidth: width) { index in
                UInt(truncatingIfNeeded: chunks[index])
            }
        }

        @Test("The shared assembler produces identical limbs from 32-bit and 64-bit word streams")
        func assemblerProducesSameLimbsFor32And64BitWords() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            for width in [32, 64] where width <= UInt.bitWidth {
                let limbs: (low: UInt128, high: UInt128) = assemble(chunks(for: width), width: width)
                #expect(limbs.low == lowLimb)
                #expect(limbs.high == highLimb)
            }
        }

        @Test("The shared assembler sign-extends short conversion word streams")
        func assemblerSignExtendsShortConversionStreams() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let wideLowLimb = UInt128(0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF)
            for width in [32, 64] where width <= UInt.bitWidth {
                let sourceChunks: [UInt128] = width == 32
                    ? [0x89AB_CDEF, 0x0123_4567, 0x7654_3210, 0xFEDC_BA98]
                    : [0x0123_4567_89AB_CDEF, 0xFEDC_BA98_7654_3210]

                let positive = _UInt256WordAssembler.assemble256(wordBitWidth: width) { index in
                    index < sourceChunks.count ? UInt(truncatingIfNeeded: sourceChunks[index]) : 0
                }
                #expect(positive.low == wideLowLimb)
                #expect(positive.high == 0)

                let negative = _UInt256WordAssembler.assemble256(wordBitWidth: width) { index in
                    index < sourceChunks.count ? UInt(truncatingIfNeeded: sourceChunks[index]) : UInt.max
                }
                #expect(negative.low == wideLowLimb)
                #expect(negative.high == UInt128.max)
            }
        }

        @Test("The shared word extractor reproduces 32-bit and 64-bit word streams")
        func wordExtractorProduces32And64BitChunks() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            for width in [32, 64] where width <= UInt.bitWidth {
                let expectedChunks: [UInt128] = chunks(for: width)
                for index in expectedChunks.indices {
                    let word: UInt = _UInt256WordAssembler.word256(
                        lowLimb: lowLimb,
                        highLimb: highLimb,
                        index: index,
                        wordBitWidth: width
                    )
                    #expect(UInt128(word) == expectedChunks[index])
                }
            }
        }

        @Test("Truncating conversions preserve wide values and sign extension")
        func truncatingConversionsPreserveWideValuesAndSignExtension() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let wideSource = UInt128(0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF)
            let wideUnsigned = UInt256(truncatingIfNeeded: wideSource)
            #expect(wideUnsigned._low == wideSource)
            #expect(wideUnsigned._high == 0)

            let negative128 = Int128(bitPattern: wideSource)
            let signExtendedUnsigned = UInt256(truncatingIfNeeded: negative128)
            #expect(signExtendedUnsigned._low == wideSource)
            #expect(signExtendedUnsigned._high == UInt128.max)

            let signExtendedSigned = Int256(truncatingIfNeeded: negative128)
            #expect(signExtendedSigned._low == wideSource)
            #expect(signExtendedSigned._high == Int128(bitPattern: UInt128.max))

            #expect(UInt256(truncatingIfNeeded: UInt256.max) == UInt256.max)
            #expect(Int256(truncatingIfNeeded: Int256.min) == Int256.min)
        }

        @Test("Integer literals assemble across 128-bit lane boundaries")
        func integerLiteralsAssembleAcross128BitLaneBoundaries() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let unsignedLiteral: UInt256 = 0xFEDC_BA98_7654_3210_0123_4567_89AB_CDEF_55AA_55AA_AA55_AA55_0123_4567_89AB_CDEF
            #expect(unsignedLiteral._low == lowLimb)
            #expect(unsignedLiteral._high == highLimb)

            let negativeLiteral: Int256 = -0x1234_5678_9ABC_DEF0_FEDC_BA98_7654_3210_0123_4567_89AB_CDEF_0123_4567_89AB_CDEF
            #expect(negativeLiteral._low == 0xFEDC_BA98_7654_3210_FEDC_BA98_7654_3211)
            #expect(UInt128(bitPattern: negativeLiteral._high) == 0xEDCB_A987_6543_210F_0123_4567_89AB_CDEF)

            let smallUnsignedLiteral: UInt256 = 0x1234
            #expect(smallUnsignedLiteral._low == 0x1234)
            #expect(smallUnsignedLiteral._high == 0)

            let smallNegativeLiteral: Int256 = -1
            #expect(smallNegativeLiteral._low == UInt128.max)
            #expect(UInt128(bitPattern: smallNegativeLiteral._high) == UInt128.max)
        }

        @Test("Words collections expose the full 256 bits in platform-sized chunks")
        func wordsCollectionsExposeFullWidthInPlatformSizedChunks() {
            guard #available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *) else {
                return
            }
            let value = UInt256(_low: lowLimb, _high: highLimb)
            let expectedChunks: [UInt128] = chunks(for: UInt.bitWidth)
            let unsignedWords: [UInt128] = value.words.map { UInt128($0) }
            #expect(value.words.count == 256 / UInt.bitWidth)
            #expect(unsignedWords == expectedChunks)

            let signedValue = Int256(_low: lowLimb, _high: Int128(bitPattern: highLimb))
            let signedWords: [UInt128] = signedValue.words.map { UInt128($0) }
            #expect(signedValue.words.count == 256 / UInt.bitWidth)
            #expect(signedWords == expectedChunks)

            let negativeOne: Int256 = .zero - 1
            #expect(negativeOne.words.count == 256 / UInt.bitWidth)
            #expect(negativeOne.words.allSatisfy { $0 == UInt.max })
        }
    }

#endif
