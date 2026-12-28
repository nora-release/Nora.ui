import Foundation

/// Pattern values worked out once per dot, matching the Metal pass.
public enum ImagePatternMath {
    public static func value(
        pattern: ImagePattern,
        x: Double, y: Double,
        boxWidth: Double, boxHeight: Double,
        time: Double,
        scale: Double,
        pitch: Double,
        seed: Double = 0
    ) -> Double {
        let centreX = boxWidth * 0.5
        let centreY = boxHeight * 0.5
        let px = x - centreX
        let py = y - centreY
        let n = fbm(x / scale, y / scale, time * 0.32)
        switch pattern {
        case .ripple:
            let r = hypot(px, py) / scale
            let w = 0.5 + 0.5 * sin(r * 5.2 * Double.pi / 2 - 2.6 * time)
            return smoothstep(0.15, 0.85, mix(n, w, 0.6) * (0.55 + 0.6 * n))
        case .fbmBreath:
            return smoothstep(0.28, 0.74, n)
        case .doubleHelix:
            let unit = boxHeight / 306
            let phase = x / 44 - 1.8 * time
            let strand = 72 * unit
            let y1 = strand * sin(phase)
            let y2 = -strand * sin(phase)
            let g1 = exp(-pow((py - y1) / (10 * unit), 2))
            let g2 = exp(-pow((py - y2) / (10 * unit), 2))
            let nearer = cos(phase) >= 0 ? g1 : g2
            let farther = cos(phase) >= 0 ? g2 : g1
            var v = max(nearer, farther * 0.55)
            let column = Int((x / max(pitch, 1)).rounded(.down))
            if column % 2 == 0 {
                let low = min(y1, y2)
                let high = max(y1, y2)
                if py > low && py < high {
                    let mid = abs(py - (y1 + y2) * 0.5)
                    v = max(v, exp(-pow(mid / (6 * unit), 2)) * 0.7)
                }
            }
            return min(1, v)
        case .staticGrain:
            let rate = 2.5
            let offset = hash(x, y, seed)
            let clock = time * rate + offset
            let step = floor(clock)
            let frac = clock - step
            let a = hash(x, y, seed + step)
            let b = hash(x, y, seed + step + 1)
            let grain = mix(a, b, smoothstep(0, 1, frac))
            return min(1, max(0, mix(n, grain, 0.42)))
        case .spiralArms:
            let r = hypot(px, py) / scale
            let theta = atan2(py, px)
            let s = 0.5 + 0.5 * sin(3 * theta + 5.5 * r - 2.2 * time)
            return smoothstep(0.12, 0.85, mix(n, s, 0.55) * (0.6 + 0.5 * n))
        case .domainWarp:
            let qx = x / scale
            let qy = y / scale
            let driftX = 0.22 * time
            let driftY = -0.1 * time
            let wx = fbm(qx * 1.1 + driftX, qy * 1.1 + driftY, time * 0.32)
            let wy = fbm(qx * 1.1 + driftX + 5.2, qy * 1.1 + driftY + 5.2, time * 0.32)
            let warped = fbm(qx + 4 * (wx - 0.5) + 1.6 * driftX, qy + 4 * (wy - 0.5) + 1.6 * driftY, time * 0.32)
            return smoothstep(0.34, 0.7, warped)
        case .sinePlasma:
            let nx = x / scale
            let ny = y / scale
            let r = hypot(px, py) / scale
            let sum = sin(2.6 * nx + 0.9 * time) + sin(3.1 * ny - 1.1 * time)
                + sin(2.2 * (nx + ny) + 0.7 * time) + sin(4.4 * r - 1.5 * time)
            return smoothstep(0.2, 0.8, mix(0.5 + 0.125 * sum, n, 0.35))
        case .lightBand:
            let period = 3.3
            let travel = (time / period).truncatingRemainder(dividingBy: 1)
            let diag = (x / max(boxWidth, 1) + y / max(boxHeight, 1)) * 0.5
            let d = abs(diag - travel)
            let band = exp(-pow(d / 0.15, 2))
            return min(1, max(0, band + n * 0.5))
        case .snowflakes:
            return snow(x: x, y: y, boxHeight: boxHeight, pitch: pitch, time: time, noise: n)
        }
    }

