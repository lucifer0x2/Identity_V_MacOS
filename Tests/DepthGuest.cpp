// Synthetic x64 D3D11 guest. Readbacks are confined to this test process.
#include <windows.h>
#include <d3d11.h>
#include <d3dcompiler.h>
#include <wrl/client.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>

using Microsoft::WRL::ComPtr;
#define CHECK(call) do { HRESULT hr = (call); if (FAILED(hr)) { \
  fprintf(stderr, "line %d: %08lx\n", __LINE__, hr); exit(1); } } while (0)

static const char shader[] = R"(
float4 vs(uint i : SV_VertexID) : SV_Position {
  return float4(i == 1 ? 3 : -1, i == 2 ? -3 : 1, 0.5, 1);
}
float4 red(out float z : SV_Depth) : SV_Target { z = .25; return float4(1,0,0,1); }
float4 blue(out float z : SV_Depth) : SV_Target { z = .75; return float4(0,0,1,1); }
Texture2D<float> scene : register(t0);
float readZ(float4 p : SV_Position) : SV_Target { return scene.Load(int3(p.xy,0)); }
)";

static ComPtr<ID3DBlob> compile(const char *entry, const char *profile) {
  ComPtr<ID3DBlob> code, errors;
  HRESULT hr = D3DCompile(shader, strlen(shader), "depth", nullptr, nullptr,
                          entry, profile, 0, 0, &code, &errors);
  if (errors) fprintf(stderr, "%s\n", (char *)errors->GetBufferPointer());
  if (FAILED(hr)) exit(1);
  return code;
}

struct Fixture {
  ComPtr<ID3D11Device> dev;
  ComPtr<ID3D11DeviceContext> ctx;
  ComPtr<IDXGISwapChain> chain;
  ComPtr<ID3D11VertexShader> vertex;
  ComPtr<ID3D11PixelShader> red, blue, readZ;
  ComPtr<ID3D11RasterizerState> raster;
  ComPtr<ID3D11DepthStencilState> greater;

