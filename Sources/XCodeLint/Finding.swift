struct Finding: Sendable, Equatable, CustomStringConvertible {
  let path: String
  let line: Int?
  let message: String

  init(path: String, line: Int? = nil, message: String) {
    self.path = path
    self.line = line
    self.message = message
  }

  var description: String {
    guard let line else { return "\(path): \(message)" }
    return "\(path):\(line): \(message)"
  }
}
