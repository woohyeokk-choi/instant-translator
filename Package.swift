// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "InstantTranslator",
    products: [
        .executable(
            name: "InstantTranslator",
            targets: ["InstantTranslator"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "InstantTranslator",
            dependencies: [],
            path: "Sources/InstantTranslator",
            linkerSettings: [
                .linkedFramework("Carbon"),
            ]
        )
    ]
)
