#include <metal_stdlib>
using namespace metal;

// Orthographic fixture only. A full depth unit spans four screen pixels.
// Both surfaces face the camera, so the normal component is the depth delta.
inline float contact(texture2d<float, access::read> depth, uint2 p, bool reverse) {
    const int2 offsets[] = {{1,0}, {0,1}, {-1,0}, {0,-1}, {1,1}, {-1,1}, {-1,-1}, {1,-1}};
    float center = depth.read(p).r;
    int2 size(depth.get_width(), depth.get_height());
    float obscurance = 0;
    for (int2 offset : offsets) {
        for (int radius = 1; radius <= 3; radius += 2) {
            int2 q = int2(p) + offset * radius;
            if (any(q < 0) || any(q >= size)) continue;
            float dz = (center - depth.read(uint2(q)).r) * (reverse ? -4.f : 4.f);
            float3 delta = float3(float2(q - int2(p)), dz);
            float distance = length(delta);
            float falloff = 1.f - smoothstep(2.f, 5.f, distance);
            obscurance += max(dz - .02f, 0.f) * falloff / distance;
        }
    }
    return min(.15f, obscurance * (.48f / 16.f));
}

kernel void probeContact(texture2d<float, access::read> color [[texture(0)]],
                         texture2d<float, access::read> depth [[texture(1)]],
                         texture2d<float, access::write> out [[texture(2)]],
                         constant uint4 &params [[buffer(0)]],
                         uint2 p [[thread_position_in_grid]]) {
    float4 c = color.read(p);
    uint amount = params.x;
    if (amount && amount <= 100 && params.y <= 1 && params.z <= 1 &&
        (!params.z || p.x >= color.get_width()/2) &&
        color.get_width() == depth.get_width() && color.get_height() == depth.get_height()) {
        c.rgb *= 1.f - (.01f * amount) * contact(depth, p, params.y != 0);
    }
    out.write(c, p);
}
