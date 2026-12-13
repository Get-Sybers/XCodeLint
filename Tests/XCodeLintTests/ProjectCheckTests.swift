import Foundation
import Testing

@testable import XCodeLint

struct ProjectCheckTests {
  struct StubXcode: XcodeQueries {
    var unreadable: String?
    var settings: [String: [String: String]] = [
      "App": ["ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon", "INFOPLIST_FILE": "App/Info.plist"]
    ]

    func targets(of project: String) throws -> [String] {
      if let unreadable {
        throw XcodeProject.Unreadable(description: unreadable)
      }
      return ["App", "AppTests"]
    }

    func settings(of project: String) throws -> [String: [String: String]] {
      settings
    }

    func products(ofPackage path: String) throws -> [String] {
      [URL(filePath: path).lastPathComponent]
    }
  }

  static let scheme = "App.xcodeproj/xcshareddata/xcschemes/App.xcscheme"
  static let members = [
    "App/Guide.md: target App copies this document or script into its product",
    "App/Kept/Package.swift: target App builds from a folder that holds this package",
    "App/Modules/Two/Thing.swift: target App compiles another file of this name, App/Modules/One/Thing.swift",
    "App/Resources/Two/kinds.json: target App copies another file to this name, App/Resources/One/kinds.json",
    "App/Tools/build.py: target App copies this document or script into its product",
    "Notes.md: target App copies this document or script into its product",
  ]
  static let asked = [
    "App/Info.plist: target App copies its own Info.plist into its product",
    "App.xcodeproj: target App names the app icon AppIcon, and none of its files is AppIcon.icon or an asset "
      + "catalogue's AppIcon.appiconset",
  ]
  static let named = [
    "\(scheme):21: names the target Gone, which App.xcodeproj does not have",
    "\(scheme):36: names the test plan Moved.xctestplan, which is not there",
    "Plans/App.xctestplan: tests the target Gone, which App.xcodeproj does not have",
  ]

  static func project() throws -> URL {
    try Fixture.directory().appending(path: "project", directoryHint: .isDirectory)
  }

  static func check(_ root: URL, xcode: (any XcodeQueries)?) throws -> ProjectCheck.Outcome {
    let paths = try Fixture.paths(under: root)
    return ProjectCheck(root: root, files: try RepositoryFiles.load(root: root, paths: paths), xcode: xcode).run()
  }

