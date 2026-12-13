enum CommentStyle {
  case hash
  case swiftSlashes

  init?(path: String) {
    if path.hasSuffix(".sh") || path.hasSuffix(".yml") || path.hasSuffix(".yaml") {
      self = .hash
    } else if path.hasSuffix(".swift") {
      self = .swiftSlashes
    } else {
      return nil
    }
  }

  private static let hashDirectives = ["shellcheck ", "yamllint "].map { Array($0.utf8) }
  private static let swiftDirectives = ["swift-tools-version", "swift-format-ignore", "swiftlint:", "sourcery:"]
    .map { Array($0.utf8) }

  // A directive is a comment for a tool: it neither counts in a block nor ends one.
  func classify(_ line: [UInt8]) -> LineKind {
    let start = Text.skipSpaces(line)
    guard start < line.count else { return .code }
    switch self {
    case .hash:
      guard line[start] == 0x23 else { return .code }
      if start + 1 < line.count, line[start + 1] == 0x21 {
        return .directive
      }
      let word = Text.skipSpaces(line, from: start + 1)
      return Self.hashDirectives.contains { Text.matches($0, in: line, at: word) } ? .directive : .comment
    case .swiftSlashes:
      guard start + 1 < line.count, line[start] == 0x2F, line[start + 1] == 0x2F else { return .code }
      let word = Text.skipSpaces(line, from: start + 2)
      return Self.swiftDirectives.contains { Text.matches($0, in: line, at: word) } ? .directive : .comment
    }
  }
}
