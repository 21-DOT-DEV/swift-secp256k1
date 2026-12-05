//
//  UInt256+Arithmetic.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

// `BinaryInteger` conformance for `UInt256`. Operator docs inherit from the Swift
// standard library; see `UInt256` for the two-limb contract and timing caveat.

#if Xcode || ENABLE_UINT256

    // MARK: - BinaryInteger

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    extension UInt256: BinaryInteger {
        public typealias Words = _UInt256Words

        @inlinable public static var isSigned: Bool {
            false
        }

        @inlinable public var words: Words {
            Words(self)
        }

        @inlinable public var _lowWord: UInt {
            UInt(truncatingIfNeeded: _low)
        }

        @inlinable
        public var trailingZeroBitCount: Int {
            _low == 0 ? 128 + _high.trailingZeroBitCount : _low.trailingZeroBitCount
        }

        @inlinable
        public init<T: BinaryInteger>(truncatingIfNeeded source: T) {
            let fillWord: UInt = source < (0 as T) ? ~0 : 0
            var iter = source.words.makeIterator()
            let limbs = _UInt256WordAssembler.assemble256(wordBitWidth: UInt.bitWidth) { _ in
                iter.next() ?? fillWord
            }
            _low = limbs.low
            _high = limbs.high
        }

        @inlinable
        public init<T: BinaryInteger>(_ source: T) {
            precondition(T.isSigned ? source >= 0 : true, "Negative value is not representable")
            self.init(truncatingIfNeeded: source)
        }

        @inlinable
        public static func / (lhs: Self, rhs: Self) -> Self {
            let result = lhs.dividedReportingOverflow(by: rhs)
            precondition(
                !result.overflow,
                rhs == .zero ? "Division by zero" : "Division results in an overflow"
            )
            return result.partialValue
        }

        @inlinable
        public static func /= (lhs: inout Self, rhs: Self) {
            lhs = lhs / rhs
        }

        @inlinable
        public static func % (lhs: Self, rhs: Self) -> Self {
            let result = lhs.remainderReportingOverflow(dividingBy: rhs)
            precondition(
                !result.overflow,
                rhs == .zero
                    ? "Division by zero in remainder operation"
                    : "Division results in an overflow in remainder operation"
            )
            return result.partialValue
        }

        @inlinable
        public static func %= (lhs: inout Self, rhs: Self) {
            lhs = lhs % rhs
        }

        @inlinable
        public static func & (lhs: Self, rhs: Self) -> Self {
            Self(_low: lhs._low & rhs._low, _high: lhs._high & rhs._high)
        }

        @inlinable public static func &= (lhs: inout Self, rhs: Self) {
            lhs = lhs & rhs
        }

        @inlinable
        public static func | (lhs: Self, rhs: Self) -> Self {
            Self(_low: lhs._low | rhs._low, _high: lhs._high | rhs._high)
        }

        @inlinable public static func |= (lhs: inout Self, rhs: Self) {
            lhs = lhs | rhs
        }

        @inlinable
        public static func ^ (lhs: Self, rhs: Self) -> Self {
            Self(_low: lhs._low ^ rhs._low, _high: lhs._high ^ rhs._high)
        }

        @inlinable public static func ^= (lhs: inout Self, rhs: Self) {
            lhs = lhs ^ rhs
        }

        @inlinable
        public static prefix func ~ (x: Self) -> Self {
            Self(_low: ~x._low, _high: ~x._high)
        }
    }

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    extension Int256: BinaryInteger {
        public typealias Words = _Int256Words

        @inlinable public static var isSigned: Bool {
            true
        }

        @inlinable public var words: Words {
            Words(self)
        }

        @inlinable public var _lowWord: UInt {
            UInt(truncatingIfNeeded: _low)
        }

        @inlinable
        public var trailingZeroBitCount: Int {
            _low == 0 ? 128 + Swift.UInt128(bitPattern: _high).trailingZeroBitCount : _low.trailingZeroBitCount
        }

        @inlinable
        public init<T: BinaryInteger>(truncatingIfNeeded source: T) {
            let fillWord: UInt = source < (0 as T) ? ~0 : 0
            var iter = source.words.makeIterator()
            let limbs = _UInt256WordAssembler.assemble256(wordBitWidth: UInt.bitWidth) { _ in
                iter.next() ?? fillWord
            }
            _low = limbs.low
            _high = Swift.Int128(bitPattern: limbs.high)
        }

        @inlinable
        public init<T: BinaryInteger>(_ source: T) {
            precondition(
                T.isSigned ? (source >= Self.min && source <= Self.max) : source <= Self.max,
                "Value not representable as Int256"
            )
            self.init(truncatingIfNeeded: source)
        }

        @inlinable
        public static func / (lhs: Self, rhs: Self) -> Self {
            let result = lhs.dividedReportingOverflow(by: rhs)
            precondition(
                !result.overflow,
                rhs == .zero ? "Division by zero" : "Division results in an overflow"
            )
            return result.partialValue
        }

        @inlinable public static func /= (lhs: inout Self, rhs: Self) {
            lhs = lhs / rhs
        }

        @inlinable
        public static func % (lhs: Self, rhs: Self) -> Self {
            let result = lhs.remainderReportingOverflow(dividingBy: rhs)
            precondition(
                !result.overflow,
                rhs == .zero
                    ? "Division by zero in remainder operation"
                    : "Division results in an overflow in remainder operation"
            )
            return result.partialValue
        }

        @inlinable public static func %= (lhs: inout Self, rhs: Self) {
            lhs = lhs % rhs
        }

        @inlinable
        public static func & (lhs: Self, rhs: Self) -> Self {
            Self(_low: lhs._low & rhs._low, _high: lhs._high & rhs._high)
        }

        @inlinable public static func &= (lhs: inout Self, rhs: Self) {
            lhs = lhs & rhs
        }

        @inlinable
        public static func | (lhs: Self, rhs: Self) -> Self {
            Self(_low: lhs._low | rhs._low, _high: lhs._high | rhs._high)
        }

        @inlinable public static func |= (lhs: inout Self, rhs: Self) {
            lhs = lhs | rhs
        }

        @inlinable
        public static func ^ (lhs: Self, rhs: Self) -> Self {
            Self(_low: lhs._low ^ rhs._low, _high: lhs._high ^ rhs._high)
        }

        @inlinable public static func ^= (lhs: inout Self, rhs: Self) {
            lhs = lhs ^ rhs
        }

        @inlinable
        public static prefix func ~ (x: Self) -> Self {
            Self(_low: ~x._low, _high: ~x._high)
        }
    }

    // MARK: - Words structs

    /// The `BinaryInteger.Words` witness for ``UInt256``: a platform-width
    /// `RandomAccessCollection` exposing the value as little-endian `UInt` words
    /// (`Element = UInt`, `Index = Int`).
    ///
    /// Surfaced through ``UInt256/words`` to satisfy `BinaryInteger`. The leading
    /// underscore marks the struct as an implementation detail — construct it only
    /// indirectly via `UInt256.words`, never with the synthesized memberwise init.
    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    public struct _UInt256Words: RandomAccessCollection {
        public typealias Element = UInt
        public typealias Index = Int

        @usableFromInline let _low: Swift.UInt128
        @usableFromInline let _high: Swift.UInt128

        @usableFromInline
        init(_ v: UInt256) {
            self._low = v._low
            self._high = v._high
        }

        @inlinable public var startIndex: Int {
            0
        }

        @inlinable public var endIndex: Int {
            256 / UInt.bitWidth
        }

        @inlinable
        public subscript(position: Int) -> UInt {
            _UInt256WordAssembler.word256(
                lowLimb: _low,
                highLimb: _high,
                index: position,
                wordBitWidth: UInt.bitWidth
            )
        }
    }

    /// The `BinaryInteger.Words` witness for ``Int256``: a platform-width
    /// `RandomAccessCollection` exposing the two's-complement representation as
    /// little-endian `UInt` words (`Element = UInt`, `Index = Int`).
    ///
    /// Surfaced through ``Int256/words`` to satisfy `BinaryInteger`. The leading
    /// underscore marks the struct as an implementation detail — construct it only
    /// indirectly via `Int256.words`, never with the synthesized memberwise init.
    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    public struct _Int256Words: RandomAccessCollection {
        public typealias Element = UInt
        public typealias Index = Int

        @usableFromInline let _low: Swift.UInt128
        @usableFromInline let _high: Swift.UInt128

        @usableFromInline
        init(_ v: Int256) {
            self._low = v._low
            self._high = Swift.UInt128(bitPattern: v._high)
        }

        @inlinable public var startIndex: Int {
            0
        }

        @inlinable public var endIndex: Int {
            256 / UInt.bitWidth
        }

        @inlinable
        public subscript(position: Int) -> UInt {
            _UInt256WordAssembler.word256(
                lowLimb: _low,
                highLimb: _high,
                index: position,
                wordBitWidth: UInt.bitWidth
            )
        }
    }

    // MARK: - Numeric

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    extension UInt256: Numeric {
        public typealias Magnitude = Self

        @inlinable public var magnitude: Self {
            self
        }

        @inlinable
        public static func * (lhs: Self, rhs: Self) -> Self {
            let result = lhs.multipliedReportingOverflow(by: rhs)
            precondition(!result.overflow, "Multiplication overflow")
            return result.partialValue
        }

        @inlinable public static func *= (lhs: inout Self, rhs: Self) {
            lhs = lhs * rhs
        }
    }

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    extension Int256: Numeric {
        public typealias Magnitude = UInt256

        @inlinable
        public var magnitude: UInt256 {
            if _high >= 0 {
                return UInt256(_low: _low, _high: Swift.UInt128(bitPattern: _high))
            }
            let u = UInt256(_low: _low, _high: Swift.UInt128(bitPattern: _high))
            return ~u &+ 1
        }

        @inlinable
        public static func * (lhs: Self, rhs: Self) -> Self {
            let result = lhs.multipliedReportingOverflow(by: rhs)
            precondition(!result.overflow, "Multiplication overflow")
            return result.partialValue
        }

        @inlinable public static func *= (lhs: inout Self, rhs: Self) {
            lhs = lhs * rhs
        }
    }

    // MARK: - AdditiveArithmetic

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    extension UInt256: AdditiveArithmetic {
        @inlinable public static var zero: Self {
            Self()
        }

        @inlinable
        public static func + (lhs: Self, rhs: Self) -> Self {
            let result = lhs.addingReportingOverflow(rhs)
            precondition(!result.overflow, "arithmetic overflow: '+' as 'UInt256'")
            return result.partialValue
        }

        @inlinable public static func += (lhs: inout Self, rhs: Self) {
            lhs = lhs + rhs
        }

        @inlinable
        public static func - (lhs: Self, rhs: Self) -> Self {
            let result = lhs.subtractingReportingOverflow(rhs)
            precondition(!result.overflow, "arithmetic overflow: '-' as 'UInt256'")
            return result.partialValue
        }

        @inlinable public static func -= (lhs: inout Self, rhs: Self) {
            lhs = lhs - rhs
        }
    }

    @available(macOS 15.0, iOS 18.0, macCatalyst 18.0, watchOS 11.0, tvOS 18.0, visionOS 2.0, *)
    extension Int256: AdditiveArithmetic {
        @inlinable public static var zero: Self {
            Self()
        }

        @inlinable
        public static func + (lhs: Self, rhs: Self) -> Self {
            let result = lhs.addingReportingOverflow(rhs)
            precondition(!result.overflow, "arithmetic overflow: '+' as 'Int256'")
            return result.partialValue
        }

        @inlinable public static func += (lhs: inout Self, rhs: Self) {
            lhs = lhs + rhs
        }

        @inlinable
        public static func - (lhs: Self, rhs: Self) -> Self {
            let result = lhs.subtractingReportingOverflow(rhs)
            precondition(!result.overflow, "arithmetic overflow: '-' as 'Int256'")
            return result.partialValue
        }

        @inlinable public static func -= (lhs: inout Self, rhs: Self) {
            lhs = lhs - rhs
        }
    }

#endif
