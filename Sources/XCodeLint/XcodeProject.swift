import Foundation

// A project in Xcode 27's format, project.xcproj, read for its targets, packages and files. The paths it holds are
// from the folder that holds the .xcodeproj.
struct XcodeProject: Sendable, Equatable {
  struct Target: Sendable, Equatable {
    let name: String
    let id: String?
    let productType: String
    let packageProducts: [String]

    var isTestBundle: Bool { productType.contains("test") }
  }

  struct Package: Sendable, Equatable {
    let isLocal: Bool
    let location: String
  }

  // A file reference names its target with a build phase, as `App/resources`; a folder names its target alone.
  struct Membership: Sendable, Equatable {
    let target: String
    let phase: String?
  }

  struct Reference: Sendable, Equatable {
    let path: String
    let memberships: [Membership]
  }

  struct Folder: Sendable, Equatable {
    let path: String
    let targets: [String]
    let opaque: [String]
    let exclusions: [String: [String]]
    let inclusions: [String: [String]]
  }

  struct Unreadable: Error, Equatable, CustomStringConvertible {
    let description: String
  }

  let path: String
  let targets: [Target]
  let packages: [Package]
  let references: [Reference]
  let folders: [Folder]

  // From the repository root: empty, or ending in a slash.
  var folder: String {
    guard let slash = path.lastIndex(of: "/") else { return "" }
    return String(path[...slash])
  }

  var name: String {
    String(path.split(separator: "/").last ?? "")
  }

  static func parse(_ bytes: [UInt8], path: String) throws -> XcodeProject {
    let object = try? JSONSerialization.jsonObject(with: Data(bytes), options: [.json5Allowed])
    guard let top = object as? [String: Any] else {
      throw Unreadable(description: "not a project file in Xcode's JSON format")
    }
    var references: [Reference] = []
    var folders: [Folder] = []
    collect(top["files"] as? [Any] ?? [], references: &references, folders: &folders)
    let targets = dictionaries(top["targets"]).compactMap { entry -> Target? in
      guard let name = entry["name"] as? String else { return nil }
      let products = dictionaries(entry["package-product-members"]).compactMap { $0["product-name"] as? String }
      return Target(
        name: name, id: entry["id"] as? String, productType: entry["product-type"] as? String ?? "",
        packageProducts: products)
    }
    let packages = dictionaries(top["packages"]).compactMap { entry -> Package? in
      switch entry["kind"] as? String {
      case "local": (entry["path"] as? String).map { Package(isLocal: true, location: $0) }
      case "remote": (entry["repository"] as? String).map { Package(isLocal: false, location: $0) }
      default: nil
      }
    }
    return XcodeProject(
      path: path, targets: targets, packages: packages, references: references, folders: folders)
  }

  private static func dictionaries(_ value: Any?) -> [[String: Any]] {
    (value as? [Any] ?? []).compactMap { $0 as? [String: Any] }
  }

  private static func collect(_ entries: [Any], references: inout [Reference], folders: inout [Folder]) {
    for case let entry as [String: Any] in entries {
      if let children = entry["children"] as? [Any] {
        collect(children, references: &references, folders: &folders)
        continue
      }
      guard let path = entry["path"] as? String, !path.hasPrefix("<") else { continue }
      let membership = entry["target-membership"] as? [String] ?? []
      guard entry["kind"] as? String == "folder" else {
        references.append(Reference(path: path, memberships: membership.map(Self.membership)))
        continue
      }
      var exclusions: [String: [String]] = [:]
      var inclusions: [String: [String]] = [:]
      for exception in dictionaries(entry["membership-exceptions"]) {
        guard let target = exception["target"] as? String else { continue }
        exclusions[target, default: []] += exception["exclusions"] as? [String] ?? []
        inclusions[target, default: []] += exception["inclusions"] as? [String] ?? []
      }
      folders.append(
        Folder(
          path: path, targets: membership, opaque: entry["opaque-folders"] as? [String] ?? [],
          exclusions: exclusions.filter { !$0.value.isEmpty }, inclusions: inclusions.filter { !$0.value.isEmpty }))
    }
  }

  private static func membership(_ text: String) -> Membership {
    guard let slash = text.lastIndex(of: "/") else { return Membership(target: text, phase: nil) }
    return Membership(target: String(text[..<slash]), phase: String(text[text.index(after: slash)...]))
  }
}
