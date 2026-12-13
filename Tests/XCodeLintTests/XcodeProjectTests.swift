import Foundation
import Testing

@testable import XCodeLint

struct XcodeProjectTests {
  static let text = """
    {
      "packages": [
        { "kind": "local", "path": "Engine", },
        { "kind": "remote", "repository": "https://example.com/Tool", "version": { "up-to-next-major-version": "1.0.0" } },
      ],
      "files": [
        { "path": "README.md" },
        { "path": "Notes.md", "target-membership": [ "App/resources" ] },
        {
          "kind": "group",
          "name": "App",
          "children": [
            {
              "kind": "folder",
              "path": "App",
              "target-membership": [ "App" ],
              "opaque-folders": [ "Kept" ],
              "membership-exceptions": [
                { "target": "App", "exclusions": [ "Kept", "Info.plist" ] },
                { "target": "AppTests", "inclusions": [ "Shared.swift" ] },
              ],
            },
          ],
        },
        { "kind": "group", "name": "Products", "children": [ { "path": "<PRODUCTS>/App.app" } ] },
      ],
      "targets": [
        {
          "name": "App",
          "id": "A1",
          "product-type": "application",
          "package-product-members": [ { "product-name": "Engine" } ],
        },
        { "name": "AppTests", "product-type": "bundle.unit-test" },
      ],
    }
    """

  @Test func readsTheProjectFile() throws {
    let project = try XcodeProject.parse(Array(Self.text.utf8), path: "Mac/App.xcodeproj")
    #expect(project.folder == "Mac/")
    #expect(project.name == "App.xcodeproj")
    #expect(
      project.targets == [
        XcodeProject.Target(name: "App", id: "A1", productType: "application", packageProducts: ["Engine"]),
        XcodeProject.Target(name: "AppTests", id: nil, productType: "bundle.unit-test", packageProducts: []),
      ])
    #expect(!project.targets[0].isTestBundle && project.targets[1].isTestBundle)
    #expect(
      project.packages == [
        XcodeProject.Package(isLocal: true, location: "Engine"),
        XcodeProject.Package(isLocal: false, location: "https://example.com/Tool"),
      ])
    #expect(
      project.references == [
        XcodeProject.Reference(path: "README.md", memberships: []),
        XcodeProject.Reference(
          path: "Notes.md", memberships: [XcodeProject.Membership(target: "App", phase: "resources")]),
      ])
    #expect(
      project.folders == [
        XcodeProject.Folder(
          path: "App", targets: ["App"], opaque: ["Kept"], exclusions: ["App": ["Kept", "Info.plist"]],
          inclusions: ["AppTests": ["Shared.swift"]])
      ])
  }

  @Test(arguments: ["", "[]", "{ not json"]) func refusesWhatIsNoProject(_ text: String) {
    #expect(throws: XcodeProject.Unreadable.self) {
      try XcodeProject.parse(Array(text.utf8), path: "App.xcodeproj")
    }
  }

  struct RoleCase: Sendable, CustomTestStringConvertible {
    let path: String
    let phase: String?
    let role: XcodeProject.Member.Role

    init(_ path: String, _ phase: String?, _ role: XcodeProject.Member.Role) {
      self.path = path
      self.phase = phase
      self.role = role
    }

    var testDescription: String { "\(path) \(phase ?? "folder")" }
  }

  static let roles: [RoleCase] = [
    RoleCase("A.swift", nil, .compiled),
    RoleCase("Shaders.metal", nil, .compiled),
    RoleCase("Model.xcdatamodeld", nil, .compiled),
    RoleCase("Guide.docc", nil, .compiled),
    RoleCase("Assets.xcassets", nil, .built),
    RoleCase("AppIcon.icon", nil, .built),
    RoleCase("Localizable.xcstrings", nil, .built),
    RoleCase("data.json", nil, .copied),
    RoleCase("README.md", nil, .copied),
    RoleCase("Info.plist", nil, .copied),
    RoleCase("A.h", nil, .other),
    RoleCase("module.modulemap", nil, .other),
    RoleCase("Base.xcconfig", nil, .other),
    RoleCase("README.md", "resources", .copied),
    RoleCase("Assets.xcassets", "resources", .built),
    RoleCase("A.swift", "compile-sources", .compiled),
    RoleCase("Lib.framework", "frameworks", .other),
  ]

  @Test(arguments: roles) func givesEachFileItsRole(_ testCase: RoleCase) {
    #expect(XcodeProject.role(of: testCase.path, phase: testCase.phase) == testCase.role)
  }

  @Test func aLocalisedFileKeepsItsFolderInTheProduct() {
    #expect(XcodeProject.Member(path: "App/en.lproj/Main.strings", role: .copied).output == "en.lproj/Main.strings")
    #expect(XcodeProject.Member(path: "App/Data/main.json", role: .copied).output == "main.json")
  }

  @Test func membersFollowTheFoldersAndTheirExceptions() throws {
    let root = try TemporaryDirectory.make()
    defer { TemporaryDirectory.remove(root) }
    for path in [
      "Mac/App/Main.swift", "Mac/App/Info.plist", "Mac/App/Kept/a.json", "Mac/App/Kept/b.json", "Mac/App/Shared.swift",
      "Mac/App/Assets.xcassets/Contents.json", "Mac/App/.DS_Store", "Mac/Notes.md",
    ] {
      try GitFilesTests.write("x\n", to: path, in: root)
    }
    let project = try XcodeProject.parse(Array(Self.text.utf8), path: "Mac/App.xcodeproj")
    #expect(
      project.members(of: "App", root: root) == [
        XcodeProject.Member(path: "Mac/Notes.md", role: .copied),
        XcodeProject.Member(path: "Mac/App/Assets.xcassets", role: .built),
        XcodeProject.Member(path: "Mac/App/Main.swift", role: .compiled),
        XcodeProject.Member(path: "Mac/App/Shared.swift", role: .compiled),
      ])
    #expect(
      project.members(of: "AppTests", root: root) == [
        XcodeProject.Member(path: "Mac/App/Shared.swift", role: .compiled)
      ])
  }
}
