import Foundation

// A scheme and a test plan name their containers and targets by paths from the folder that holds the project,
// workspace or package they belong to.
extension ProjectCheck {
  private static let containerPrefix = "container:"

  static func folder(of path: String) -> String {
    guard let slash = path.lastIndex(of: "/") else { return "" }
    return String(path[...slash])
  }

  // The folder of the project, workspace or package whose shared data holds the scheme.
  static func schemeContainer(_ path: String) -> String? {
    guard let range = path.range(of: "/xcshareddata/xcschemes/") ?? path.range(of: "/xcuserdata/") else {
      return nil
    }
    let owner = String(path[..<range.lowerBound])
    if owner.hasSuffix("/.swiftpm/xcode") || owner == ".swiftpm/xcode" {
      return String(owner.dropLast(".swiftpm/xcode".count))
    }
    return folder(of: owner)
  }

  static func attribute(_ name: String, in line: [UInt8]) -> String? {
    let text = String(decoding: line, as: UTF8.self).trimmingCharacters(in: .whitespaces)
    let opening = "\(name) = \""
    guard text.hasPrefix(opening) else { return nil }
    let rest = text.dropFirst(opening.count)
    guard let close = rest.firstIndex(of: "\"") else { return nil }
    return String(rest[..<close])
  }

  func schemes(projects: [String: XcodeProject], listed: [String: [String]]) -> [Finding] {
    var findings: [Finding] = []
    for file in Rules.byPath(files) where file.path.hasSuffix(".xcscheme") {
      guard let container = Self.schemeContainer(file.path) else { continue }
      var blueprint: (id: String, name: String, line: Int)?
      var blueprintID: (id: String, line: Int)?
      for (index, line) in Text.lines(file.bytes).enumerated() {
        if let value = Self.attribute("reference", in: line), value.hasPrefix(Self.containerPrefix) {
          let plan = String(value.dropFirst(Self.containerPrefix.count))
          if !plan.isEmpty && !exists(container + plan) {
            findings.append(
              Finding(path: file.path, line: index + 1, message: "names the test plan \(plan), which is not there"))
          }
        }
        if let id = Self.attribute("BlueprintIdentifier", in: line) {
          blueprintID = (id, index + 1)
        }
        if let name = Self.attribute("BlueprintName", in: line), let found = blueprintID {
          blueprint = (found.id, name, found.line)
        }
        guard let value = Self.attribute("ReferencedContainer", in: line), value.hasPrefix(Self.containerPrefix)
        else { continue }
        let referenced = String(value.dropFirst(Self.containerPrefix.count))
        defer {
          blueprint = nil
          blueprintID = nil
        }
        guard !referenced.isEmpty else { continue }
        let path = container + referenced
        if !exists(path) {
          findings.append(
            Finding(path: file.path, line: index + 1, message: "names the container \(referenced), which is not there"))
        } else if let blueprint, !has(blueprint.id, named: blueprint.name, in: path, projects, listed) {
          findings.append(
            Finding(
              path: file.path, line: blueprint.line,
              message: "names the target \(blueprint.name), which \(referenced) does not have"))
        }
      }
    }
    return findings
  }

  func testPlans(projects: [String: XcodeProject], listed: [String: [String]]) -> [Finding] {
    let owners = Set(
      files.compactMap { file -> String? in
        let parts = file.path.split(separator: "/", omittingEmptySubsequences: false)
        guard let owner = parts.firstIndex(where: { $0.hasSuffix(".xcodeproj") || $0.hasSuffix(".xcworkspace") })
        else { return file.path.hasSuffix("Package.swift") ? Self.folder(of: file.path) : nil }
        return parts[..<owner].map { "\($0)/" }.joined()
      })
    var findings: [Finding] = []
    for file in Rules.byPath(files) where file.path.hasSuffix(".xctestplan") {
      var container = Self.folder(of: file.path)
      while !container.isEmpty && !owners.contains(container) {
        container = Self.folder(of: String(container.dropLast()))
      }
      let object = try? JSONSerialization.jsonObject(with: Data(file.bytes))
      let targets = ((object as? [String: Any])?["testTargets"] as? [Any] ?? []).compactMap {
        ($0 as? [String: Any])?["target"] as? [String: Any]
      }
      for target in targets {
        guard let path = target["containerPath"] as? String, path.hasPrefix(Self.containerPrefix) else { continue }
        let referenced = String(path.dropFirst(Self.containerPrefix.count))
        guard !referenced.isEmpty else { continue }
        let name = target["name"] as? String ?? ""
        if !exists(container + referenced) {
          findings.append(Finding(path: file.path, message: "names the container \(referenced), which is not there"))
        } else if !has(target["identifier"] as? String ?? "", named: name, in: container + referenced, projects, listed)
        {
          findings.append(
            Finding(path: file.path, message: "tests the target \(name), which \(referenced) does not have"))
        }
      }
    }
    return findings
  }

  // A project read in full is asked for the target's identifier; one that only Xcode read, for its name.
  private func has(
    _ id: String, named name: String, in path: String, _ projects: [String: XcodeProject], _ listed: [String: [String]]
  ) -> Bool {
    if let project = projects[path] {
      return project.targets.contains { $0.id == id || ($0.id == nil && $0.name == name) }
    }
    if let names = listed[path] {
      return names.contains(name)
    }
    return true
  }
}
