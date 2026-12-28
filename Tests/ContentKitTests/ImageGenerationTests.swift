import ContentKit
import Testing

struct ImageGenerationTests {
    @Test func matchedPairsFollowTheGuide() {
        #expect(ImagePattern.ripple.reveal == .fisheye)
        #expect(ImagePattern.fbmBreath.reveal == .halftone)
        #expect(ImagePattern.doubleHelix.reveal == .unzip)
        #expect(ImagePattern.staticGrain.reveal == .denoise)
        #expect(ImagePattern.spiralArms.reveal == .spiralWipe)
        #expect(ImagePattern.domainWarp.reveal == .noiseDissolve)
        #expect(ImagePattern.sinePlasma.reveal == .interference)
        #expect(ImagePattern.lightBand.reveal == .topDown)
        #expect(ImagePattern.snowflakes.reveal == .cellBloom)
        #expect(ImageReveal.halftone.sendsShockwave)
        #expect(ImageReveal.denoise.sendsShockwave)
        #expect(ImageReveal.cellBloom.sendsShockwave)
        #expect(!ImageReveal.fisheye.sendsShockwave)
    }

    @Test func statusCopyFollowsTheClock() {
        #expect(ImageGenerationTiming.status(elapsedMs: 0, decoded: false, failed: nil) == "Making the first draft…")
        #expect(ImageGenerationTiming.status(elapsedMs: 1300, decoded: false, failed: nil) == "Refining the details…")
        #expect(ImageGenerationTiming.status(elapsedMs: 2000, decoded: true, failed: nil) == "Done")
        #expect(ImageGenerationTiming.status(elapsedMs: 10, decoded: false, failed: "The model declined.") == "The model declined.")
    }

    @Test func batchDelaysAreUneven() {
        let delays = (0 ..< 4).map(ImageGenerationTiming.arrivalDelayMs)
        #expect(delays == [0, 560, 220, 820])
        #expect(Set(delays).count == 4)
    }

    @Test func revealEaseStartsFastAndSettles() {
        #expect(ImageGenerationTiming.easeReveal(0) == 0)
        #expect(abs(ImageGenerationTiming.easeReveal(1) - 1) < 0.001)
        #expect(ImageGenerationTiming.easeReveal(0.2) > 0.4)
    }

    @Test func aspectAndBoxFollowTheRequest() {
        let aspect = ImageGenerationTiming.aspect(from: "9:16")
        #expect(aspect.width == 9 && aspect.height == 16)
        let box = ImageGenerationTiming.boxSize(aspectWidth: 1, aspectHeight: 1, maxWidth: 280)
        #expect(abs(box.width - box.height) < 0.01)
        #expect(box.width <= ImageGenerationTiming.maxBoxWidth)
        #expect(ImageGenerationTiming.statusHeight(.waiting) == 28)
        #expect(ImageGenerationTiming.statusHeight(.ready) == 28)
        #expect(ImageGenerationTiming.statusHeight(.failed("no")) == 28)
        #expect(ImageGenerationTiming.statusHeight(.settled) == 0)
    }

    @Test func patternDefaultsMatchTheGuide() {
        let breath = ImageRevealSettings.defaults(for: .fbmBreath)
        #expect(breath.revealMs == 1600 && breath.zoom == 8 && breath.blur == 30 && breath.bend == 8)
        let snow = ImageRevealSettings.defaults(for: .snowflakes)
        #expect(snow.pitch == 15 && snow.dotSize == 14 && snow.revealMs == 1800)
    }

    @Test func everyPatternStaysInRangeOnASmallAndALargeBox() {
        for pattern in ImagePattern.allCases {
            for size in [(120.0, 120.0), (480.0, 620.0)] {
                let v = ImagePatternMath.value(
                    pattern: pattern, x: size.0 * 0.5, y: size.1 * 0.4,
                    boxWidth: size.0, boxHeight: size.1, time: 1.2, scale: 180, pitch: 20
                )
                #expect(v >= 0 && v <= 1, "\(pattern) out of range on \(size)")
            }
        }
    }

    @Test func aPairStaysWithItsPicture() {
        let memory = ImageRevealMemory.shared
        let first = memory.pair(callID: "call-stable", index: 0)
        let again = memory.pair(callID: "call-stable", index: 0)
        #expect(first == again)
        #expect(first.reveal == first.pattern.reveal)
    }
}
