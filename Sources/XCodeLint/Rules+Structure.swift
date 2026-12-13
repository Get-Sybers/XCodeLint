import Foundation

extension Rules {
  private static let pathLabel = Array("path:".utf8)
  private static let sibling = Array("\"../".utf8)
  private static let function = Array("func".utf8)
  private static let prefix = Array("get".utf8)

  private static func isManifest(_ path: String) -> Bool {
    let name = path.split(separator: "/").last.map(String.init) ?? path
    return name == "Package.swift" || (name.hasPrefix("Package@swift-") && name.hasSuffix(".swift"))
  }

  private static func namesSibling(_ line: [UInt8]) -> Bool {
    var index = 0
    while index + pathLabel.count <= line.count {
      if Text.matches(pathLabel, in: line, at: index) {
        let value = Text.skipSpaces(line, from: index + pathLabel.count)
        if Text.matches(sibling, in: line, at: value) {
          return true
        }
      }
      index += 1
    }
    return false
  }

  private static func declaresGetter(_ line: [UInt8]) -> Bool {
    var index = 0
    while index + function.count < line.count {
      let bounded = index == 0 || !(Text.isAlphanumeric(line[index - 1]) || line[index - 1] == 0x5F)
      if bounded, Text.matches(function, in: line, at: index), Text.isSpace(line[index + function.count]) {
        let name = Text.skipSpaces(line, from: index + function.count)
        let capital = name + prefix.count
        if Text.matches(prefix, in: line, at: name), capital < line.count, line[capital] >= 0x41, line[capital] <= 0x5A
        {
          return true
        }
      }
      index += 1
    }
    return false
  }

  // A committed manifest depends on no package beside the repository.
  static func siblingPaths(_ files: [LintFile]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) where isManifest(file.path) {
      for (index, line) in Text.lines(file.bytes).enumerated() where namesSibling(line) {
        findings.append(
          Finding(path: file.path, line: index + 1, message: "sibling path dependency in a committed manifest"))
      }
    }
    return findings
  }

  static func prefixedNames(_ files: [LintFile]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) where file.path.hasSuffix(".swift") {
      for (index, line) in Text.lines(file.bytes).enumerated() where declaresGetter(line) {
        findings.append(
          Finding(path: file.path, line: index + 1, message: "get-prefixed function; name the verb of the work"))
      }
    }
    return findings
  }

  static func propertyLists(_ files: [LintFile]) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) where file.path.hasSuffix(".plist") || file.path.hasSuffix(".entitlements") {
      let parsed = try? unsafe PropertyListSerialization.propertyList(from: Data(file.bytes), format: nil)
      if parsed == nil {
        findings.append(Finding(path: file.path, message: "not a well-formed property list"))
      }
    }
    return findings
  }
}
