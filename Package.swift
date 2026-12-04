// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "UmpireCore",
    products: [.library(name: "UmpireCore", targets: ["UmpireCore"])],
    targets: [
        .target(name: "UmpireCore"),
        .testTarget(name: "UmpireCoreTests", dependencies: ["UmpireCore"])
    ]
)
