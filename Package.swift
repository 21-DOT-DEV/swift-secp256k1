// swift-tools-version: 6.1

import PackageDescription

/// Ordered table-profile compile definitions per opt-in trait.
///
/// Ordering is load-bearing and CI-verified: these definitions are appended
/// after the unconditional small-profile `baseSettings`, and command-line
/// macro redefinition is last-wins, so an explicit profile silently overrides
/// the default even when transitive dependencies re-enable default traits.
/// When both are enabled, `liteTables` wins by documented precedence — its
/// defines come last, and macro redefinition is last-wins. Precedence rather
/// than a compile error because documentation symbol-graph extraction enables
/// every trait (ADR 0009).
let tableProfiles: [(trait: String, defines: [(String, String)])] = [
    ("performanceTables", [("ECMULT_WINDOW_SIZE", "15"), ("COMB_BLOCKS", "43"), ("COMB_TEETH", "6")]),
    ("liteTables", [("ECMULT_WINDOW_SIZE", "4"), ("COMB_BLOCKS", "2"), ("COMB_TEETH", "5")])
]

let moduleDefines: [(trait: String, define: String)] = [
    ("ecdh", "ENABLE_MODULE_ECDH"),
    ("ellswift", "ENABLE_MODULE_ELLSWIFT"),
    ("musig", "ENABLE_MODULE_MUSIG"),
    ("recovery", "ENABLE_MODULE_RECOVERY"),
    ("schnorrsig", "ENABLE_MODULE_SCHNORRSIG"),
    ("uint256", "ENABLE_UINT256")
]

// Default module traits made unconditional on Swift 6.2 releases before 6.2.4.
//
// Xcode 26.0 through 26.2 can resolve the package in an `.xcodeproj` without
// enabling its default traits, leaving the C and Swift targets with no module
// defines at all. The package manifest cannot detect an `.xcodeproj` consumer,
// so those compilers keep the four default modules unconditional everywhere:
// narrowed trait selection becomes inert but the default build links. The
// compiler boundary is host-independent by design: non-Xcode consumers in the
// same window see one consistent, widened but linkable module set; the cost
// is that they also lose narrowing there. Xcode 26.3 (Swift 6.2.4) and newer
// evaluate the trait conditions correctly.
#if compiler(>=6.2) && compiler(<6.2.4)
    let unconditionalModuleTraits: Set<String> = ["ecdh", "musig", "recovery", "schnorrsig"]
#else
    let unconditionalModuleTraits: Set<String> = []
#endif

let package = Package(
    name: "swift-secp256k1",
    products: [
        // WARNING: These APIs should not be considered stable and may change at any time.
        .library(name: "libsecp256k1", targets: ["libsecp256k1"]),
        .library(name: "P256K", targets: ["P256K"])
    ],
    traits: [
        .default(enabledTraits: ["ecdh", "musig", "recovery", "schnorrsig"]),
        .trait(name: "ecdh"),
        .trait(name: "ellswift"),
        .trait(name: "recovery"),
        .trait(name: "schnorrsig"),
        .trait(name: "musig", enabledTraits: ["schnorrsig"]),
        .trait(name: "uint256"),
        .trait(
            name: "performanceTables",
            description: "Desktop-performance lookup tables (~1.1 MiB total: window-15 verification tables, 86 KiB signing table). Application-level opt-in — see README."
        ),
        .trait(
            name: "liteTables",
            description: "Extra-small embedded lookup tables (~2.5 KiB total: window-4 verification tables, 2 KiB signing table). Application-level opt-in — see README."
        )
    ],
    dependencies: Package.Dependency.developmentDependencies,
    targets: [
        .target(
            name: "P256K",
            dependencies: ["libsecp256k1"],
            // The vendored license files must ship in the tree (Apache-2.0
            // §4(a) license text, §4(d) notice) but stay uncompiled —
            // keep both excluded.
            exclude: ["swift-crypto/LICENSE.txt", "swift-crypto/NOTICE.txt"],
            swiftSettings: PackageDescription.SwiftSetting.upcomingFeatures
                + PackageDescription.SwiftSetting.moduleSettings
        ),
        .target(
            name: "libsecp256k1",
            exclude: ["COPYING"],
            cSettings: PackageDescription.CSetting.baseSettings
                + PackageDescription.CSetting.moduleSettings
                + PackageDescription.CSetting.profileSettings
        ),
        .testTarget(
            name: "libsecp256k1BindingsTests",
            dependencies: ["P256K", "libsecp256k1"],
            swiftSettings: PackageDescription.SwiftSetting.upcomingFeatures
                + PackageDescription.SwiftSetting.moduleSettings
        ),
        .testTarget(
            name: "P256KTests",
            dependencies: ["P256K", "libsecp256k1"],
            swiftSettings: PackageDescription.SwiftSetting.upcomingFeatures
                + PackageDescription.SwiftSetting.moduleSettings
        )
    ],
    swiftLanguageModes: [.v6],
    cLanguageStandard: .c89
)

