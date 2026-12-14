// Enough of CommonMark to find the paths a page names: the destinations of its links, images, reference definitions
// and HTML attributes, and its code spans. A fenced block is skipped, and a code span may run on over the lines of a
// paragraph, as a link's text may.
struct Markdown {
  struct Mention: Sendable, Equatable {
    let line: Int
    let text: String
  }

  private struct Paragraph {
    var bytes: [UInt8] = []
    var starts: [Int] = []
    var numbers: [Int] = []

    mutating func append(_ line: [UInt8], number: Int) {
      starts.append(bytes.count)
      numbers.append(number)
      bytes += line
      bytes.append(0x0A)
    }

    func line(at offset: Int) -> Int {
      var index = starts.count - 1
      while index > 0 && starts[index] > offset {
        index -= 1
      }
      return numbers[index]
    }
  }

  private static let attributes = [Array("src=".utf8), Array("href=".utf8)]

  private(set) var destinations: [Mention] = []
  // Only spans opened by one backtick: two open a symbol link in DocC.
  private(set) var codeSpans: [Mention] = []

  init(_ bytes: [UInt8]) {
    var paragraph = Paragraph()
    var fence: (mark: UInt8, count: Int)?
    for (index, whole) in Text.lines(bytes).enumerated() {
      let line = whole.last == 0x0D ? Array(whole.dropLast()) : whole
      if let open = fence {
        if Self.closes(line, mark: open.mark, count: open.count) {
          fence = nil
        }
        continue
      }
      let opened = Self.opens(line)
      if opened != nil || Self.contentStart(line) == line.count {
        read(paragraph)
        paragraph = Paragraph()
        fence = opened
        continue
      }
      paragraph.append(line, number: index + 1)
    }
    read(paragraph)
  }

  // Spaces and the marks of a block quote come before a line's content.
  private static func contentStart(_ line: [UInt8]) -> Int {
    var index = 0
    while index < line.count && (Text.isSpace(line[index]) || line[index] == 0x3E) {
      index += 1
    }
    return index
  }

  private static func run(of mark: UInt8, in line: [UInt8], from start: Int) -> Int {
    var end = start
    while end < line.count && line[end] == mark {
      end += 1
    }
    return end - start
  }

  // A fence may be indented, as in a list item; a backtick fence has no backtick in its info string.
  private static func opens(_ line: [UInt8]) -> (mark: UInt8, count: Int)? {
    let start = contentStart(line)
    guard start < line.count, line[start] == 0x60 || line[start] == 0x7E else { return nil }
    let count = run(of: line[start], in: line, from: start)
    guard count >= 3 else { return nil }
    if line[start] == 0x60 && Text.firstIndex(of: 0x60, in: line, from: start + count) != nil {
      return nil
    }
    return (line[start], count)
  }

  private static func closes(_ line: [UInt8], mark: UInt8, count: Int) -> Bool {
    let start = contentStart(line)
    let length = run(of: mark, in: line, from: start)
    return length >= count && Text.skipSpaces(line, from: start + length) == line.count
  }

  private static func isEscaped(_ bytes: [UInt8], _ index: Int) -> Bool {
    var slashes = 0
    while index - slashes > 0 && bytes[index - slashes - 1] == 0x5C {
      slashes += 1
    }
    return slashes % 2 == 1
  }

  private mutating func read(_ paragraph: Paragraph) {
    guard !paragraph.bytes.isEmpty else { return }
    let bytes = paragraph.bytes
    var masked = bytes
    var index = 0
    while index < bytes.count {
      guard bytes[index] == 0x60, !Self.isEscaped(bytes, index) else {
        index += 1
        continue
      }
      let count = Self.run(of: 0x60, in: bytes, from: index)
      guard let close = Self.closingRun(bytes, from: index + count, count: count) else {
        index += count
        continue
      }
      if count == 1 {
        codeSpans.append(
          Mention(line: paragraph.line(at: index), text: Self.spanText(Array(bytes[(index + 1)..<close]))))
      }
      for offset in index..<(close + count) {
        masked[offset] = 0
      }
      index = close + count
    }
    var found: [(offset: Int, text: String)] = []
    found += Self.inlineDestinations(masked)
    found += Self.definitions(masked, starts: paragraph.starts)
    found += Self.attributeValues(masked)
    for item in found.sorted(by: { $0.offset < $1.offset }) {
      destinations.append(Mention(line: paragraph.line(at: item.offset), text: item.text))
    }
  }

