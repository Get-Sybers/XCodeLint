import Foundation

// What a repository says of itself in .xcodelint.json; without the file, the defaults below apply.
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

  static let fileName = ".xcodelint.json"

  var required: [String] = []
  var licence: Licence?
  var skip: [String] = []
  var docs: [String] = ["README.md"]
  var sources: [String] = ["Sources/"]

  static func load(root: URL) throws -> Settings {
    let url = root.appending(path: fileName, directoryHint: .notDirectory)
    guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
      return Settings()
    }
    return try decode(Data(contentsOf: url))
  }

  static func decode(_ data: Data) throws -> Settings {
    do {
      return try JSONDecoder().decode(Settings.self, from: data)
    } catch let invalid as Invalid {
      throw invalid
    } catch {
      throw Invalid(description: "\(fileName): not a settings file: \(error.localizedDescription)")
    }
  }
}

extension Settings: Decodable {
  private enum Key: String, CodingKey, CaseIterable {
    case required, licence, skip, docs, sources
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
      throw Invalid(description: "\(Self.fileName): unknown key '\(key)'")
    }
    let container = try decoder.container(keyedBy: Key.self)
    let defaults = Settings()
    required = try container.decodeIfPresent([String].self, forKey: .required) ?? defaults.required
    licence = try container.decodeIfPresent(Licence.self, forKey: .licence)
    skip = try container.decodeIfPresent([String].self, forKey: .skip) ?? defaults.skip
    docs = try container.decodeIfPresent([String].self, forKey: .docs) ?? defaults.docs
    sources = try container.decodeIfPresent([String].self, forKey: .sources) ?? defaults.sources
  }
}
