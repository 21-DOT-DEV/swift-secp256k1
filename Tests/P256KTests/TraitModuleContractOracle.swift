//
//  TraitModuleContractOracle.swift
//  21-DOT-DEV/swift-secp256k1
//
//  Copyright (c) 2026 Timechain Software Initiative, Inc.
//  Distributed under the MIT software license
//
//  See the accompanying file LICENSE for information
//

// Compile-time oracle for ADR 0011. SwiftPM independently emits a lowercase
// compilation condition for each enabled package trait; the uppercase names
// are this package's intentional C/Swift module contract. Production source
// must never branch on the lowercase names — comparing the two vocabularies
// is valid only here, where a divergence fails the build instead of silently
// compiling Swift API without its matching C objects.

#if SWIFT_PACKAGE
    #if compiler(>=6.2) && compiler(<6.2.4)
        #if !ENABLE_MODULE_ECDH || !ENABLE_MODULE_MUSIG || !ENABLE_MODULE_RECOVERY || !ENABLE_MODULE_SCHNORRSIG
            #error("Swift 6.2.0–6.2.3 must define the four default module flags unconditionally")
        #endif
    #else
        #if (ecdh && !ENABLE_MODULE_ECDH) || (!ecdh && ENABLE_MODULE_ECDH)
            #error("The ecdh trait and ENABLE_MODULE_ECDH diverged")
        #endif

        #if (musig && !ENABLE_MODULE_MUSIG) || (!musig && ENABLE_MODULE_MUSIG)
            #error("The musig trait and ENABLE_MODULE_MUSIG diverged")
        #endif

        #if (recovery && !ENABLE_MODULE_RECOVERY) || (!recovery && ENABLE_MODULE_RECOVERY)
            #error("The recovery trait and ENABLE_MODULE_RECOVERY diverged")
        #endif

        #if (schnorrsig && !ENABLE_MODULE_SCHNORRSIG) || (!schnorrsig && ENABLE_MODULE_SCHNORRSIG)
            #error("The schnorrsig trait and ENABLE_MODULE_SCHNORRSIG diverged")
        #endif
    #endif

    // These opt-in traits have no Swift 6.2 fallback: their uppercase contract
    // must track the real trait selection on every compiler.
    #if (ellswift && !ENABLE_MODULE_ELLSWIFT) || (!ellswift && ENABLE_MODULE_ELLSWIFT)
        #error("The ellswift trait and ENABLE_MODULE_ELLSWIFT diverged")
    #endif

    #if (uint256 && !ENABLE_UINT256) || (!uint256 && ENABLE_UINT256)
        #error("The uint256 trait and ENABLE_UINT256 diverged")
    #endif
#else
    #if !ENABLE_MODULE_ECDH || !ENABLE_MODULE_MUSIG || !ENABLE_MODULE_RECOVERY || !ENABLE_MODULE_SCHNORRSIG || !ENABLE_UINT256
        #error("Non-SwiftPM P256K test builds must define the fixed framework module set")
    #endif
#endif
