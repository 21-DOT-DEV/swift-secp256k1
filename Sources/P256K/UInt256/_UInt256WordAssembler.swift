//
//  _UInt256WordAssembler.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

#if Xcode || ENABLE_UINT256

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    @usableFromInline
    enum _UInt256WordAssembler {
        @inlinable
        static func assemble256(
            wordBitWidth: Int,
            wordAt: (Int) -> UInt
        ) -> (low: Swift.UInt128, high: Swift.UInt128) {
            precondition(
                wordBitWidth == 32 || wordBitWidth == 64,
                "Unsupported UInt word width"
            )
            var lowLimb: Swift.UInt128 = 0
            var highLimb: Swift.UInt128 = 0
            let mask: Swift.UInt128 = (Swift.UInt128(1) << wordBitWidth) - 1
            for index in 0..<(256 / wordBitWidth) {
                let bitOffset: Int = index * wordBitWidth
                let word = Swift.UInt128(wordAt(index)) & mask
                if bitOffset < 128 {
                    lowLimb |= word << bitOffset
                } else {
                    highLimb |= word << (bitOffset - 128)
                }
            }
            return (lowLimb, highLimb)
        }

        @inlinable
        static func word256(
            lowLimb: Swift.UInt128,
            highLimb: Swift.UInt128,
            index: Int,
            wordBitWidth: Int
        ) -> UInt {
            precondition(
                wordBitWidth == 32 || wordBitWidth == 64,
                "Unsupported UInt word width"
            )
            precondition(
                index >= 0 && index < 256 / wordBitWidth,
                "Word index out of range"
            )
            let bitOffset: Int = index * wordBitWidth
            let mask: Swift.UInt128 = (Swift.UInt128(1) << wordBitWidth) - 1
            if bitOffset < 128 {
                return UInt(truncatingIfNeeded: (lowLimb >> bitOffset) & mask)
            }
            return UInt(truncatingIfNeeded: (highLimb >> (bitOffset - 128)) & mask)
        }
    }

#endif
