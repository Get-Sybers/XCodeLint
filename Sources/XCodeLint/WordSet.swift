struct WordSet: Sendable {
  private let words: [[UInt8]]
  private let starts: [Bool]

  init(_ words: [String]) {
    self.words = words.map { Array($0.utf8) }
    var starts = [Bool](repeating: false, count: 256)
    for word in self.words {
      starts[Int(word[0])] = true
    }
    self.starts = starts
  }

  func contained(in line: [UInt8], mayPrecede: (UInt8) -> Bool, mayFollow: (UInt8) -> Bool) -> Bool {
    var start = 0
    while start < line.count {
      if starts[Int(line[start])] {
        for word in words where Text.matches(word, in: line, at: start) {
          let end = start + word.count
          if (start == 0 || mayPrecede(line[start - 1])) && (end == line.count || mayFollow(line[end])) {
            return true
          }
        }
      }
      start += 1
    }
    return false
  }
}