    public static func fbm(_ x: Double, _ y: Double, _ t: Double) -> Double {
        var sum = 0.0
        var amp = 0.5
        var freq = 1.0
        var norm = 0.0
        for _ in 0 ..< 4 {
            sum += amp * valueNoise(x * freq, y * freq, t * freq)
            norm += amp
            amp *= 0.5
            freq *= 2
        }
        return sum / max(norm, 1e-6)
    }

    private static func snow(x: Double, y: Double, boxHeight: Double, pitch: Double, time: Double, noise: Double) -> Double {
        let z = max(0.27 * boxHeight, 11 * pitch)
        let fall = 18 * time
        let cellX = floor(x / z)
        let cellY = floor((y + fall) / z)
        let localX = x - cellX * z
        let localY = y + fall - cellY * z
        let rnd = hash(cellX, cellY, 1)
        let rnd2 = hash(cellX, cellY, 2)
        let cx = (0.25 + 0.5 * rnd) * z
        let cy = (0.25 + 0.5 * rnd2) * z
        let sway = sin(time * 0.7 + rnd * 6) * 4
        let dx = localX - cx - sway
        let dy = localY - cy
        let arm = max(4 * pitch, (0.37 + 0.13 * hash(cellX, cellY, 3)) * z)
        let angle = atan2(dy, dx) + time * 0.35
        let folded = abs(angle.truncatingRemainder(dividingBy: Double.pi / 6))
        let along = hypot(dx, dy)
        var flake = 0.0
        if along < arm {
            let onArm = abs(sin(folded)) * along
            flake = max(flake, exp(-pow(onArm / max(pitch * 0.35, 1), 2)) * (1 - along / arm))
            let branchAt = arm * 0.5
            if along > branchAt * 0.85 {
                let bx = along - branchAt
                let branch = abs(folded - 0.45) * along
                flake = max(flake, exp(-pow(branch / max(pitch * 0.3, 1), 2)) * exp(-pow(bx / (arm * 0.28), 2)) * 0.8)
            }
        }
        let grainZ = 0.4 * z
        let gFall = 36 * time
        let gx = floor(x / grainZ)
        let gy = floor((y + gFall) / grainZ)
        let gLocalX = x - gx * grainZ
        let gLocalY = y + gFall - gy * grainZ
        let gcx = hash(gx, gy, 4) * grainZ
        let gcy = hash(gx, gy, 5) * grainZ
        let grain = hypot(gLocalX - gcx, gLocalY - gcy) < pitch * 0.45
            ? 0.35 + 0.25 * hash(gx, gy, 6) : 0
        return min(1, max(flake, grain) + noise * 0.12)
    }

    private static func valueNoise(_ x: Double, _ y: Double, _ t: Double) -> Double {
        let x0 = floor(x), y0 = floor(y), t0 = floor(t)
        let fx = smoothstep(0, 1, x - x0)
        let fy = smoothstep(0, 1, y - y0)
        let ft = smoothstep(0, 1, t - t0)
        let n000 = hash(x0, y0, t0)
        let n100 = hash(x0 + 1, y0, t0)
        let n010 = hash(x0, y0 + 1, t0)
        let n110 = hash(x0 + 1, y0 + 1, t0)
        let n001 = hash(x0, y0, t0 + 1)
        let n101 = hash(x0 + 1, y0, t0 + 1)
        let n011 = hash(x0, y0 + 1, t0 + 1)
        let n111 = hash(x0 + 1, y0 + 1, t0 + 1)
        let a = mix(mix(n000, n100, fx), mix(n010, n110, fx), fy)
        let b = mix(mix(n001, n101, fx), mix(n011, n111, fx), fy)
        return mix(a, b, ft)
    }

    private static func hash(_ x: Double, _ y: Double, _ z: Double) -> Double {
        let n = sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453
        return n - floor(n)
    }

    private static func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    private static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let t = min(1, max(0, (x - edge0) / (edge1 - edge0)))
        return t * t * (3 - 2 * t)
    }
}