  private static func closingRun(_ bytes: [UInt8], from start: Int, count: Int) -> Int? {
    var index = start
    while index < bytes.count {
      if bytes[index] == 0x60 {
        let length = run(of: 0x60, in: bytes, from: index)
        if length == count {
          return index
        }
        index += length
      } else {
        index += 1
      }
    }
    return nil
  }

  // A line ending inside a span is a space, and one space is stripped from each end when both ends have one.
  private static func spanText(_ content: [UInt8]) -> String {
    var text = content.map { $0 == 0x0A ? 0x20 : $0 }
    if text.count > 1 && text.first == 0x20 && text.last == 0x20 && text.contains(where: { $0 != 0x20 }) {
      text = Array(text[1..<(text.count - 1)])
    }
    return String(decoding: text, as: UTF8.self)
  }

  private static func inlineDestinations(_ masked: [UInt8]) -> [(offset: Int, text: String)] {
    var found: [(offset: Int, text: String)] = []
    var index = 0
    while index + 1 < masked.count {
      if masked[index] == 0x5D && masked[index + 1] == 0x28 && !isEscaped(masked, index),
        let destination = destination(masked, from: index + 2)
      {
        found.append(destination)
      }
      index += 1
    }
    return found
  }

  // A definition opens its line: the label in brackets, a colon, then the destination; a footnote is no definition.
  private static func definitions(_ masked: [UInt8], starts: [Int]) -> [(offset: Int, text: String)] {
    var found: [(offset: Int, text: String)] = []
    for start in starts {
      let open = Text.skipSpaces(masked, from: start)
      guard open + 1 < masked.count, masked[open] == 0x5B, masked[open + 1] != 0x5E,
        let close = Text.firstIndex(of: 0x5D, in: masked, from: open + 1),
        close > open + 1, close + 1 < masked.count, masked[close + 1] == 0x3A,
        !masked[open..<close].contains(0x0A),
        let destination = destination(masked, from: close + 2)
      else { continue }
      found.append(destination)
    }
    return found
  }

  private static func destination(_ masked: [UInt8], from start: Int) -> (offset: Int, text: String)? {
    var index = Text.skipSpaces(masked, from: start)
    guard index < masked.count else { return nil }
    if masked[index] == 0x3C {
      var end = index + 1
      while end < masked.count && masked[end] != 0x3E && masked[end] != 0x0A && masked[end] != 0 {
        end += masked[end] == 0x5C ? 2 : 1
      }
      guard end < masked.count, masked[end] == 0x3E, end > index + 1 else { return nil }
      return (index + 1, String(decoding: masked[(index + 1)..<end], as: UTF8.self))
    }
    let first = index
    var depth = 0
    while index < masked.count && masked[index] > 0x20 && masked[index] != 0x7F {
      if masked[index] == 0x5C {
        index += 2
        continue
      }
      if masked[index] == 0x28 {
        depth += 1
      } else if masked[index] == 0x29 {
        if depth == 0 {
          break
        }
        depth -= 1
      }
      index += 1
    }
    let end = min(index, masked.count)
    guard end > first else { return nil }
    return (first, String(decoding: masked[first..<end], as: UTF8.self))
  }

  // An attribute counts inside a tag alone, after a space, with its value quoted or not.
  private static func attributeValues(_ masked: [UInt8]) -> [(offset: Int, text: String)] {
    guard masked.contains(0x3C) else { return [] }
    let lowered = Text.lowercased(masked)
    var found: [(offset: Int, text: String)] = []
    for name in attributes {
      var index = 1
      while index + name.count < lowered.count {
        defer { index += 1 }
        guard Text.isSpace(lowered[index - 1]), Text.matches(name, in: lowered, at: index), isInTag(lowered, index)
        else { continue }
        var start = index + name.count
        var end: Int
        if masked[start] == 0x22 || masked[start] == 0x27 {
          guard let close = Text.firstIndex(of: masked[start], in: masked, from: start + 1) else { continue }
          start += 1
          end = close
        } else {
          end = start
          while end < masked.count && masked[end] > 0x20 && masked[end] != 0x3E {
            end += 1
          }
        }
        if end > start && !masked[start..<end].contains(0) {
          found.append((start, String(decoding: masked[start..<end], as: UTF8.self)))
        }
      }
    }
    return found
  }

  private static func isInTag(_ bytes: [UInt8], _ index: Int) -> Bool {
    var back = index - 1
    while back >= 0 {
      if bytes[back] == 0x3C {
        return true
      }
      if bytes[back] == 0x3E {
        return false
      }
      back -= 1
    }
    return false
  }
}
