import Foundation

// The checks that read an Xcode project: whether Xcode can read it, the paths and packages it names, the files each
// target builds and the settings Xcode gives the target, and the schemes and test plans that name its targets.
struct ProjectCheck {
  struct Outcome: Sendable, Equatable {
    var findings: [Finding] = []
    var notes: [String] = []
  }

  private static let objectExtensions: Set<String> = ["swift", "m", "mm", "c", "cc", "cpp", "cxx"]
  private static let documents: Set<String> = ["md", "markdown", "py", "sh", "rb", "pl"]

  let root: URL
  let files: [LintFile]
  let xcode: (any XcodeQueries)?

  static func isProjectFile(_ path: String) -> Bool {
    path.hasSuffix(".xcodeproj/project.xcproj") || path.hasSuffix(".xcodeproj/project.pbxproj")
      || path.hasSuffix(".xcscheme") || path.hasSuffix(".xctestplan")
  }

  func run() -> Outcome {
    var outcome = Outcome()
    var projects: [String: XcodeProject] = [:]
    var listed: [String: [String]] = [:]
    var unreadable: Set<String> = []
    for file in Rules.byPath(files) {
      let isJSON = file.path.hasSuffix(".xcodeproj/project.xcproj")
      guard isJSON || file.path.hasSuffix(".xcodeproj/project.pbxproj") else { continue }
      let project = String(file.path.split(separator: "/").dropLast().joined(separator: "/"))
      if let xcode {
        do {
          listed[project] = try xcode.targets(of: project)
        } catch {
          outcome.findings.append(Finding(path: project, message: "Xcode cannot read the project: \(error)"))
          unreadable.insert(project)
        }
      }
      guard isJSON else {
        guard !unreadable.contains(project) else { continue }
        outcome.findings += settingsWithoutMembers(of: project, notes: &outcome.notes)
        continue
      }
      do {
        projects[project] = try XcodeProject.parse(file.bytes, path: project)
      } catch {
        if xcode == nil {
          outcome.findings.append(Finding(path: project, message: "\(error)"))
        } else {
          outcome.notes.append("\(project): \(error); its targets were not checked")
        }
      }
    }
    for path in projects.keys.sorted(by: { $0.utf8.lexicographicallyPrecedes($1.utf8) }) {
      if let project = projects[path] {
        outcome.findings += check(project, askingXcode: !unreadable.contains(path), notes: &outcome.notes)
      }
    }
    outcome.findings += schemes(projects: projects, listed: listed)
    outcome.findings += testPlans(projects: projects, listed: listed)
    return outcome
  }

  func exists(_ path: String) -> Bool {
    FileManager.default.fileExists(atPath: root.appending(path: path).path(percentEncoded: false))
  }

  private func check(_ project: XcodeProject, askingXcode: Bool, notes: inout [String]) -> [Finding] {
    var findings: [Finding] = []
    for path in project.references.map(\.path) + project.folders.map(\.path) where !exists(project.folder + path) {
      findings.append(Finding(path: project.path, message: "names \(path), which is not there"))
    }
    var products: Set<String> = []
    var everyProductKnown = xcode != nil && project.packages.allSatisfy(\.isLocal)
    for package in project.packages where package.isLocal {
      let folder = project.folder + package.location
      if !exists(folder) {
        findings.append(
          Finding(path: project.path, message: "names the package \(package.location), which is not there"))
        continue
      }
      if !exists(folder + "/Package.swift") {
        findings.append(
          Finding(path: project.path, message: "names the package \(package.location), which has no Package.swift"))
        continue
      }
      do {
        if let xcode {
          products.formUnion(try xcode.products(ofPackage: root.appending(path: folder).path(percentEncoded: false)))
        }
      } catch {
        everyProductKnown = false
        notes.append("\(project.path): the package \(package.location) could not be read: \(error)")
      }
    }
    var settings: [String: [String: String]] = [:]
    if let xcode, askingXcode {
      do {
        settings = try xcode.settings(of: project.path)
      } catch {
        notes.append("\(project.path): Xcode gave no build settings: \(error)")
      }
    }
    for target in project.targets {
      if everyProductKnown {
        for product in target.packageProducts where !products.contains(product) {
          findings.append(
            Finding(
              path: project.path,
              message: "target \(target.name) links the package product \(product), which none of its packages has"))
        }
      }
      findings += members(of: target, in: project, settings: settings[target.name] ?? [:])
    }
    return findings
  }