extension Package.Dependency {
    /// Development-only dependencies, excluded at tagged releases.
    ///
    /// When resolved at a tagged release, development tools (formatters, linters, etc.)
    /// are excluded so consumers aren't forced to download them.
    static var developmentDependencies: [Package.Dependency] {
        guard Context.gitInformation?.currentTag == nil else { return [] }
        return [
            .package(url: "https://github.com/csjones/lefthook-plugin.git", exact: "2.3.3"),
            .package(url: "https://github.com/21-DOT-DEV/swift-plugin-tuist.git", exact: "4.218.2"),
            .package(url: "https://github.com/nicklockwood/SwiftFormat.git", exact: "0.64.8"),
            .package(url: "https://github.com/realm/SwiftLint.git", exact: "0.65.1"),
            .package(url: "https://github.com/swiftlang/swift-docc-plugin", exact: "1.5.0")
        ]
    }
}

extension PackageDescription.CSetting {
    /// Basic config values that are universal and require no dependencies.
    ///
    /// The small mobile-first table profile is unconditional and deliberately
    /// not a trait: upstream v0.7.1 ignores the retired `ECMULT_GEN_PREC_BITS`,
    /// and its nothing-specified fallback (window 15, comb 11/6 — ~1 MiB of
    /// tables) is an accident, not an operating point. Opt-in profiles in
    /// `tableProfiles` override these values by ordering.
    static let baseSettings: [Self] = [
        .define("ECMULT_WINDOW_SIZE", to: "8"),
        .define("COMB_BLOCKS", to: "2"),
        .define("COMB_TEETH", to: "5"),
        .define("ENABLE_MODULE_EXTRAKEYS")
    ]

    /// Trait-conditional table-profile overrides. Must be emitted after
    /// `baseSettings` — see `tableProfiles`.
    static let profileSettings: [Self] = tableProfiles.flatMap { profile in
        profile.defines.map { .define($0.0, to: $0.1, .when(traits: [profile.trait])) }
    }

    /// Trait-conditional settings for secp256k1 modules.
    static let moduleSettings: [Self] = moduleDefines.map {
        unconditionalModuleTraits.contains($0.trait)
            ? .define($0.define)
            : .define($0.define, .when(traits: [$0.trait]))
    }
}

extension PackageDescription.SwiftSetting {
    /// Upcoming feature flags opted into ahead of the next language version.
    static let upcomingFeatures: [Self] = [
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("InternalImportsByDefault")
    ]

    /// Trait-conditional settings for secp256k1 modules.
    ///
    /// These uppercase defines are the same module contract the C target
    /// receives (ADR 0011). The source-guard migration uses them directly
    /// rather than the toolchain's `Xcode` condition or a parallel lowercase
    /// trait name. Until that migration lands, existing guards may still
    /// carry the compatibility `Xcode` disjunct.
    static let moduleSettings: [Self] = moduleDefines.map {
        unconditionalModuleTraits.contains($0.trait)
            ? .define($0.define)
            : .define($0.define, .when(traits: [$0.trait]))
    }
}
