import Foundation

// The files of a repository and the folders that hold them, to tell whether a path that a file names is there. A
// name is matched in its own case, as on a file system that tells cases apart.
struct RepositoryPaths: Sendable {
  private let files: Set<String>
  private let folders: Set<String>
  private let opaque: Set<String>

  // An opaque folder is one whose files git does not list, as a submodule: every path under it is taken as there.
  init(_ files: [String], opaque: [String] = []) {
    var folders: Set<String> = [""]
    for path in files + opaque {
      var folder = path[...]
      while let slash = folder.lastIndex(of: "/") {
        folder = folder[..<slash]
        if !folders.insert(String(folder)).inserted {
          break
        }
      }
    }
    self.files = Set(files)
    self.folders = folders.union(opaque)
    self.opaque = Set(opaque)
  }

  // What git lists that is on the disk: a file deleted from the working tree is gone, though the index still holds it.
  static func scan(root: URL, paths: [String]) -> RepositoryPaths {
    var files: [String] = []
    var opaque: [String] = []
    for listed in paths {
      let path = listed.hasSuffix("/") ? String(listed.dropLast()) : listed
      let url = root.appending(path: path, directoryHint: .notDirectory).resolvingSymlinksInPath()
      guard let values = try? url.resourceValues(forKeys: [.isDirectoryKey]) else { continue }
      if values.isDirectory == true {
        opaque.append(path)
      } else {
        files.append(path)
      }
    }
    return RepositoryPaths(files, opaque: opaque)
  }

  func contains(_ path: String) -> Bool {
    if files.contains(path) || folders.contains(path) {
      return true
    }
    var folder = path[...]
    while let slash = folder.lastIndex(of: "/") {
      folder = folder[..<slash]
      if opaque.contains(String(folder)) {
        return true
      }
    }
    return false
  }

  // A root with a component that is * stands for each folder of the repository that fills it.
  func roots(_ pattern: String) -> [String] {
    let wanted = pattern.split(separator: "/")
    guard wanted.contains("*") else { return [pattern] }
    let matched = folders.filter { folder in
      let parts = folder.split(separator: "/")
      return parts.count == wanted.count && !zip(parts, wanted).contains { $1 != "*" && $0 != $1 }
    }
    return matched.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
  }

  static func folder(of path: String) -> String {
    guard let slash = path.lastIndex(of: "/") else { return "" }
    return String(path[..<slash])
  }

  // A path from a folder, or from the root when it opens with a slash; nil when it climbs out of the repository.
  static func resolve(_ path: String, from folder: String) -> String? {
    var parts = path.hasPrefix("/") ? [] : folder.split(separator: "/")
    for part in path.split(separator: "/") where part != "." {
      if part == ".." {
        guard parts.popLast() != nil else { return nil }
      } else {
        parts.append(part)
      }
    }
    return parts.joined(separator: "/")
  }
}
