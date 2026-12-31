// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "Engine", platforms: [.macOS(.v13)],
  targets: [
    .target(name: "Engine", path: "App/Core"),
    .testTarget(name: "EngineTests", dependencies: ["Engine"], path: "Tests"),
  ])
