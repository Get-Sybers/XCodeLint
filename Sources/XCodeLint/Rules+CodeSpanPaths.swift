extension Rules {
  private static let pathMarks = Set("._-/+@".unicodeScalars)

  // A span is taken for a path when it is letters, digits and ._-/+@ alone, has a slash between two names, does not
  // open with a slash, and ends in a slash or in a name with an extension that holds a letter. A placeholder, a glob,
  // a call, a URL, a version or a type's path in DocC fails one of those.
  static func isRepositoryPath(_ text: String) -> Bool {
    guard !text.hasPrefix("/") else { return false }
    for scalar in text.unicodeScalars {
      let allowed =
        scalar.isASCII
        ? (Text.isAlphanumeric(UInt8(scalar.value)) || pathMarks.contains(scalar)) : scalar.properties.isAlphabetic
      if !allowed {
        return false
      }
    }
    let isFolder = text.hasSuffix("/")
    let parts = (isFolder ? text.dropLast() : text[...]).split(separator: "/", omittingEmptySubsequences: false)
    guard parts.count > 1, !parts.contains(where: \.isEmpty) else { return false }
    return isFolder || hasExtension(parts[parts.count - 1])
  }

  private static func hasExtension(_ name: Substring) -> Bool {
    guard let dot = name.lastIndex(of: "."), dot != name.startIndex else { return false }
    let suffix = name[name.index(after: dot)...]
    return suffix.contains(where: \.isLetter) && suffix.allSatisfy { $0.isLetter || $0.isNumber }
  }

  // A path is there when it is found from the root, from the file's folder or from one of the roots the settings name.
  // Unless the settings name the files, every Markdown file is read but the changelog, which names paths as they were.
  static func codeSpanPaths(
    _ files: [LintFile], reading patterns: [String]?, roots: [String], repository: RepositoryPaths
  ) -> [Finding] {
    let folders = roots.flatMap(repository.roots)
    var findings: [Finding] = []
    for file in byPath(files) where FileKind.isMarkdown(file.path) {
      let read = patterns.map { $0.contains { PathPattern.matches($0, file.path) } } ?? (file.path != "CHANGELOG.md")
      guard read else { continue }
      let bases = ["", RepositoryPaths.folder(of: file.path)] + folders
      for span in Markdown(file.bytes).codeSpans where isRepositoryPath(span.text) {
        let resolved = bases.compactMap { RepositoryPaths.resolve(span.text, from: $0) }
        if !resolved.isEmpty && !resolved.contains(where: repository.contains) {
          findings.append(
            Finding(path: file.path, line: span.line, message: "names the path \(span.text), which is not there"))
        }
      }
    }
    return findings
  }
}
