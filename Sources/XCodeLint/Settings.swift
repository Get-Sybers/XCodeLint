import Foundation

// What a repository says of itself in .xcodelint.json, or in the file that --settings names; without either, the
// defaults below apply.
struct Settings: Sendable, Equatable {
  struct Licence: Sendable, Equatable, Decodable {
    let file: String
    let name: String
    let declaredIn: String

    enum CodingKeys: String, CodingKey {
      case file, name
      case declaredIn = "declared-in"
    }
  }

  struct Invalid: Error, Equatable, CustomStringConvertible {
    let description: String
  }

  private struct UnknownKey: Error {
    let key: String
  }

  static let fileName = ".xcodelint.json"

  var required: [String] = []
  var licence: Licence?
  var skip: [String] = []
  var docs: [String] = ["README.md"]
  var sources: [String] = ["Sources/"]
  var xcodebuild = true

  // A file that --settings names is a path from the root, and must be there.
  static func load(root: URL, file: String? = nil) throws -> Settings {
    let name = file ?? fileName
    let url = name.hasPrefix("/") ? URL(filePath: name) : root.appending(path: name, directoryHint: .notDirectory)
    guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
      guard file == nil else { throw Invalid(description: "\(name): no such settings file") }
      return Settings()
    }
    return try decode(Data(contentsOf: url), name: name)
  }

  static func decode(_ data: Data, name: String = fileName) throws -> Settings {
    do {
      return try JSONDecoder().decode(Settings.self, from: data)
    } catch let unknown as UnknownKey {
      throw Invalid(description: "\(name): unknown key '\(unknown.key)'")
    } catch {
      throw Invalid(description: "\(name): not a settings file: \(error.localizedDescription)")
    }
  }
}

extension Settings: Decodable {
  private enum Key: String, CodingKey, CaseIterable {
    case required, licence, skip, docs, sources, xcodebuild
  }

  private struct AnyKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil

    init?(stringValue: String) {
      self.stringValue = stringValue
    }

    init?(intValue: Int) {
      nil
    }
  }

  init(from decoder: any Decoder) throws {
    let known = Set(Key.allCases.map(\.rawValue))
    let unknown = try decoder.container(keyedBy: AnyKey.self).allKeys.map(\.stringValue).filter {
      !known.contains($0)
    }
    if let key = unknown.sorted().first {
      throw UnknownKey(key: key)
    }
    let container = try decoder.container(keyedBy: Key.self)
    let defaults = Settings()
    required = try container.decodeIfPresent([String].self, forKey: .required) ?? defaults.required
    licence = try container.decodeIfPresent(Licence.self, forKey: .licence)
    skip = try container.decodeIfPresent([String].self, forKey: .skip) ?? defaults.skip
    docs = try container.decodeIfPresent([String].self, forKey: .docs) ?? defaults.docs
    sources = try container.decodeIfPresent([String].self, forKey: .sources) ?? defaults.sources
    xcodebuild = try container.decodeIfPresent(Bool.self, forKey: .xcodebuild) ?? defaults.xcodebuild
  }
}
