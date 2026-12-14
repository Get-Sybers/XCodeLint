import Foundation

// The strings a JSON document holds under the keys asked for, at any depth, as a value of its own or in an array, each
// with the line it stands on; nil when the document is not well-formed.
enum JSONStrings {
  struct Value: Sendable, Equatable {
    let line: Int
    let key: String
    let text: String
  }

  static func values(of keys: Set<String>, in bytes: [UInt8]) -> [Value]? {
    guard (try? JSONSerialization.jsonObject(with: Data(bytes), options: [.fragmentsAllowed])) != nil else {
      return nil
    }
    var values: [Value] = []
    var arrays: [String?] = []
    var wanted: String?
    var line = 1
    var index = 0
    while index < bytes.count {
      switch bytes[index] {
      case 0x22:
        let end = closingQuote(bytes, from: index + 1)
        let text = string(Array(bytes[index...end]))
        if isKey(bytes, after: end + 1) {
          wanted = keys.contains(text) ? text : nil
        } else if let key = wanted ?? arrays.last ?? nil {
          values.append(Value(line: line, key: key, text: text))
          wanted = nil
        }
        index = end + 1
      case 0x5B:
        arrays.append(wanted)
        wanted = nil
        index += 1
      case 0x7B:
        arrays.append(nil)
        wanted = nil
        index += 1
      case 0x5D, 0x7D:
        arrays.removeLast()
        index += 1
      case 0x0A:
        line += 1
        index += 1
      case 0x09, 0x0D, 0x20, 0x2C, 0x3A:
        index += 1
      default:
        wanted = nil
        index += 1
      }
    }
    return values
  }

  private static func closingQuote(_ bytes: [UInt8], from start: Int) -> Int {
    var index = start
    while index < bytes.count && bytes[index] != 0x22 {
      index += bytes[index] == 0x5C ? 2 : 1
    }
    return min(index, bytes.count - 1)
  }

  private static func isKey(_ bytes: [UInt8], after start: Int) -> Bool {
    let next = Text.skipSpaces(bytes, from: start)
    return next < bytes.count && bytes[next] == 0x3A
  }

  private static func string(_ token: [UInt8]) -> String {
    guard token.contains(0x5C) else { return String(decoding: token.dropFirst().dropLast(), as: UTF8.self) }
    let decoded = try? JSONSerialization.jsonObject(with: Data(token), options: [.fragmentsAllowed])
    return decoded as? String ?? String(decoding: token.dropFirst().dropLast(), as: UTF8.self)
  }
}