  @Test func findsWhatTheFixtureBreaks() throws {
    let outcome = try Self.check(Self.project(), xcode: StubXcode())
    #expect(
      rendered(outcome.findings) == [
        "App.xcodeproj: names Gone.txt, which is not there",
        "App.xcodeproj: names the package Engine, which is not there",
        "App.xcodeproj: target App links the package product Engine, which none of its packages has",
      ] + Self.members + Self.asked + Self.named)
    #expect(outcome.notes.isEmpty)
  }

  @Test func withoutXcodeTheSettingsAndPackagesGoUnchecked() throws {
    let outcome = try Self.check(Self.project(), xcode: nil)
    #expect(
      rendered(outcome.findings) == [
        "App.xcodeproj: names Gone.txt, which is not there",
        "App.xcodeproj: names the package Engine, which is not there",
      ] + Self.members + Self.named)
  }

  @Test func aProjectXcodeCannotReadIsStillReadForItsFiles() throws {
    let outcome = try Self.check(Self.project(), xcode: StubXcode(unreadable: "the package Engine is missing"))
    #expect(
      rendered(outcome.findings) == [
        "App.xcodeproj: Xcode cannot read the project: the package Engine is missing",
        "App.xcodeproj: names Gone.txt, which is not there",
        "App.xcodeproj: names the package Engine, which is not there",
        "App.xcodeproj: target App links the package product Engine, which none of its packages has",
      ] + Self.members + Self.named)
  }

  // The fixture with each fault put right, the way the restructure of a repository is put right.
  static func mended() throws -> URL {
    let root = try TemporaryDirectory.make()
    try FileManager.default.copyItem(at: project(), to: root.appending(path: "project"))
    let mended = root.appending(path: "project", directoryHint: .isDirectory)
    for path in [
      "App/Guide.md", "App/Tools", "App/Kept", "App/Modules/Two", "App/Resources/Two", "App/Modules/module.modulemap",
      "App/Resources/Assets.xcassets/banner.png", "Notes.md",
    ] {
      try FileManager.default.removeItem(at: mended.appending(path: path))
    }
    try FileManager.default.moveItem(
      at: mended.appending(path: "App/Resources/Assets.xcassets/AppIcon.icon"),
      to: mended.appending(path: "App/Resources/AppIcon.icon"))
    try edit(mended, "App.xcodeproj/project.xcproj") {
      $0.replacing("    { \"kind\": \"local\", \"path\": \"Engine\" },\n", with: "")
        .replacing("\"product-name\": \"Engine\"", with: "\"product-name\": \"Core\"")
        .replacing("    { \"path\": \"Notes.md\", \"target-membership\": [ \"App/resources\" ] },\n", with: "")
        .replacing("    { \"path\": \"Gone.txt\" },\n", with: "")
        .replacing(
          "{ \"kind\": \"folder\", \"path\": \"App\", \"target-membership\": [ \"App\" ] },",
          with: "{ \"kind\": \"folder\", \"path\": \"App\", \"target-membership\": [ \"App\" ], "
            + "\"membership-exceptions\": [ { \"target\": \"App\", \"exclusions\": [ \"Info.plist\" ] } ] },")
    }
    try edit(mended, "App.xcodeproj/xcshareddata/xcschemes/App.xcscheme") {
      $0.replacing("A00000000000000000000009", with: "A00000000000000000000002")
        .replacing("\"Gone\"", with: "\"AppTests\"")
        .replacing("container:Moved.xctestplan", with: "container:Plans/App.xctestplan")
    }
    try edit(mended, "Plans/App.xctestplan") {
      $0.replacing("A00000000000000000000009", with: "A00000000000000000000001").replacing("\"Gone\"", with: "\"App\"")
    }
    return root
  }

  static func edit(_ root: URL, _ path: String, _ change: (String) -> String) throws {
    let url = root.appending(path: path)
    try Data(change(try String(contentsOf: url, encoding: .utf8)).utf8).write(to: url)
  }

  @Test func theMendedFixtureHasNoFinding() throws {
    let root = try Self.mended()
    defer { TemporaryDirectory.remove(root) }
    let outcome = try Self.check(root.appending(path: "project"), xcode: StubXcode())
    #expect(outcome.findings.isEmpty)
  }

  struct Container: Sendable, CustomTestStringConvertible {
    let scheme: String
    let folder: String?

    init(_ scheme: String, _ folder: String?) {
      self.scheme = scheme
      self.folder = folder
    }

    var testDescription: String { scheme }
  }

  static let containers: [Container] = [
    Container("App.xcodeproj/xcshareddata/xcschemes/App.xcscheme", ""),
    Container("Mac/App.xcodeproj/xcshareddata/xcschemes/App.xcscheme", "Mac/"),
    Container("Mac/App.xcworkspace/xcshareddata/xcschemes/App.xcscheme", "Mac/"),
    Container("Kit/.swiftpm/xcode/xcshareddata/xcschemes/Kit.xcscheme", "Kit/"),
    Container(".swiftpm/xcode/xcshareddata/xcschemes/Kit.xcscheme", ""),
    Container("App.xcodeproj/xcuserdata/me.xcuserdatad/xcschemes/App.xcscheme", ""),
    Container("Schemes/App.xcscheme", nil),
  ]

  @Test(arguments: containers) func findsTheFolderASchemeNamesPathsFrom(_ container: Container) {
    #expect(ProjectCheck.schemeContainer(container.scheme) == container.folder)
  }

  @Test func readsTheReasonXcodeGives() {
    let errors = """
      2026-12-13 20:19:01.665 xcodebuild[1:2] Writing error result bundle to /tmp/a.xcresult
      xcodebuild: error: Unable to read project 'App.xcodeproj'.
      \tReason: Failed to open “App.xcodeproj”.

      Missing required value for key “localizations” at “”

      \tThese types of problems are typically introduced by invalid version control conflict resolutions.
      """
    #expect(
      Xcodebuild.reason(errors)
        == "Unable to read project 'App.xcodeproj'. Missing required value for key “localizations” at “”")
    #expect(Xcodebuild.reason("") == "no reason given")
    #expect(Xcodebuild.reason("something odd\n") == "something odd")
  }

  // Asks the Xcode of this machine, so it runs only where xcodebuild is found.
  @Test(.enabled(if: Xcodebuild.find(root: URL(filePath: "/"), environment: nil) != nil))
  func xcodebuildGivesTheSettings() throws {
    let root = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(root) }
    let copy = root.appending(path: "project", directoryHint: .isDirectory)
    try FileManager.default.copyItem(at: Self.project(), to: copy)
    try Self.edit(copy, "App.xcodeproj/project.xcproj") {
      $0.replacing("    { \"kind\": \"local\", \"path\": \"Engine\" },\n", with: "")
    }
    let environment = GitFilesTests.isolated()
    _ = try GitFiles.run(["init", "-q"], in: copy, environment: environment)
    let outcome = LintCommand.run(
      arguments: [copy.path(percentEncoded: false)], currentDirectory: "/", environment: environment)
    #expect(outcome.status == 1)
    #expect(outcome.errors.isEmpty)
    let lines = outcome.output.split(separator: "\n").map(String.init)
    for line in Self.asked + Self.members + Self.named {
      #expect(lines.contains(line))
    }
    #expect(!lines.contains { $0.contains("Xcode cannot read the project") })
  }
}
