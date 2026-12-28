import Foundation
import os

/// How one kind of streamed text appears: its effect, how much of it at once, and the values of each
/// effect. The defaults were chosen by trying them on real replies.
public struct StreamStyle: Equatable, Sendable {
    public var effect: StreamEffect.Kind
    /// How much of the text appears at once.
    public var unit: StreamUnit

    // Blur in
    /// How long a unit takes to fade in.
    public var blurDuration = 0.4
    /// How blurred a unit starts, in points at 16-point text.
    public var blurPoints = 1.5

    // Rise
    /// How long a unit takes to rise into place.
    public var riseDuration = 0.5
    /// How far below its place a unit starts, in points at 16-point text.
    public var riseDistance = 2.0
    /// How blurred a unit starts, in points at 16-point text.
    public var riseBlur = 1.0

    // Soft edge
    /// How many letters behind the front it takes a letter to become opaque.
    public var edgeLetters = 18
    /// How much of the newest letters' colour is the edge's, from 0 to 1.
    public var edgeTint = 0.85
    /// How many degrees of hue the edge runs through.
    public var edgeHues = 140.0

    // Decode
    /// How many letters behind the front show stand-ins.
    public var decodeTail = 7
    /// How long a stand-in shows before it changes.
    public var decodeFlicker = 0.055
    /// How strong the stand-ins are, from 0 to 1.
    public var decodeStrength = 0.55

    // Pixel trail
    /// How many letters behind the front are coarse pixels; half as many after them are finer.
    public var pixelLetters = 8
    /// How large a coarse pixel is, in points at 16-point text.
    public var pixelSize = 3.0
    /// How strong the pixels are, from 0 to 1.
    public var pixelTone = 0.45
    /// How many of its pixels each letter sheds.
    public var pixelParticles = 2

    public init(_ effect: StreamEffect.Kind = .blurIn, by unit: StreamUnit = .word) {
        self.effect = effect
        self.unit = unit
    }
}

/// How streamed text is revealed. An app may let the reader choose others.
public struct StreamTuning: Equatable, Sendable {
    /// Characters a second the text moves at with no backlog to catch up on.
    public var speed = 110.0
    /// An answer's text. The code in it appears by letter, whatever this one's unit is.
    public var answer = StreamStyle(.blurIn, by: .word)
    public var reasoning = StreamStyle(.blurIn, by: .letter)
    public var code = StreamStyle(.decode, by: .letter)

    public init() {}

    public static let defaults = StreamTuning()

    private static let chosen = OSAllocatedUnfairLock(initialState: StreamTuning())

    /// The values in use. Text that arrives after a change takes the new ones.
    public static var current: StreamTuning {
        get { chosen.withLock { $0 } }
        set { chosen.withLock { $0 = newValue } }
    }
}
