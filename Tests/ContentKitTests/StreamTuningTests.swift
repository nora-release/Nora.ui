import ContentKit
import Testing

@Suite("Chosen streaming values", .serialized)
struct StreamTuningTests {
    @Test("a change takes effect at once and the defaults stay")
    func change() {
        defer { StreamTuning.current = .defaults }
        #expect(StreamTuning.current == .defaults)
        StreamTuning.current.blurDuration = 1
        StreamTuning.current.blurPoints = 8
        #expect(StreamEffect.BlurIn.appearance(age: 0).blur == 0.5)
        #expect(!StreamEffect.BlurIn.isSettled(age: 0.9))
        #expect(StreamTuning.defaults.blurDuration == 0.4)
    }
}
