import Foundation

extension Rules {
  // A link names a file of the repository unless it opens with a scheme, as https: or doc:, or with // or #.
  private static func linkedPath(_ destination: String) -> String? {
    guard let first = destination.first, first != "#", !destination.hasPrefix("//"), !hasScheme(destination) else {
      return nil
    }
    let path = unescaped(String(destination.prefix { $0 != "#" && $0 != "?" }))
    guard !path.isEmpty else { return nil }
    return path.removingPercentEncoding ?? path
  }

  private static func hasScheme(_ text: String) -> Bool {
    guard let colon = text.firstIndex(of: ":"), let first = text.first, first.isASCII, first.isLetter else {
      return false
    }
    return text[..<colon].allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "+-.".contains($0)) }
  }

  // A backslash before a mark of ASCII punctuation stands for the mark.
  private static func unescaped(_ text: String) -> String {
    guard text.contains("\\") else { return text }
    var kept = ""
    var escaping = false
    for character in text {
      if !escaping && character == "\\" {
        escaping = true
        continue
      }
      if escaping && !(character.isASCII && (character.isPunctuation || character.isSymbol)) {
        kept.append("\\")
      }
      escaping = false
      kept.append(character)
    }
    return escaping ? kept + "\\" : kept
  }

  // Every Markdown file is read for its links, images, reference definitions and the src and href of its tags.
  static func links(_ files: [LintFile], repository: RepositoryPaths) -> [Finding] {
    var findings: [Finding] = []
    for file in byPath(files) where FileKind.isMarkdown(file.path) {
      let folder = RepositoryPaths.folder(of: file.path)
      for link in Markdown(file.bytes).destinations {
        guard let path = linkedPath(link.text) else { continue }
        guard let resolved = RepositoryPaths.resolve(path, from: folder) else {
          findings.append(
            Finding(
              path: file.path, line: link.line, message: "links to \(link.text), which is outside the repository"))
          continue
        }
        if !repository.contains(resolved) {
          findings.append(
            Finding(path: file.path, line: link.line, message: "links to \(link.text), which is not there"))
        }
      }
    }
    return findings
  }
}
