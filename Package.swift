// swift-tools-version: 6.0
import PackageDescription

var targets: [Target] = [
    .target(name: "ApertureCore"),
    .testTarget(name: "ApertureCoreTests", dependencies: ["ApertureCore"])
]
var products: [Product] = [.library(name: "ApertureCore", targets: ["ApertureCore"])]

#if os(macOS)
targets.append(.executableTarget(name: "Aperture", dependencies: ["ApertureCore"]))
products.append(.executable(name: "Aperture", targets: ["Aperture"]))
#endif

let package = Package(
    name: "Aperture",
    platforms: [.macOS(.v14)],
    products: products,
    targets: targets
)
