#include <metal_stdlib>
using namespace metal;

struct RevealUniforms {
    float2 boxSize;
    float pitch;
    float time;
    float reveal;
    float pattern;
    float revealKind;
    float dark;
    float reduced;
    float dotSize;
    float noiseScale;
    float zoom;
    float blur;
    float dispersion;
    float bend;
    float edgeGlow;
    float dotGlow;
    float hasImage;
    float dotsFade;
    float corner;
    float skipBlur;
    float shockwave;
    float2 grid;
    float imageAspect;
    float pad1;
    float4 boxColor;
    float4 inkColor;
    float4 ring0;
    float4 ring1;
    float4 ring2;
    float4 ring3;
};

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut revealVertex(uint id [[vertex_id]]) {
    float2 pos[3] = { float2(-1, -1), float2(3, -1), float2(-1, 3) };
    VertexOut out;
    out.position = float4(pos[id], 0, 1);
    out.uv = float2(pos[id].x * 0.5 + 0.5, 1.0 - (pos[id].y * 0.5 + 0.5));
    return out;
}

static float hash21(float2 p) {
    float n = sin(dot(p, float2(127.1, 311.7))) * 43758.5453;
    return fract(n);
}

static float valueNoise(float3 p) {
    float3 i = floor(p);
    float3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = hash21(i.xy + i.z * 17.0);
    float n100 = hash21(i.xy + float2(1, 0) + i.z * 17.0);
    float n010 = hash21(i.xy + float2(0, 1) + i.z * 17.0);
    float n110 = hash21(i.xy + float2(1, 1) + i.z * 17.0);
    float n001 = hash21(i.xy + (i.z + 1.0) * 17.0);
    float n101 = hash21(i.xy + float2(1, 0) + (i.z + 1.0) * 17.0);
    float n011 = hash21(i.xy + float2(0, 1) + (i.z + 1.0) * 17.0);
    float n111 = hash21(i.xy + float2(1, 1) + (i.z + 1.0) * 17.0);
    float nx00 = mix(n000, n100, f.x);
    float nx10 = mix(n010, n110, f.x);
    float nx01 = mix(n001, n101, f.x);
    float nx11 = mix(n011, n111, f.x);
    return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

static float fbm(float2 p, float t) {
    float sum = 0.0;
    float amp = 0.5;
    float freq = 1.0;
    float norm = 0.0;
    for (int i = 0; i < 4; i++) {
        sum += amp * valueNoise(float3(p * freq, t * freq));
        norm += amp;
        amp *= 0.5;
        freq *= 2.0;
    }
    return sum / max(norm, 1e-5);
}

static float patternValue(float2 p, constant RevealUniforms &u) {
    float2 centre = u.boxSize * 0.5;
    float2 q = p - centre;
    float scale = max(u.noiseScale, 1.0);
    float n = fbm(p / scale, u.time * 0.32);
    int pattern = int(u.pattern + 0.5);
    if (pattern == 0) {
        float r = length(q) / scale;
        float w = 0.5 + 0.5 * sin(r * 5.2 * M_PI_F / 2.0 - 2.6 * u.time);
        return smoothstep(0.15, 0.85, mix(n, w, 0.6) * (0.55 + 0.6 * n));
    }
    if (pattern == 1) {
        return smoothstep(0.28, 0.74, n);
    }
    if (pattern == 2) {
        float unit = u.boxSize.y / 306.0;
        float phase = p.x / 44.0 - 1.8 * u.time;
        float strand = 72.0 * unit;
        float y1 = strand * sin(phase);
        float y2 = -strand * sin(phase);
        float g1 = exp(-pow((q.y - y1) / max(10.0 * unit, 1.0), 2.0));
        float g2 = exp(-pow((q.y - y2) / max(10.0 * unit, 1.0), 2.0));
        float nearer = cos(phase) >= 0.0 ? g1 : g2;
        float farther = cos(phase) >= 0.0 ? g2 : g1;
        float v = max(nearer, farther * 0.55);
        int column = int(floor(p.x / max(u.pitch, 1.0)));
        if (column % 2 == 0) {
            float low = min(y1, y2);
            float high = max(y1, y2);
            if (q.y > low && q.y < high) {
                float mid = abs(q.y - (y1 + y2) * 0.5);
                v = max(v, exp(-pow(mid / max(6.0 * unit, 1.0), 2.0)) * 0.7);
            }
        }
        return saturate(v);
    }
    if (pattern == 3) {
        float offset = hash21(p);
        float clock = u.time * 2.5 + offset;
        float step = floor(clock);
        float frac = clock - step;
        float a = hash21(p + step);
        float b = hash21(p + step + 1.0);
        float grain = mix(a, b, smoothstep(0.0, 1.0, frac));
        return saturate(mix(n, grain, 0.42));
    }
    if (pattern == 4) {
        float r = length(q) / scale;
        float theta = atan2(q.y, q.x);
        float s = 0.5 + 0.5 * sin(3.0 * theta + 5.5 * r - 2.2 * u.time);
        return smoothstep(0.12, 0.85, mix(n, s, 0.55) * (0.6 + 0.5 * n));
    }
    if (pattern == 5) {
        float2 cell = p / scale;
        float2 drift = float2(0.22, -0.1) * u.time;
        float2 w = float2(
            fbm(cell * 1.1 + drift, u.time * 0.32),
            fbm(cell * 1.1 + drift + 5.2, u.time * 0.32)
        );
        float warped = fbm(cell + 4.0 * (w - 0.5) + 1.6 * drift, u.time * 0.32);
        return smoothstep(0.34, 0.7, warped);
    }
    if (pattern == 6) {
        float2 cell = p / scale;
        float r = length(q) / scale;
        float sum = sin(2.6 * cell.x + 0.9 * u.time) + sin(3.1 * cell.y - 1.1 * u.time)
            + sin(2.2 * (cell.x + cell.y) + 0.7 * u.time) + sin(4.4 * r - 1.5 * u.time);
        return smoothstep(0.2, 0.8, mix(0.5 + 0.125 * sum, n, 0.35));
    }
    if (pattern == 7) {
        float travel = fract(u.time / 3.3);
        float diag = (p.x / max(u.boxSize.x, 1.0) + p.y / max(u.boxSize.y, 1.0)) * 0.5;
        float band = exp(-pow(abs(diag - travel) / 0.15, 2.0));
        return saturate(band + n * 0.5);
    }
    float z = max(0.27 * u.boxSize.y, 11.0 * u.pitch);
    float fall = 18.0 * u.time;
    float2 cell = floor(float2(p.x, p.y + fall) / z);
    float2 local = float2(p.x, p.y + fall) - cell * z;
    float2 c = float2(0.25 + 0.5 * hash21(cell + 1.0), 0.25 + 0.5 * hash21(cell + 2.0)) * z;
    float sway = sin(u.time * 0.7 + hash21(cell) * 6.0) * 4.0;
    float2 d = local - c - float2(sway, 0);
    float arm = max(4.0 * u.pitch, (0.37 + 0.13 * hash21(cell + 3.0)) * z);
    float angle = atan2(d.y, d.x) + u.time * 0.35;
    float folded = abs(fmod(angle, M_PI_F / 6.0));
    float along = length(d);
    float flake = 0.0;
    if (along < arm) {
        float onArm = abs(sin(folded)) * along;
        flake = max(flake, exp(-pow(onArm / max(u.pitch * 0.35, 1.0), 2.0)) * (1.0 - along / arm));
        float branchAt = arm * 0.5;
        if (along > branchAt * 0.85) {
            float branch = abs(folded - 0.45) * along;
            flake = max(flake, exp(-pow(branch / max(u.pitch * 0.3, 1.0), 2.0)) * exp(-pow((along - branchAt) / (arm * 0.28), 2.0)) * 0.8);
        }
    }
    float grainZ = 0.4 * z;
    float2 gcell = floor(float2(p.x, p.y + 36.0 * u.time) / grainZ);
    float2 glocal = float2(p.x, p.y + 36.0 * u.time) - gcell * grainZ;
    float2 gc = float2(hash21(gcell + 4.0), hash21(gcell + 5.0)) * grainZ;
    float grain = length(glocal - gc) < u.pitch * 0.45 ? 0.35 + 0.25 * hash21(gcell + 6.0) : 0.0;
    return saturate(max(flake, grain) + n * 0.12);
}

fragment float4 patternFragment(VertexOut in [[stage_in]], constant RevealUniforms &u [[buffer(0)]]) {
    float2 grid = max(u.grid, float2(1));
    float2 dot = (floor(in.uv * grid) + 0.5) / grid;
    float2 p = dot * u.boxSize;
    float v = patternValue(p, u);
    return float4(v, v, v, 1);
}

static float roundedDistance(float2 p, float2 size, float radius) {
    float2 q = abs(p - size * 0.5) - (size * 0.5 - radius);
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
}

static float edgeDistance(float2 p, float2 size) {
    return min(min(p.x, p.y), min(size.x - p.x, size.y - p.y));
}

/// Fills the box with the picture at its own proportions, cropping the overflow evenly.
static float2 coverScale(constant RevealUniforms &u) {
    float box = u.boxSize.x / max(u.boxSize.y, 1.0);
    float image = u.imageAspect > 0.0 ? u.imageAspect : box;
    return image > box ? float2(box / image, 1.0) : float2(1.0, image / box);
}

static float3 readPicture(texture2d<float> image, sampler s, float2 uv, float lodBias, float2 cover) {
    return image.sample(s, 0.5 + (uv - 0.5) * cover, bias(lodBias)).rgb;
}

static float revealMask(float2 p, constant RevealUniforms &u, thread float &frontDist) {
    float R = u.reveal;
    float2 centre = u.boxSize * 0.5;
    float2 q = p - centre;
    float halfDiag = length(u.boxSize) * 0.5;
    int kind = int(u.revealKind + 0.5);
    frontDist = 1e5;
    if (kind == 0) {
        float front = (1.3 * R - 0.1) * halfDiag;
        float d = length(q);
        frontDist = d - front;
        return 1.0 - smoothstep(-2.0, 2.0, frontDist);
    }
    if (kind == 1) {
        return R;
    }
    if (kind == 2) {
        float unit = u.boxSize.y / 306.0;
        float wave = 22.0 * sin(p.x / 44.0 - 1.8 * u.time) * (1.0 - R) * unit;
        float open = R * (u.boxSize.y * 0.5 + 30.0) + wave;
        frontDist = abs(q.y) - open;
        return 1.0 - smoothstep(-2.0, 2.0, frontDist);
    }
    if (kind == 3) {
        return R;
    }
    if (kind == 4) {
        float r = length(q) / max(halfDiag, 1.0);
        float angle = atan2(q.y, q.x) + M_PI_F;
        float key = 0.72 * r + 0.28 * angle / (2.0 * M_PI_F);
        frontDist = (key - (1.12 * R - 0.06)) * halfDiag;
        return 1.0 - smoothstep(-0.02, 0.02, key - (1.12 * R - 0.06));
    }
    if (kind == 5) {
        float n = fbm(p / max(u.noiseScale, 1.0) * 0.5, 0.0);
        float edge = 1.3 * R - 0.15;
        frontDist = (n - edge) * 80.0;
        return 1.0 - smoothstep(edge - 0.03, edge + 0.03, n);
    }
    if (kind == 6) {
        float2 cell = p / max(u.noiseScale, 1.0);
        float r = length(q) / max(u.noiseScale, 1.0);
        float sum = sin(2.6 * cell.x + 0.9 * u.time) + sin(3.1 * cell.y - 1.1 * u.time)
            + sin(2.2 * (cell.x + cell.y) + 0.7 * u.time) + sin(4.4 * r - 1.5 * u.time);
        float map = 0.5 + 0.125 * sum;
        float edge = 1.25 * R - 0.1;
        frontDist = (map - edge) * 60.0;
        return 1.0 - smoothstep(edge - 0.03, edge + 0.03, map);
    }
    if (kind == 7) {
        float front = (1.22 * R - 0.06) * u.boxSize.y;
        frontDist = p.y - front;
        return 1.0 - smoothstep(-1.0, 1.0, frontDist);
    }
    float cell = max(u.boxSize.y / 5.0, 8.0);
    float2 id = floor(p / cell);
    float start = hash21(id) * 0.55;
    float local = saturate((R - start) / max(1.0 - start, 0.01));
    float2 seed = (id + float2(hash21(id + 2.0), hash21(id + 5.0))) * cell;
    float radius = local * cell * 0.85;
    frontDist = length(p - seed) - radius;
    return 1.0 - smoothstep(-2.0, 2.0, frontDist);
}

fragment float4 boxFragment(
    VertexOut in [[stage_in]],
    constant RevealUniforms &u [[buffer(0)]],
    texture2d<float> patternTex [[texture(0)]],
    texture2d<float> imageTex [[texture(1)]],
    sampler patternSampler [[sampler(0)]],
    sampler imageSampler [[sampler(1)]]
) {
    float2 p = in.uv * u.boxSize;
    float sd = roundedDistance(p, u.boxSize, u.corner);
    if (sd > 1.0) { return float4(0); }
    float cover = saturate(0.5 - sd);

    float3 box = u.boxColor.rgb;
    float3 ink = u.inkColor.rgb;
    float3 colour = box;

    float2 grid = max(u.grid, float2(1));
    float2 cell = floor(in.uv * grid);
    float2 dotUV = (cell + 0.5) / grid;
    float v = patternTex.sample(patternSampler, dotUV).r;
    float2 dotP = dotUV * u.boxSize;
    float dist = length(p - dotP);
    float radius = mix(0.55, u.pitch * u.dotSize, v);
    float opacity = mix(0.1, 1.0, v);
    float edge = edgeDistance(p, u.boxSize);
    float vignette = 0.45 + 0.55 * smoothstep(8.0, 72.0, edge);
    float dotMask = 1.0 - smoothstep(radius - 0.6, radius + 0.6, dist);
    float dots = dotMask * opacity * vignette * u.dotsFade;

    if (u.dark > 0.5 && u.dotGlow > 0.0) {
        float glow = 0.0;
        float sigma = 0.3 * u.pitch;
        for (int oy = -1; oy <= 1; oy++) {
            for (int ox = -1; ox <= 1; ox++) {
                float2 nUV = (cell + float2(ox, oy) + 0.5) / grid;
                if (nUV.x < 0.0 || nUV.y < 0.0 || nUV.x > 1.0 || nUV.y > 1.0) { continue; }
                float nv = patternTex.sample(patternSampler, nUV).r;
                float nd = length(p - nUV * u.boxSize);
                glow += nv * nv * exp(-0.5 * (nd * nd) / max(sigma * sigma, 0.01));
            }
        }
        colour += ink * glow * u.dotGlow * 0.35 * u.dotsFade * (1.0 - u.reveal);
    }

    if (u.dark > 0.5 && u.edgeGlow > 0.0 && u.reveal < 0.34) {
        float d = max(-sd, 0.0);
        float outerBreath = 0.5 + 0.5 * sin(u.time * 2.0 * M_PI_F / 2.4);
        float innerBreath = 0.5 + 0.5 * sin(u.time * 2.0 * M_PI_F / 3.7 + M_PI_F);
        float haze = exp(-d / 12.0);
        float rim = exp(-d / 2.5);
        float angle = atan2(p.y - u.boxSize.y * 0.5, p.x - u.boxSize.x * 0.5);
        float arc1 = pow(max(0.0, cos(angle - u.time * 2.0 * M_PI_F / 8.0)), 8.0);
        float arc2 = pow(max(0.0, cos(angle - u.time * 2.0 * M_PI_F / 8.0 + M_PI_F)), 8.0);
        float outer = (haze * 0.35 + rim) * (0.55 + 0.45 * outerBreath) + (arc1 + arc2) * rim * 0.8;
        float band = exp(-0.5 * pow((d - 6.0) / 3.5, 2.0));
        float innerHaze = exp(-d / 18.0) * 0.25;
        float arcA = pow(max(0.0, cos(angle + u.time * 2.0 * M_PI_F / 11.0)), 6.0);
        float arcB = pow(max(0.0, cos(angle + u.time * 2.0 * M_PI_F / 11.0 + 2.094)), 6.0);
        float arcC = pow(max(0.0, cos(angle + u.time * 2.0 * M_PI_F / 11.0 + 4.189)), 6.0);
        float inner = (band + innerHaze) * (0.55 + 0.45 * innerBreath) + (arcA + arcB + arcC) * band * 0.5;
        float fade = 1.0 - smoothstep(0.0, 0.33, u.reveal);
        colour += ink * (outer + inner) * u.edgeGlow * fade;
    }

    colour = mix(colour, ink, dots * (1.0 - saturate(u.reveal * 1.4)));

    if (u.hasImage > 0.5 && u.reveal > 0.0) {
        float frontDist = 0.0;
        float mask = revealMask(p, u, frontDist);
        float R = u.reveal;
        float2 centre = float2(0.5);
        float zoom = 1.0 + u.zoom * (1.0 - R);
        float2 uv = centre + (in.uv - centre) / zoom;

        float dEdge = max(-sd, 0.0);
        float2 inward = normalize(u.boxSize * 0.5 - p + 1e-4);
        float bendAmt = 0.0;
        if (u.reduced < 0.5 && dEdge < 26.0) {
            bendAmt = u.bend * 2.0 * pow(1.0 - R, 0.7) * pow(1.0 - dEdge / 26.0, 2.0);
        }
        if (u.reduced < 0.5 && frontDist < 0.0 && frontDist > -20.0 && R < 0.85) {
            float wobble = 1.0 + 0.67 * (fbm(p / 40.0, u.time * 0.2) * 2.0 - 1.0);
            bendAmt += u.bend * exp(-pow((-frontDist) / 14.0, 2.0)) * wobble * (1.0 - smoothstep(0.7, 0.85, R));
        }
        float2 moved = inward * bendAmt / max(u.boxSize, float2(1));
        uv += moved;

        int kind = int(u.revealKind + 0.5);
        if (kind == 0 && u.reduced < 0.5) {
            float halfDiag = length(u.boxSize) * 0.5;
            float front = max((1.3 * R - 0.1) * halfDiag, 1.0);
            float distC = length(p - u.boxSize * 0.5);
            float uu = distC / front;
            float k = 0.5 * (1.0 - R);
            float2 fromC = (uv - centre);
            uv = centre + fromC * (1.0 - k + k * uu * uu);
            float wave = sin((distC - front) * 0.18) * exp(-abs(distC - front) / 28.0) * (1.0 - R) * 0.012;
            uv += normalize(fromC + 1e-4) * wave;
        }

        if (u.shockwave > 0.5 && u.reduced < 0.5) {
            float halfDiag = length(u.boxSize) * 0.5;
            float ring = R * 1.25 * halfDiag;
            float width = 0.12 * halfDiag;
            float distC = length(p - u.boxSize * 0.5);
            float x = (distC - ring) / max(width, 1.0);
            float z = 0.75 * x;
            float A = smoothstep(0.0, 0.08, R) * (1.0 - smoothstep(0.55, 1.0, R));
            float push = u.bend * 1.6 * 2.33 * z * exp(-z * z) * A;
            float2 dir = normalize(p - u.boxSize * 0.5 + 1e-4);
            uv += dir * push / max(u.boxSize, float2(1));
            moved += dir * push / max(u.boxSize, float2(1));
        }

        float bias = 0.0;
        if (u.skipBlur < 0.5 && u.reduced < 0.5) {
            bias = 3.0 * u.blur * pow(1.0 - R, 0.8);
        }
        if (kind == 1) {
            bias = R < 0.5 ? 4.5 : 4.5 * (1.0 - (R - 0.5) * 2.0);
            float grow = saturate(R * 2.0);
            float dotRadius = u.pitch * 0.5 * grow;
            float2 cellP = (floor(p / u.pitch) + 0.5) * u.pitch;
            float inDot = 1.0 - smoothstep(dotRadius - 0.8, dotRadius + 0.8, length(p - cellP));
            mask = R < 0.5 ? inDot : mix(inDot, 1.0, (R - 0.5) * 2.0);
            if (R < 0.5) {
                uv = cellP / u.boxSize;
            }
        }
        if (kind == 3) {
            bias = 6.0 * pow(1.0 - R, 1.4);
        }
        if (kind == 7 && frontDist < 0.0 && frontDist > -u.boxSize.y * 0.16) {
            float t = saturate(-frontDist / max(u.boxSize.y * 0.16, 1.0));
            float block = mix(16.0, 2.0, t);
            uv = (floor(uv * u.boxSize / block) + 0.5) * block / u.boxSize;
            bias = max(bias, 1.5);
        }

        float2 cover = coverScale(u);
        float3 picture;
        if (u.reduced > 0.5 || length(moved) < 1e-5) {
            picture = readPicture(imageTex, imageSampler, uv, bias, cover);
        } else {
            float2 redUV = uv + moved * u.dispersion;
            float2 blueUV = uv - moved * u.dispersion;
            picture = float3(
                readPicture(imageTex, imageSampler, redUV, bias, cover).r,
                readPicture(imageTex, imageSampler, uv, bias, cover).g,
                readPicture(imageTex, imageSampler, blueUV, bias, cover).b
            );
        }

        if (kind == 3 && u.reduced < 0.5) {
            float grain = (hash21(p + floor(u.time * 24.0)) - 0.5) * 0.9 * pow(1.0 - R, 2.0);
            picture = saturate(picture + grain);
        }

        if (u.shockwave > 0.5 && mask > 0.01) {
            float halfDiag = length(u.boxSize) * 0.5;
            float ring = R * 1.25 * halfDiag;
            float width = 0.12 * halfDiag;
            float distC = length(p - u.boxSize * 0.5);
            float x = (distC - ring) / max(width, 1.0);
            float A = smoothstep(0.0, 0.08, R) * (1.0 - smoothstep(0.55, 1.0, R));
            float glow = A * exp(-0.5 * x * x);
            float3 c0 = u.ring0.rgb;
            float3 c1 = u.ring1.rgb;
            float3 c2 = u.ring2.rgb;
            float3 c3 = u.ring3.rgb;
            float t = saturate(x * 0.5 + 0.5);
            float3 ringColour = t < 0.33 ? mix(c0, c1, t / 0.33) : (t < 0.66 ? mix(c1, c2, (t - 0.33) / 0.33) : mix(c2, c3, (t - 0.66) / 0.34));
            if (u.dark > 0.5) {
                picture += ringColour * glow * 0.16;
            } else {
                picture = mix(picture, ringColour, glow * 0.12);
            }
        }

        float line = 0.0;
        if (frontDist < 0.0 && frontDist > -3.0 && R < 0.85) {
            line = (u.dark > 0.5 ? 0.55 : 0.22) * (1.0 - smoothstep(0.7, 0.85, R));
        }
        picture = mix(picture, float3(1), line);
        colour = mix(colour, picture, mask);
    }

    return float4(colour * cover, cover);
}
