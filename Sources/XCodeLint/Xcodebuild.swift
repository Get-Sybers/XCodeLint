import Foundation

// Asks the command-line tools of the selected Xcode, through xcrun, so that DEVELOPER_DIR is honoured.
struct Xcodebuild: XcodeQueries {
  static let xcrun = "/usr/bin/xcrun"

  let root: URL
  let environment: [String: String]?

  static func find(root: URL, environment: [String: String]?) -> Xcodebuild? {
    guard FileManager.default.isExecutableFile(atPath: xcrun),
      let found = try? Subprocess.run(xcrun, ["--find", "xcodebuild"], in: root, environment: environment),
      found.status == 0
    else { return nil }
    return Xcodebuild(root: root, environment: environment)
  }

  func targets(of project: String) throws -> [String] {
    let listed = try Subprocess.run(
      Self.xcrun, ["xcodebuild", "-list", "-json", "-project", project], in: root, environment: environment)
    guard listed.status == 0 else {
      throw XcodeProject.Unreadable(description: Self.reason(listed.errors))
    }
    let object = try? JSONSerialization.jsonObject(with: Data(listed.output))
    let described = (object as? [String: Any])?["project"] as? [String: Any]
    return described?["targets"] as? [String] ?? []
  }

  func settings(of project: String) throws -> [String: [String: String]] {
    let base = ["xcodebuild", "-showBuildSettings", "-json", "-project", project, "-alltargets"]
    var shown = try Subprocess.run(
      Self.xcrun, base + ["-disableAutomaticPackageResolution"], in: root, environment: environment)
    if shown.status != 0 {
      shown = try Subprocess.run(Self.xcrun, base, in: root, environment: environment)
    }
    guard shown.status == 0 else {
      throw XcodeProject.Unreadable(description: Self.reason(shown.errors))
    }
    var settings: [String: [String: String]] = [:]
    let object = try? JSONSerialization.jsonObject(with: Data(shown.output))
    for case let entry as [String: Any] in object as? [Any] ?? [] {
      guard let target = entry["target"] as? String, settings[target] == nil else { continue }
      settings[target] = (entry["buildSettings"] as? [String: Any] ?? [:]).compactMapValues { $0 as? String }
    }
    return settings
  }

  func products(ofPackage path: String) throws -> [String] {
    let dumped = try Subprocess.run(
      Self.xcrun, ["swift", "package", "dump-package", "--package-path", path], in: root, environment: environment)
    guard dumped.status == 0 else {
      throw XcodeProject.Unreadable(description: Self.reason(dumped.errors))
    }
    let object = try? JSONSerialization.jsonObject(with: Data(dumped.output))
    return ((object as? [String: Any])?["products"] as? [Any] ?? []).compactMap {
      ($0 as? [String: Any])?["name"] as? String
    }
  }

  private static let boilerplate = ["Reason:", "Failed to open", "These types of problems", "Open the project file"]

  // The line that says what went wrong, without the tool's name, and the first line of the reason Xcode gives below.
  static func reason(_ errors: String) -> String {
    let lines = errors.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    guard let index = lines.firstIndex(where: { $0.contains("error: ") }),
      let range = lines[index].range(of: "error: ")
    else {
      return lines.first ?? "no reason given"
    }
    var reason = String(lines[index][range.upperBound...])
    let detail = lines[(index + 1)...].first { line in !boilerplate.contains { line.hasPrefix($0) } }
    if let detail, !detail.contains("xcodebuild[") {
      reason += " \(detail)"
    }
    return reason
  }
}
