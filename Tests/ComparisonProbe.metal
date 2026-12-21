// Test-only candidate filters. Never compiled into the trial DLL.
inline float3 fxaaProbe(texture2d<float, access::sample> image, uint2 p, float3 color) {
  constexpr sampler bilinear(coord::pixel, address::clamp_to_edge, filter::linear);
  float2 uv = float2(p) + .5f;
  float3 luma(.299f, .587f, .114f);
  float nw = dot(image.sample(bilinear, uv + float2(-1,-1)).rgb, luma);
  float ne = dot(image.sample(bilinear, uv + float2(1,-1)).rgb, luma);
  float sw = dot(image.sample(bilinear, uv + float2(-1,1)).rgb, luma);
  float se = dot(image.sample(bilinear, uv + float2(1,1)).rgb, luma);
  float lo = min(dot(color, luma), min(min(nw,ne), min(sw,se)));
  float hi = max(dot(color, luma), max(max(nw,ne), max(sw,se)));
  if (hi-lo < max(.04f, hi*.125f)) return color;
  float2 dir = float2(sw+se-nw-ne, nw+sw-ne-se);
  float reduce = max((nw+ne+sw+se)/32.f, 1.f/128.f);
  dir = clamp(dir / (min(abs(dir.x), abs(dir.y)) + reduce), -8.f, 8.f);
  float3 a = .5f * (image.sample(bilinear, uv-dir/6.f).rgb + image.sample(bilinear, uv+dir/6.f).rgb);
  float3 b = .5f*a + .25f*(image.sample(bilinear, uv-dir*.5f).rgb + image.sample(bilinear, uv+dir*.5f).rgb);
  float y = dot(b, luma);
  return y < lo || y > hi ? a : b;
}

inline float3 bloomProbe(texture2d<float, access::sample> image, uint2 p, float3 color) {
  float3 halo = 0;
  for (int j = -2; j <= 2; ++j) for (int i = -2; i <= 2; ++i) {
    int2 pos = clamp(int2(p) + int2(i,j), int2(0), int2(image.get_width(), image.get_height())-1);
    float3 value = image.read(uint2(pos)).rgb;
    halo += max(value - .75f, 0.f) * float((3-abs(i)) * (3-abs(j)));
  }
  return saturate(color + .35f * halo / 81.f);
}
