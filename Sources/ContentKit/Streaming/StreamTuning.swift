import Foundation

/// The values streamed text is revealed with, chosen by trying them on real replies.
public struct StreamTuning: Equatable, Sendable {
    /// Characters a second the text moves at with no backlog to catch up on.
    public var speed = 110.0
    public var answerUnit = StreamUnit.word
    public var reasoningUnit = StreamUnit.letter
    /// How long a unit takes to fade in.
    public var blurDuration = 0.4
    /// How blurred a unit starts, in points at 16-point text.
    public var blurPoints = 1.5
    /// How many letters behind the front of streamed code show stand-ins.
    public var decodeTail = 7
    /// How long a stand-in shows before it changes.
    public var decodeFlicker = 0.055
    /// How strong the stand-ins are, from 0 to 1.
    public var decodeStrength = 0.55

    public init() {}

    public static let defaults = StreamTuning()

    /// The values in use.
    public static let current = defaults
}
