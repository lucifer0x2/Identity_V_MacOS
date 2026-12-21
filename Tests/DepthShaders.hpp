#pragma once

// Force a real dependency on the first and last texture slots. Repeated
// bindings model the aliases observed in the game's composite pass.
static const char shader[] = R"(
float4 vs(uint i : SV_VertexID) : SV_Position {
  return float4(i == 1 ? 3 : -1, i == 2 ? -3 : 1, 0.5, 1);
}
float4 red(out float z : SV_Depth) : SV_Target { z = .25; return float4(1,0,0,1); }
// Keep relative disparity constant across the far, middle and near bands.
float contactZ(float y, float disparity) {
  return 1 - disparity * (y < 17 ? .1 : y < 32 ? .5 : 1);
}
float4 contactRed(float4 p : SV_Position, out float z : SV_Depth) : SV_Target {
  z = contactZ(p.y, .30); return float4(1,0,0,1);
}
float4 graphicsRed(float4 p : SV_Position, out float z : SV_Depth) : SV_Target {
  z = contactZ(p.y, .2575); return float4(1,0,0,1);
}
float4 contactBlue(float4 p : SV_Position, out float z : SV_Depth) : SV_Target {
  z = contactZ(p.y, .25); return float4(0,0,1,1);
}
float4 blue(out float z : SV_Depth) : SV_Target { z = .75; return float4(0,0,1,1); }
Texture2D<float> scene : register(t0);
float readZ(float4 p : SV_Position) : SV_Target { return scene.Load(int3(p.xy,0)); }
Texture2D<float4> layers[17] : register(t111);
float4 composite(float4 p : SV_Position) : SV_Target {
  int3 pixel = int3(p.xy,0);
  float4 sum = 0;
  [unroll] for (int i = 0; i < 17; ++i) sum += layers[i].Load(pixel);
  return scene.Load(pixel) < 1 ? sum / 17 : 0;
}
)";

static ComPtr<ID3DBlob> compile(const char *entry, const char *profile) {
  ComPtr<ID3DBlob> code, errors;
  HRESULT hr = D3DCompile(shader, strlen(shader), "depth", nullptr, nullptr,
                          entry, profile, 0, 0, &code, &errors);
  if (errors) fprintf(stderr, "%s\n", (char *)errors->GetBufferPointer());
  if (FAILED(hr)) exit(1);
  return code;
}
