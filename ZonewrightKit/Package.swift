// swift-tools-version: 6.2

import PackageDescription

let package = Package(
  name: "ZonewrightKit",
  platforms: [.macOS(.v26)],
  products: [
    .library(name: "ZonewrightKit", targets: ["ZoneModel", "DesktopKit", "Library", "Arranging"]),
    .library(name: "DesktopContract", targets: ["DesktopContract"]),
  ],
  targets: [
    .target(name: "ZoneModel"),
    .target(name: "DesktopKit", dependencies: ["ZoneModel"]),
    .target(name: "Library", dependencies: ["ZoneModel"]),
    .target(name: "Arranging", dependencies: ["ZoneModel", "DesktopKit", "Library"]),
    .target(name: "DesktopSimulation", dependencies: ["ZoneModel", "DesktopKit"]),
    .target(name: "DesktopContract", dependencies: ["ZoneModel", "DesktopKit"]),
    .target(name: "TestSupport", path: "Tests/TestSupport"),
    .testTarget(
      name: "ZoneModelTests", dependencies: ["ZoneModel"], resources: [.copy("Fixtures")]),
    .testTarget(
      name: "DesktopKitTests", dependencies: ["DesktopKit", "DesktopContract", "DesktopSimulation"]),
    .testTarget(
      name: "LibraryTests", dependencies: ["Library", "TestSupport"], resources: [.copy("Fixtures")]
    ),
    .testTarget(
      name: "ArrangingTests", dependencies: ["Arranging", "DesktopSimulation", "TestSupport"]),
  ],
  swiftLanguageModes: [.v6]
)
