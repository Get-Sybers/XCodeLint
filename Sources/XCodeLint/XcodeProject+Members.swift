import Foundation

// What a target builds from its files, worked out as Xcode does: a synchronized folder gives each item under it, a
// folder Xcode treats as one file or that the project marks opaque is one item, and an exception removes an item.
extension XcodeProject {
  struct Member: Sendable, Equatable {
    enum Role: Sendable, Equatable {
      case compiled
      case copied
      case built
      case other
    }

    let path: String
    let role: Role

    var name: String { String(path.split(separator: "/").last ?? "") }

    var fileExtension: String {
      guard let dot = name.lastIndex(of: "."), dot != name.startIndex else { return "" }
      return name[name.index(after: dot)...].lowercased()
    }

    // Where a copied file lands in the product: a localised file keeps its .lproj folder.
    var output: String {
      let parts = path.split(separator: "/")
      guard parts.count > 1, parts[parts.count - 2].hasSuffix(".lproj") else { return name }
      return "\(parts[parts.count - 2])/\(name)"
    }
  }

  private static let sources: Set<String> = [
    "swift", "m", "mm", "c", "cc", "cpp", "cxx", "metal", "s", "docc", "xcdatamodeld", "xcdatamodel",
    "xcmappingmodel", "intentdefinition", "mlmodel", "mlpackage", "iig",
  ]
  private static let builtResources: Set<String> = [
    "xcassets", "icon", "storyboard", "xib", "xcstrings", "stringsdict",
  ]
  private static let unbuilt: Set<String> = [
    "h", "hh", "hpp", "modulemap", "xcconfig", "entitlements", "xctestplan", "xcfilelist", "pch",
  ]
  private static let wrappers: Set<String> = [
    "xcassets", "icon", "docc", "xcdatamodeld", "xcdatamodel", "xcmappingmodel", "bundle", "app", "framework",
    "xcframework", "storyboardc", "nib", "scnassets", "rcproject", "mlpackage", "mlmodelc", "playground",
    "playgroundbook", "xcstickers", "rkassets", "reality", "plugin", "appex", "xpc", "kext", "xcodeproj",
    "xcworkspace",
  ]

  static func role(of path: String, phase: String?) -> Member.Role {
    let ext = Member(path: path, role: .other).fileExtension
    switch phase {
    case "compile-sources": return .compiled
    case "resources": return builtResources.contains(ext) ? .built : .copied
    case nil:
      if sources.contains(ext) { return .compiled }
      if builtResources.contains(ext) { return .built }
      return unbuilt.contains(ext) ? .other : .copied
    default: return .other
    }
  }

  func members(of target: String, root: URL) -> [Member] {
    var members: [Member] = []
    for reference in references {
      for membership in reference.memberships where membership.target == target {
        members.append(
          Member(path: folder + reference.path, role: Self.role(of: reference.path, phase: membership.phase)))
      }
    }
    for item in folders {
      let included = item.inclusions[target]
      guard item.targets.contains(target) || included != nil else { continue }
      let excluded = Set(item.exclusions[target] ?? [])
      let base = root.appending(path: folder + item.path, directoryHint: .isDirectory)
      for relative in Self.items(under: base, opaque: Set(item.opaque), prefix: "") where !excluded.contains(relative) {
        if let included, !included.contains(where: { relative == $0 || relative.hasPrefix($0 + "/") }) {
          continue
        }
        members.append(Member(path: "\(folder)\(item.path)/\(relative)", role: Self.role(of: relative, phase: nil)))
      }
    }
    return members
  }

  // Hidden files are not items; names come in byte order so that findings do not depend on the file system.
  private static func items(under url: URL, opaque: Set<String>, prefix: String) -> [String] {
    let names = (try? FileManager.default.contentsOfDirectory(atPath: url.path(percentEncoded: false))) ?? []
    var items: [String] = []
    for name in names.sorted(by: { $0.utf8.lexicographicallyPrecedes($1.utf8) }) where !name.hasPrefix(".") {
      let relative = prefix.isEmpty ? name : "\(prefix)/\(name)"
      let child = url.appending(path: name)
      guard let values = try? child.resolvingSymlinksInPath().resourceValues(forKeys: [.isDirectoryKey]) else {
        continue
      }
      let isWrapper = wrappers.contains(Member(path: name, role: .other).fileExtension)
      if values.isDirectory == true && !opaque.contains(relative) && !isWrapper {
        items += Self.items(under: child, opaque: opaque, prefix: relative)
      } else {
        items.append(relative)
      }
    }
    return items
  }
}
