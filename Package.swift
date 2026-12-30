// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "swift-sdk",
    platforms: [.macOS(.v14), .iOS(.v17), .tvOS(.v16), .watchOS(.v9), .visionOS(.v1)],
    products: [
        .library(name: "TurnkeyEncoding", targets: ["TurnkeyEncoding"]),
        .library(name: "TurnkeyTypes", targets: ["TurnkeyTypes"]),
        .library(name: "TurnkeyHttp", targets: ["TurnkeyHttp"]),
        .library(name: "TurnkeyCrypto", targets: ["TurnkeyCrypto"]),
        .library(name: "TurnkeyKeyManager", targets: ["TurnkeyKeyManager"]),
        .library(name: "TurnkeyPasskeys", targets: ["TurnkeyPasskeys"]),
        .library(name: "TurnkeyStamper", targets: ["TurnkeyStamper"]),
        .library(name: "TurnkeySwift", targets: ["TurnkeySwift"]),
    ],
    dependencies: [
        .package(url: "https://github.com/anquii/Base58Check.git", exact: "1.0.1"),
        .package(url: "https://github.com/apple/swift-http-types", exact: "1.4.0"),
    ],
    targets: [
        .target(
            name: "CTurnkeyMLDSA",
            exclude: ["VENDORED.md", "mldsa/LICENSE", "mldsa/mldsa_native_config.h"],
            sources: ["mldsa/mldsa_native.c", "shim.c"],
            cSettings: [
                .define("MLD_CONFIG_FILE", to: "\"turnkey_mldsa_config.h\""),
                .headerSearchPath("."),
            ],
            linkerSettings: [.linkedFramework("Security")]
        ),
        .target(name: "TurnkeyEncoding", dependencies: []),
        .target(name: "TurnkeyTypes", dependencies: []),
        .target(
            name: "TurnkeyHttp",
            dependencies: [
                "TurnkeyTypes",
                "TurnkeyStamper",
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ]),
        .target(
            name: "TurnkeyCrypto",
            dependencies: [
                "TurnkeyEncoding",
                "CTurnkeyMLDSA",
                .product(name: "Base58Check", package: "Base58Check")
            ]
        ),
        .target(
            name: "TurnkeyKeyManager",
            dependencies: [
                "TurnkeyCrypto"
            ]
        ),
        .target(name: "TurnkeyPasskeys", dependencies: ["TurnkeyEncoding", "TurnkeyCrypto", "TurnkeyTypes"]),
        .target(
            name: "TurnkeyStamper",
            dependencies: ["TurnkeyPasskeys", "TurnkeyCrypto", "TurnkeyKeyManager"]),
        .target(
            name: "TurnkeySwift",
            dependencies: [
                "TurnkeyHttp",
                "TurnkeyStamper",
                "TurnkeyCrypto",
                "TurnkeyPasskeys",
                "TurnkeyEncoding",
                "TurnkeyKeyManager",
            ]),
        .target(
            name: "ScopedRecoveryExample",
            dependencies: [
                "TurnkeyHttp",
                "TurnkeyPasskeys",
                "TurnkeyStamper",
                "TurnkeySwift",
                "TurnkeyTypes",
            ],
            path: "Examples/scoped-recovery",
            exclude: ["README.md"]
        ),
        // Test-only: signs with a caller-supplied rnd for known-answer tests. Not in products.
        .target(
            name: "CTurnkeyMLDSATestSupport",
            dependencies: ["CTurnkeyMLDSA"],
            path: "Tests/CTurnkeyMLDSATestSupport",
            cSettings: [
                .define("MLD_CONFIG_FILE", to: "\"turnkey_mldsa_config.h\""),
                .headerSearchPath("../../Sources/CTurnkeyMLDSA"),
            ]
        ),
        .testTarget(name: "TurnkeyHttpTests", dependencies: ["TurnkeyHttp", "TurnkeyTypes", "TurnkeyStamper", "TurnkeyCrypto", "TurnkeyEncoding", "ScopedRecoveryExample"]),
        .testTarget(name: "TurnkeySwiftTests", dependencies: ["TurnkeySwift"]),
        .testTarget(
            name: "TurnkeyStamperTests",
            dependencies: ["TurnkeyStamper", "TurnkeyCrypto", "CTurnkeyMLDSATestSupport"],
            resources: [.copy("Fixtures")]
        ),

    ]
)
