#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// LobeHub UI's ProgressiveBlur in one pass. Its stacked layers each blur what is behind them by
// twice the one before and fade in over their own segment of the band; here each pixel takes
// the blur those layers would add up to where it lies (sequential Gaussian blurs add as the
// root of their squares). The band's gradient is a view laid over it.
//
// viewport: the visible rect in the view's space (x, y, width, height).
// side: 0 top, 1 bottom, 2 left, 3 right. band: the band's size along the blur.
// layers, maxBlur: as the component's.
[[ stitchable ]] half4 progressiveBlur(
    float2 position,
    SwiftUI::Layer layer,
    float4 viewport,
    float side,
    float band,
    float layers,
    float maxBlur
) {
    float inside;
    if (side < 0.5) {
        inside = position.y - viewport.y;
    } else if (side < 1.5) {
        inside = viewport.y + viewport.w - position.y;
    } else if (side < 2.5) {
        inside = position.x - viewport.x;
    } else {
        inside = viewport.x + viewport.z - position.x;
    }
    half4 base = layer.sample(position);
    float t = 1.0 - inside / max(band, 1.0);
    if (t <= 0.0) {
        return base;
    }
    t = min(t, 1.0);

    {
        float squares = 0.0;
        for (float index = 0.0; index < layers; index += 1.0) {
            float weight = clamp((t - index / layers) * layers, 0.0, 1.0);
            float blur = weight * maxBlur / exp2(layers - 1.0 - index);
            squares += blur * blur;
        }
        float sigma = sqrt(squares);
        if (sigma > 0.25) {
            // A Vogel spiral over two standard deviations, weighted as a Gaussian.
            const float count = 48.0;
            const float golden = 2.39996323;
            half4 sum = base;
            float total = 1.0;
            for (float sample = 0.0; sample < count; sample += 1.0) {
                float radius = 2.0 * sigma * sqrt((sample + 0.5) / count);
                float angle = sample * golden;
                float2 offset = float2(cos(angle), sin(angle)) * radius;
                float weight = exp(-(radius * radius) / (2.0 * sigma * sigma));
                sum += layer.sample(position + offset) * half(weight);
                total += weight;
            }
            base = sum / half(total);
        }
    }
    return base;
}
