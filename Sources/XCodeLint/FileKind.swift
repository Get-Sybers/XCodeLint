enum FileKind {
  static let codeSuffixes = [".sh", ".yml", ".yaml", ".toml", ".json", ".limits", ".swift"]

  // A doc is a file the settings name, or a Markdown file directly in a folder they name with a final slash.
  static func isDoc(_ path: String, docs: [String]) -> Bool {
    docs.contains { entry in
      guard entry.hasSuffix("/") else { return path == entry }
      guard path.hasPrefix(entry), path.hasSuffix(".md") else { return false }
      let name = path.dropFirst(entry.count)
      return !name.contains("/") && name.utf8.count > ".md".utf8.count
    }
  }

  static func isMarkdown(_ path: String) -> Bool {
    path.hasSuffix(".md") || path.hasSuffix(".markdown")
  }

  static func isCode(_ path: String) -> Bool {
    if codeSuffixes.contains(where: path.hasSuffix) {
      return true
    }
    let name = Array(path.utf8)
    return name.count > 1 && name[0] == 0x2E && name.dropFirst().allSatisfy { $0 >= 0x61 && $0 <= 0x7A }
  }
}