  Fixture(HWND window) {
    DXGI_SWAP_CHAIN_DESC swap{};
    swap.BufferDesc = {128, 72, {0, 1}, DXGI_FORMAT_R8G8B8A8_UNORM, {}, {}};
    swap.SampleDesc.Count = swap.BufferCount = 1;
    swap.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    swap.OutputWindow = window;
    swap.Windowed = TRUE;
    CHECK(D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0,
          nullptr, 0, D3D11_SDK_VERSION, &swap, &chain, &dev, nullptr, &ctx));
    auto code = compile("vs", "vs_5_0");
    CHECK(dev->CreateVertexShader(code->GetBufferPointer(), code->GetBufferSize(), nullptr, &vertex));
    auto pixel = [&](const char *name, ID3D11PixelShader **ps) {
      auto blob = compile(name, "ps_5_0");
      CHECK(dev->CreatePixelShader(blob->GetBufferPointer(), blob->GetBufferSize(), nullptr, ps));
    };
    pixel("red", &red);
    pixel("blue", &blue);
    pixel("readZ", &readZ);
    D3D11_RASTERIZER_DESC rs{};
    rs.FillMode = D3D11_FILL_SOLID;
    rs.CullMode = D3D11_CULL_NONE;
    rs.ScissorEnable = rs.DepthClipEnable = TRUE;
    CHECK(dev->CreateRasterizerState(&rs, &raster));
    D3D11_DEPTH_STENCIL_DESC ds{};
    ds.DepthEnable = TRUE;
    ds.DepthWriteMask = D3D11_DEPTH_WRITE_MASK_ALL;
    ds.DepthFunc = D3D11_COMPARISON_GREATER;
    CHECK(dev->CreateDepthStencilState(&ds, &greater));
  }

  ComPtr<ID3D11Texture2D> texture(UINT w, UINT h, DXGI_FORMAT format, UINT bind) {
    D3D11_TEXTURE2D_DESC desc{w, h, 1, 1, format, {1, 0}, D3D11_USAGE_DEFAULT, bind, 0, 0};
    if (!bind) {
      desc.Usage = D3D11_USAGE_STAGING;
      desc.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
    }
    ComPtr<ID3D11Texture2D> out;
    CHECK(dev->CreateTexture2D(&desc, nullptr, &out));
    return out;
  }

  void frame(UINT w, UINT h, LONG x, bool reverse, bool menu = false) {
    ComPtr<ID3D11Texture2D> color;
    CHECK(chain->GetBuffer(0, IID_PPV_ARGS(&color)));
    ComPtr<ID3D11RenderTargetView> rt;
    CHECK(dev->CreateRenderTargetView(color.Get(), nullptr, &rt));
    ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
    ctx->VSSetShader(vertex.Get(), nullptr, 0);
    ctx->RSSetState(raster.Get());
    D3D11_VIEWPORT vp{0, 0, float(w), float(h), 0, 1};
    ctx->RSSetViewports(1, &vp);
    auto draw = [&](ID3D11PixelShader *ps, D3D11_RECT rect) {
      ctx->RSSetScissorRects(1, &rect);
      ctx->PSSetShader(ps, nullptr, 0);
      ctx->Draw(3, 0);
    };
    D3D11_RECT full{0, 0, LONG(w), LONG(h)};
    if (!menu) {
      auto depth = texture(w, h, DXGI_FORMAT_R32_TYPELESS, D3D11_BIND_DEPTH_STENCIL | D3D11_BIND_SHADER_RESOURCE);
      ComPtr<ID3D11DepthStencilView> dsv;
      D3D11_DEPTH_STENCIL_VIEW_DESC dd{DXGI_FORMAT_D32_FLOAT, D3D11_DSV_DIMENSION_TEXTURE2D, 0, {}};
      CHECK(dev->CreateDepthStencilView(depth.Get(), &dd, &dsv));
      ctx->OMSetDepthStencilState(reverse ? greater.Get() : nullptr, 0);
      ctx->ClearDepthStencilView(dsv.Get(), D3D11_CLEAR_DEPTH, reverse ? 0 : 1, 0);
      ctx->OMSetRenderTargets(1, rt.GetAddressOf(), dsv.Get());
      draw(reverse ? blue.Get() : red.Get(), {x, 8, x + 32, 48});
      draw(reverse ? red.Get() : blue.Get(), full); // Far geometry must lose inside.

      auto sampled = texture(w, h, DXGI_FORMAT_R32_FLOAT, D3D11_BIND_RENDER_TARGET);
      ComPtr<ID3D11RenderTargetView> out;
      CHECK(dev->CreateRenderTargetView(sampled.Get(), nullptr, &out));
      ctx->OMSetRenderTargets(1, out.GetAddressOf(), nullptr);
      D3D11_SHADER_RESOURCE_VIEW_DESC sd{DXGI_FORMAT_R32_FLOAT, D3D11_SRV_DIMENSION_TEXTURE2D, {}};
      sd.Texture2D.MipLevels = 1;
      ComPtr<ID3D11ShaderResourceView> srv;
      CHECK(dev->CreateShaderResourceView(depth.Get(), &sd, &srv));
      ctx->PSSetShaderResources(0, 1, srv.GetAddressOf());
      draw(readZ.Get(), full);
      ctx->OMSetRenderTargets(0, nullptr, nullptr);
      ID3D11ShaderResourceView *none = nullptr;
      ctx->PSSetShaderResources(0, 1, &none);
      auto c = texture(w, h, DXGI_FORMAT_R8G8B8A8_UNORM, 0);
      auto z = texture(w, h, DXGI_FORMAT_R32_FLOAT, 0);
      ctx->CopyResource(c.Get(), color.Get());
      ctx->CopyResource(z.Get(), sampled.Get());
      D3D11_MAPPED_SUBRESOURCE rgb{}, map{};
      CHECK(ctx->Map(c.Get(), 0, D3D11_MAP_READ, 0, &rgb));
      CHECK(ctx->Map(z.Get(), 0, D3D11_MAP_READ, 0, &map));
      for (LONG j = 0; j < LONG(h); ++j) for (LONG i = 0; i < LONG(w); ++i) {
        bool nearPixel = i >= x && i < x + 32 && j >= 8 && j < 48;
        bool isRed = nearPixel != reverse;
        auto p = (BYTE *)rgb.pData + j * rgb.RowPitch + 4 * i;
        auto value = ((float *)((BYTE *)map.pData + j * map.RowPitch))[i];
        if (value != (isRed ? .25f : .75f) || p[0] != 255 * isRed || p[2] != 255 * !isRed) {
          fprintf(stderr, "mismatch %ld,%ld depth=%g red=%u blue=%u\n", i, j, value, p[0], p[2]);
          exit(2);
        }
      }
      ctx->Unmap(c.Get(), 0);
      ctx->Unmap(z.Get(), 0);
      printf("matched %u pixels x=%ld reverse=%d\n", w*h, x, reverse);
    }
    ctx->OMSetRenderTargets(1, rt.GetAddressOf(), nullptr);
    draw(red.Get(), menu ? full : D3D11_RECT{0, 0, 24, 4});
    ctx->ClearState();
    CHECK(chain->Present(0, 0));
  }
};

int main() {
  HWND window = CreateWindowA("STATIC", "Depth fixture", WS_OVERLAPPEDWINDOW | WS_VISIBLE,
                              80, 80, 320, 200, nullptr, nullptr, nullptr, nullptr);
  if (!window) { fprintf(stderr, "window unavailable\n"); return 3; }
  {
    Fixture test(window);
    test.frame(128, 72, 12, false);
    test.frame(128, 72, 17, false);
    test.frame(128, 72, 86, true);
    test.frame(128, 72, 0, false, true);
    CHECK(test.chain->ResizeBuffers(1, 160, 90, DXGI_FORMAT_UNKNOWN, 0));
    test.frame(160, 90, 32, false);
    if (getenv("IDV_COMPARE_LOOP")) {
      for (int i = 0; i < 240; ++i) {
        test.frame(160, 90, 0, false, true);
        Sleep(25);
      }
    }
  }
  DestroyWindow(window);
  puts("Depth guest OK");
}
