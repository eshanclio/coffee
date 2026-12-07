// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Coffee",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "Coffee", targets: ["Coffee"])
    ],
    targets: [
        .target(name: "CoffeeCore"),
        .executableTarget(name: "Coffee", dependencies: ["CoffeeCore"]),
        .testTarget(name: "CoffeeCoreTests", dependencies: ["CoffeeCore"])
    ]
)
