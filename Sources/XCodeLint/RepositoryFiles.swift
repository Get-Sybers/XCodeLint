import Foundation

enum RepositoryFiles {
  struct Unreadable: Error, Equatable, CustomStringConvertible {
    let path: String

    init(path: String) {
      self.path = path
    }

    var description: String { "\(path): cannot read the file" }
  }

  // A folder named testdata holds fixtures, and the settings name what else is kept as it is.
  static func isExempt(_ path: String, skip: [String]) -> Bool {
    let components = path.utf8.split(separator: 0x2F, omittingEmptySubsequences: false)
    if components.dropLast().contains(where: { $0.elementsEqual("testdata".utf8) }) {
      return true
    }
    return skip.contains { PathPattern.matches($0, path) }
  }

  static func select(_ paths: [String], skip: [String] = []) -> [String] {
    let kept = paths.filter { !isExempt($0, skip: skip) }.sorted { $0.utf8.lexicographicallyPrecedes($1.utf8) }
    var selected: [String] = []
    for path in kept {
      if let last = selected.last, last.utf8.elementsEqual(path.utf8) {
        continue
      }
      selected.append(path)
    }
    return selected
  }

  // A path that is not a regular file, or a link to one, is skipped: a deleted file, a directory, a submodule.
  static func load(root: URL, paths: [String]) throws -> [LintFile] {
    var files: [LintFile] = []
    for path in paths {
      let url = root.appending(path: path, directoryHint: .notDirectory)
      let isRegular = try? url.resolvingSymlinksInPath().resourceValues(forKeys: [.isRegularFileKey]).isRegularFile
      guard isRegular == true else { continue }
      guard let data = try? Data(contentsOf: url) else { throw Unreadable(path: path) }
      let isLink = try? url.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink
      files.append(LintFile(path: path, bytes: [UInt8](data), isSymbolicLink: isLink == true))
    }
    return files
  }
}
