// Analytic scene. The camera and the G-buffer share the same projection.
struct Surface {
    float z;
    float3 normal;
    float3 albedo;
    float gloss;
};

inline void ball(thread Surface &hit, float3 eye, float3 ray, float3 center, float radius, float3 color) {
    float3 v = eye-center;
    float a = dot(ray, ray), b = dot(v, ray);
    float d = b*b-a*(dot(v, v)-radius*radius);
    if (d <= 0) return;
    float t = (-b-sqrt(d))/a;
    if (t > 0 && t < hit.z)
        hit = {t, (v+ray*t)/radius, color, .75f};
}

inline void block(thread Surface &hit, float3 eye, float3 ray, float3 center, float3 extent, float3 color) {
    float3 a = (center-eye-extent)/ray, b = (center-eye+extent)/ray;
    float3 lo = min(a,b), hi = max(a,b);
    float t = max(lo.x,max(lo.y,lo.z));
    if (t <= 0 || t >= hit.z || t > min(hi.x,min(hi.y,hi.z))) return;
    float3 normal = t == lo.x ? float3(1,0,0) : t == lo.y ? float3(0,1,0) : float3(0,0,1);
    hit = {t, -normal*sign(ray), color, .06f};
}

kernel void courtyard(texture2d<float, access::write> color [[texture(0)]],
                      texture2d<float, access::write> geometry [[texture(1)]],
                      constant float2 &camera [[buffer(1)]],
                      uint2 p [[thread_position_in_grid]]) {
    float2 size(color.get_width(), color.get_height());
    float2 xy = (float2(p) + .5f - .5f*size) * float2(1,-1) / camera.x;
    float3 forward = normalize(float3(.12f, -.30f, -1));
    float3 right = normalize(cross(forward, float3(0,1,0)));
    float3 up = cross(right, forward);
    float3 eye(-.72f, 2.45f, 5.8f);
    float3 ray = forward + right*xy.x + up*xy.y;
    float3 ivory(.88f,.80f,.66f), slate(.25f,.36f,.45f), gold(.92f,.61f,.24f);
    Surface hit = {1000.f, float3(0), float3(.4f,.62f,.76f), 0.f};
    if (ray.y < -.001f) {
        float t = -eye.y/ray.y;
        float2 uv = (eye+t*ray).xz;
        float2 seam = abs(fract(uv)-.5f);
        float pattern = fmod(abs(floor(uv.x)+floor(uv.y)),2.f);
        float3 tile = mix(float3(.53f,.64f,.69f), float3(.66f,.73f,.74f), pattern);
        if (max(seam.x,seam.y) > .491f) tile *= .68f;
        hit = {t, float3(0,1,0), tile, .06f};
    }
    block(hit,eye,ray,float3(0,2,-5),float3(16,4,.16f),slate);
    for (int i=-4; i<=4; ++i) {
        float x = i*2.15f;
        block(hit,eye,ray,float3(x,1.8f,-4.70f),float3(.96f,1.65f,.08f),slate*1.25f);
        block(hit,eye,ray,float3(x,1.9f,-3.5f),float3(.22f,2.1f,.22f),ivory);
        block(hit,eye,ray,float3(x,.21f,-3.5f),float3(.39f,.21f,.39f),ivory*.91f);
        block(hit,eye,ray,float3(x,.49f,-3.5f),float3(.29f,.07f,.29f),gold);
        block(hit,eye,ray,float3(x,3.47f,-3.5f),float3(.32f,.12f,.32f),ivory);
    }
    block(hit,eye,ray,float3(0,3.85f,-3.5f),float3(14,.28f,.42f),ivory);
    block(hit,eye,ray,float3(.64f,.24f,-.53f),float3(1.67f,.24f,1.04f),slate);
    block(hit,eye,ray,float3(.64f,.54f,-.53f),float3(1.74f,.06f,1.11f),ivory);
    block(hit,eye,ray,float3(-.25f,1.14f,-.35f),float3(.56f,.54f,.58f),float3(.19f,.62f,.60f));
    ball(hit,eye,ray,float3(-.25f,2.055f,-.35f),.375f,gold);
    ball(hit,eye,ray,float3(1.16f,1.44f,-.48f),.84f,float3(.86f,.36f,.22f));
    ball(hit,eye,ray,float3(-1.68f,.82f,.84f),.82f,float3(.20f,.43f,.66f));
    ball(hit,eye,ray,float3(-.55f,.35f,1.42f),.35f,ivory);
    ball(hit,eye,ray,float3(2.25f,.56f,1.46f),.56f,gold);
    float3 n = hit.normal;
    float3 light = normalize(float3(-.55f,.84f,.42f));
    float3 halfVector = normalize(light-normalize(ray));
    float3 rgb = hit.albedo * (.62f+.46f*saturate(dot(n, light)));
    rgb += hit.gloss * pow(saturate(dot(n, halfVector)), 48.f);
    rgb = mix(rgb,float3(.79f,.87f,.94f),smoothstep(7.f,17.f,hit.z)*.62f);
    color.write(float4(rgb,1),p);
    geometry.write(float4(dot(n,right),dot(n,up),dot(n,-forward),hit.z < 1000 ? hit.z : 0.f),p);
}
