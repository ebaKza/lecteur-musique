// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LecteurCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "LecteurCore", targets: ["LecteurCore"])],
    targets: [
        .target(name: "LecteurCore"),
        .testTarget(name: "LecteurCoreTests", dependencies: ["LecteurCore"]),
    ]
)
