#include <metal_stdlib>
using namespace metal;

// Same zero padding, channel order and two convolutions as model.py.
kernel void predict(device const float *y, constant float *w, device float *delta,
                    constant uint2 &size, uint2 p [[thread_position_in_grid]]) {
    int2 q = int2(p);
    float4 a = float4(w[200], w[201], w[202], w[203]);
    float4 b = float4(w[204], w[205], w[206], w[207]);
    for (int k = 0; k < 25; ++k) {
        int2 r = q + int2(k % 5 - 2, k / 5 - 2);
        if (any(r < 0) || any(r >= int2(size))) continue;
        float v = y[r.y * size.x + r.x];
        a += v * float4(w[k], w[25+k], w[50+k], w[75+k]);
        b += v * float4(w[100+k], w[125+k], w[150+k], w[175+k]);
    }
    delta[p.y * size.x + p.x] = dot(max(a, 0.f), float4(w[208], w[209], w[210], w[211]))
                              + dot(max(b, 0.f), float4(w[212], w[213], w[214], w[215]));
}

// Protect transparency and borders. A high-contrast guard reduces changes to
// line art and text. A local RGB envelope limits overshoot on softer edges.
kernel void compose(device const uchar4 *src, device const float *delta, device uchar4 *dst,
                    constant uint2 &size, uint2 p [[thread_position_in_grid]]) {
    uint i = p.y * size.x + p.x;
    uchar4 pixel = src[i];
    dst[i] = pixel;
    if (any(p < 2u) || any(p + 2 >= size) || pixel.a != 255) return;
    uchar3 lo = pixel.rgb, hi = lo;
    for (int dy = -2; dy <= 2; dy++) {
        for (int dx = -2; dx <= 2; dx++) {
            uchar4 neighbor = src[i + dy * int(size.x) + dx];
            if (neighbor.a != 255) return;
            if (abs(dx) > 1 || abs(dy) > 1) continue;
            lo = min(lo, neighbor.rgb);
            hi = max(hi, neighbor.rgb);
        }
    }
    float3 span = float3(hi - lo);
    float mask = 1 - smoothstep(60.f, 128.f, max(span.r, max(span.g, span.b)));
    float change = mask * clamp(delta[i] * 255.f, -12.f, 12.f);
    float3 rgb = clamp(float3(pixel.rgb) + change, float3(lo), float3(hi));
    dst[i] = uchar4(uchar3(round(rgb)), pixel.a);
}