  private func members(
    of target: XcodeProject.Target, in project: XcodeProject, settings: [String: String]
  )
    -> [Finding]
  {
    let label = "target \(target.name)"
    let members = project.members(of: target.name, root: root).sorted {
      $0.path.utf8.lexicographicallyPrecedes($1.path.utf8)
    }
    var findings: [Finding] = []
    var compiled: [String: String] = [:]
    var copied: [String: String] = [:]
    for member in members {
      if member.name == "Package.swift" {
        findings.append(Finding(path: member.path, message: "\(label) builds from a folder that holds this package"))
        continue
      }
      switch member.role {
      case .compiled where Self.objectExtensions.contains(member.fileExtension):
        let stem = String(member.name.dropLast(member.fileExtension.count + 1))
        if let first = compiled[stem] {
          findings.append(Finding(path: member.path, message: "\(label) compiles another file of this name, \(first)"))
        } else {
          compiled[stem] = member.path
        }
      case .copied:
        if let first = copied[member.output] {
          findings.append(Finding(path: member.path, message: "\(label) copies another file to this name, \(first)"))
        } else {
          copied[member.output] = member.path
        }
        if !target.isTestBundle && Self.documents.contains(member.fileExtension) {
          findings.append(
            Finding(path: member.path, message: "\(label) copies this document or script into its product"))
        }
      default:
        break
      }
    }
    if let plist = settings["INFOPLIST_FILE"], !plist.isEmpty {
      let path = project.folder + Self.fromSourceRoot(plist)
      if !exists(path) {
        findings.append(
          Finding(path: project.path, message: "\(label) names the Info.plist \(plist), which is not there"))
      } else if members.contains(where: { $0.path == path && $0.role == .copied }) {
        findings.append(Finding(path: path, message: "\(label) copies its own Info.plist into its product"))
      }
    }
    if let icon = settings["ASSETCATALOG_COMPILER_APPICON_NAME"], !icon.isEmpty {
      let found = members.contains { member in
        member.name == "\(icon).icon"
          || (member.fileExtension == "xcassets" && holds(member.path, "\(icon).appiconset"))
      }
      if !found {
        findings.append(Finding(path: project.path, message: Self.missingIcon(icon, of: label)))
      }
    }
    return findings
  }

  // A project in the older format is read through Xcode alone, so its icon is looked for among all the files.
  private func settingsWithoutMembers(of project: String, notes: inout [String]) -> [Finding] {
    guard let xcode else { return [] }
    let settings: [String: [String: String]]
    do {
      settings = try xcode.settings(of: project)
    } catch {
      notes.append("\(project): Xcode gave no build settings: \(error)")
      return []
    }
    var findings: [Finding] = []
    let folder = Self.folder(of: project)
    for target in settings.keys.sorted(by: { $0.utf8.lexicographicallyPrecedes($1.utf8) }) {
      let values = settings[target] ?? [:]
      if let plist = values["INFOPLIST_FILE"], !plist.isEmpty, !exists(folder + Self.fromSourceRoot(plist)) {
        findings.append(
          Finding(path: project, message: "target \(target) names the Info.plist \(plist), which is not there"))
      }
      if let icon = values["ASSETCATALOG_COMPILER_APPICON_NAME"], !icon.isEmpty, !anyIcon(named: icon) {
        findings.append(Finding(path: project, message: Self.missingIcon(icon, of: "target \(target)")))
      }
    }
    return findings
  }

  private static func missingIcon(_ icon: String, of label: String) -> String {
    "\(label) names the app icon \(icon), and none of its files is \(icon).icon or an asset catalogue's \(icon).appiconset"
  }

  private static func fromSourceRoot(_ path: String) -> String {
    for prefix in ["$(SRCROOT)/", "${SRCROOT}/", "$(PROJECT_DIR)/", "${PROJECT_DIR}/"] where path.hasPrefix(prefix) {
      return String(path.dropFirst(prefix.count))
    }
    return path
  }

  private func holds(_ folder: String, _ name: String) -> Bool {
    let url = root.appending(path: folder, directoryHint: .isDirectory)
    let found = FileManager.default.enumerator(atPath: url.path(percentEncoded: false))
    while let path = found?.nextObject() as? String {
      if path.split(separator: "/").last.map(String.init) == name {
        return true
      }
    }
    return false
  }

  private func anyIcon(named icon: String) -> Bool {
    files.contains { file in
      let parts = file.path.split(separator: "/").map(String.init)
      if let index = parts.firstIndex(of: "\(icon).icon") {
        return !parts[..<index].contains { $0.hasSuffix(".xcassets") }
      }
      return parts.contains("\(icon).appiconset") && parts.contains { $0.hasSuffix(".xcassets") }
    }
  }
}
