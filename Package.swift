// swift-tools-version: 6.2
import PackageDescription

let settings: [SwiftSetting] = [
  .swiftLanguageMode(.v6),
  .enableUpcomingFeature("ExistentialAny"),
  .enableUpcomingFeature("InternalImportsByDefault"),
  .enableUpcomingFeature("MemberImportVisibility"),
  .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
  .strictMemorySafety(),
  .treatAllWarnings(as: .error),
]

let package = Package(
  name: "XCodeLint",
  platforms: [.macOS(.v15)],
  products: [
    .executable(name: "XCodeLint", targets: ["XCodeLint"])
  ],
  targets: [
    .executableTarget(name: "XCodeLint", swiftSettings: settings),
    .testTarget(
      name: "XCodeLintTests", dependencies: ["XCodeLint"], resources: [.copy("testdata")], swiftSettings: settings),
  ]
)
