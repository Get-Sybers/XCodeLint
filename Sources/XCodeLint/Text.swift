// The classes are ASCII only: a byte above 0x7F is neither a letter nor a space, whatever the locale. Plain loops and
// byte comparisons keep a debug build fast, which is the build that runs in the gate.
enum Text {
  static func isAlphanumeric(_ byte: UInt8) -> Bool {
    (byte >= 0x30 && byte <= 0x39) || (byte >= 0x41 && byte <= 0x5A) || (byte >= 0x61 && byte <= 0x7A)
  }

  static func isSpace(_ byte: UInt8) -> Bool {
    byte == 0x20 || (byte >= 0x09 && byte <= 0x0D)
  }

  static func lowercased(_ line: [UInt8]) -> [UInt8] {
    var lowered = line
    var index = 0
    while index < lowered.count {
      if lowered[index] >= 0x41 && lowered[index] <= 0x5A {
        lowered[index] += 0x20
      }
      index += 1
    }
    return lowered
  }

  // A closing newline ends the last line instead of opening one more.
  static func lines(_ bytes: [UInt8]) -> [[UInt8]] {
    var lines: [[UInt8]] = []
    var start = 0
    var index = 0
    while index < bytes.count {
      if bytes[index] == 0x0A {
        lines.append(Array(bytes[start..<index]))
        start = index + 1
      }
      index += 1
    }
    if start < bytes.count {
      lines.append(Array(bytes[start..<bytes.count]))
    }
    return lines
  }

  static func firstIndex(of byte: UInt8, in line: [UInt8], from start: Int) -> Int? {
    var index = start
    while index < line.count {
      if line[index] == byte {
        return index
      }
      index += 1
    }
    return nil
  }

  // Markdown is not parsed: a span is the text between two backticks of one line, and a lone backtick stays.
  static func strippingCodeSpans(_ line: [UInt8]) -> [UInt8] {
    guard firstIndex(of: 0x60, in: line, from: 0) != nil else { return line }
    var kept: [UInt8] = []
    var index = 0
    while index < line.count {
      if line[index] == 0x60, let close = firstIndex(of: 0x60, in: line, from: index + 1) {
        index = close + 1
      } else {
        kept.append(line[index])
        index += 1
      }
    }
    return kept
  }

  static func skipSpaces(_ line: [UInt8], from start: Int = 0) -> Int {
    var index = start
    while index < line.count, isSpace(line[index]) {
      index += 1
    }
    return index
  }

  static func matches(_ word: [UInt8], in line: [UInt8], at start: Int) -> Bool {
    guard start >= 0, start + word.count <= line.count else { return false }
    var offset = 0
    while offset < word.count {
      if line[start + offset] != word[offset] {
        return false
      }
      offset += 1
    }
    return true
  }
}
