// Adapted from ChatKit (github.com/LodyAI/ChatKit), MIT License, Copyright (c) 2026 Innei.
// See LICENSE.
import Foundation

/// Only in-flight rendered graphemes carry animation state. Markdown edits
/// preserve their birth times; ordinary appends never diff the completed text.
public struct TextFade {
  /// How much appended text shares one birth time.
  public var unit: StreamUnit
  public var reducedMotion = false
  /// How long appended text is kept as active; as long as an answer's takes to blur in unless set.
  public var duration: Double?
  public init(unit: StreamUnit = .letter) { self.unit = unit }
  public struct RangeFade {
    public let range: NSRange
    public let start: Double
    public func appearance(at time: Double, reducedMotion: Bool = false) -> StreamEffect.BlurIn.Appearance {
      StreamEffect.BlurIn.appearance(age: time - start, reducedMotion: reducedMotion)
    }
    public func opacity(at time: Double) -> Double { appearance(at: time).opacity }
  }
  private var text = ""
  /// How long the text is, in UTF-16 units.
  public private(set) var length = 0
  private var lastUpdate: Double?
  public private(set) var active: [RangeFade] = []

  public mutating func update(_ text: String, animate: Bool, at time: Double, reset: Bool = false) {
    // MarkdownView terminates paragraphs with a synthetic newline. Ignore that
    // invisible terminator so appends still take the suffix-only path.
    let next = text.last?.isNewline == true ? String(text.dropLast()) : text
    prune(at: time)
    if reset || !animate {
      self.text = next
      length = next.utf16.count
      lastUpdate = time
      active = []
      return
    }
    guard next != self.text else { return }
    let gap = min(0.096, max(0.016, time - (lastUpdate ?? time)))
    lastUpdate = time
    var inserted: [NSRange] = []
    if next.hasPrefix(self.text) {
      var offset = length
      let appended = Array(String(decoding: next.utf16.dropFirst(length), as: UTF16.self))
      var index = 0
      while index < appended.count {
        let end = max(index + 1, unit.end(in: appended, from: index, final: true) ?? appended.count)
        let count = appended[index ..< end].reduce(0) { $0 + String($1).utf16.count }
        inserted.append(NSRange(location: offset, length: count))
        offset += count
        index = end
      }
      length = offset
    } else {
      // Syntax closure can remove delimiters or change earlier rendered text.
      // Diff only on that path; completed characters need no birth-time array.
      let previous = Array(self.text)
      let characters = Array(next)
      var removed: Set<Int> = []
      var added: Set<Int> = []
      for change in characters.difference(from: previous) {
        switch change {
        case .remove(let index, _, _): removed.insert(index)
        case .insert(let index, _, _): added.insert(index)
        }
      }
      var oldBirths: [Int: Double] = [:]
      var offset = 0
      var fadeIndex = 0
      for (index, character) in previous.enumerated() {
        while fadeIndex < active.count && NSMaxRange(active[fadeIndex].range) <= offset { fadeIndex += 1 }
        if fadeIndex < active.count, NSLocationInRange(offset, active[fadeIndex].range) {
          oldBirths[index] = active[fadeIndex].start
        }
        offset += String(character).utf16.count
      }
      active = []
      var oldIndex = 0
      offset = 0
      for (index, character) in characters.enumerated() {
        let count = String(character).utf16.count
        let range = NSRange(location: offset, length: count)
        if added.contains(index) {
          inserted.append(range)
        } else {
          while removed.contains(oldIndex) { oldIndex += 1 }
          if let birth = oldBirths[oldIndex] { active.append(RangeFade(range: range, start: birth)) }
          oldIndex += 1
        }
        offset += count
      }
      length = offset
    }
    self.text = next
    // ponytail: group large appends into at most 128 fades; individual glyph
    // animation can return if measured drawing cost permits it.
    let groupSize = max(1, Int(ceil(Double(inserted.count) / 128)))
    let groups = max(1, Int(ceil(Double(inserted.count) / Double(groupSize))))
    let firstBirth = min(time + gap, max(time, active.map(\.start).max() ?? time))
    for index in stride(from: 0, to: inserted.count, by: groupSize) {
      let end = min(inserted.count, index + groupSize) - 1
      let range = NSUnionRange(inserted[index], inserted[end])
      let birth = min(time + gap, firstBirth + Double(index / groupSize) * gap / Double(groups))
      if range.length == inserted[index...end].reduce(0, { $0 + $1.length }) {
        active.append(RangeFade(range: range, start: birth))
      } else {
        // Never animate surviving text between separate insertions.
        for item in inserted[index...end] { active.append(RangeFade(range: item, start: birth)) }
      }
    }
    active.sort { $0.range.location < $1.range.location }
  }

  /// Drops the units that have settled by `time`.
  public mutating func prune(at time: Double) {
    let lasting = lasting
    active.removeAll { time - $0.start >= lasting }
  }

  /// Ends the units in flight.
  public mutating func settle() { active = [] }

  public func isAnimating(at time: Double) -> Bool { active.contains { time - $0.start < lasting } }

  private var lasting: Double {
    reducedMotion ? StreamEffect.BlurIn.reducedDuration : duration ?? StreamTuning.current.answer.blurDuration
  }
}
