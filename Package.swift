// swift-tools-version: 5.9
import PackageDescription

// One executable: the menu bar app, which is also the `daybreak` command. `build.sh` wraps it
// into Daybreak.app; a package on its own does not make an app bundle.
let package = Package(
  name: "Daybreak",
  platforms: [.macOS(.v14)],
  targets: [
    .executableTarget(name: "Daybreak"),
    .testTarget(name: "DaybreakTests", dependencies: ["Daybreak"]),
  ]
)
