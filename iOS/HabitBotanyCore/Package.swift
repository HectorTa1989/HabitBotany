// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HabitBotanyCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "HabitBotanyCore", targets: ["HabitBotanyCore"])],
    targets: [
        .target(name: "HabitBotanyCore"),
        .testTarget(name: "HabitBotanyCoreTests", dependencies: ["HabitBotanyCore"])
    ]
)
