struct LintFile: Sendable, Equatable {
  let path: String
  let bytes: [UInt8]
  let isSymbolicLink: Bool

  init(path: String, bytes: [UInt8], isSymbolicLink: Bool = false) {
    self.path = path
    self.bytes = bytes
    self.isSymbolicLink = isSymbolicLink
  }

  init(path: String, text: String, isSymbolicLink: Bool = false) {
    self.init(path: path, bytes: Array(text.utf8), isSymbolicLink: isSymbolicLink)
  }
}
