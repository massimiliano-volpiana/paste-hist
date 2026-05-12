// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "PasteIt",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "PasteIt", targets: ["PasteIt"])
    ],
    targets: [
        .executableTarget(
            name: "PasteIt",
            path: "Sources/PasteIt",
            exclude: ["Info.plist"],
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ApplicationServices")
            ]
        )
    ]
)
