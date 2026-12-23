#include <windows.h>
#include <d3d11.h>
#include <xinput.h>
#include <wrl/client.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>

using Microsoft::WRL::ComPtr;

static void check(HRESULT hr) {
  if (hr != S_OK) {
    fprintf(stderr, "D3D11 result %08lx, stopping\n", hr);
    exit(1);
  }
}

static double now() {
  static const auto freq = [] {
    LARGE_INTEGER hz;
    QueryPerformanceFrequency(&hz);
    return double(hz.QuadPart);
  }();
  LARGE_INTEGER ticks;
  QueryPerformanceCounter(&ticks);
  return ticks.QuadPart / freq;
}

// Read aggregate left-stick coverage only. No buttons, devices or input traces saved.
struct Sticks {
  bool found[4]{};
  bool bins[72]{};
  unsigned checks = 0;
  unsigned between = 0;

  void sample() {
    for (DWORD slot = 0; slot < 4; ++slot) {
      XINPUT_STATE state{};
      if (XInputGetState(slot, &state) != ERROR_SUCCESS) continue;
      found[slot] = true;
      const auto x = state.Gamepad.sThumbLX, y = state.Gamepad.sThumbLY;
      if (std::hypot(x, y) < 16000) continue;
      const auto angle = std::atan2(double(x), double(y)) * 180 / 3.141592653589793;
      ++checks;
      if (std::abs(std::remainder(angle, 45.0)) > 8) ++between;
      bins[int(std::round((angle + 360) / 5)) % 72] = true;
    }
  }

  void report() const {
    printf("XInput slots=%d active samples=%u off-axis samples=%u five-degree bins=%d\n",
           int(std::count(found, found+4, true)), checks, between,
           int(std::count(bins, bins+72, true)));
  }
};

int main(int argc, char **argv) {
  if (argc == 2 && !std::strcmp(argv[1], "--stick")) {
    Sticks sticks;
    const double start = now();
    while (now() - start < 45) {
      sticks.sample();
      Sleep(8);
    }
    sticks.report();
    return 0;
  }
  if (argc != 1) return 2;
  DEVMODEW mode{};
  mode.dmSize = sizeof(mode);
  if (!EnumDisplaySettingsW(nullptr, ENUM_CURRENT_SETTINGS, &mode)) return 2;
  printf("Desktop %lux%lu at %lu Hz\n", mode.dmPelsWidth, mode.dmPelsHeight, mode.dmDisplayFrequency);
  HWND window = CreateWindowA("STATIC", "Identity V - presentation test", WS_OVERLAPPEDWINDOW,
                              40, 60, 640, 360, nullptr, nullptr, nullptr, nullptr);
  if (!window) return 3;
  ShowWindow(window, SW_SHOWNOACTIVATE);
  DXGI_SWAP_CHAIN_DESC desc{};
  desc.BufferDesc = {640, 360, {0, 1}, DXGI_FORMAT_R8G8B8A8_UNORM, {}, {}};
  desc.SampleDesc.Count = desc.BufferCount = 1;
  desc.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
  desc.OutputWindow = window;
  desc.Windowed = TRUE;
  ComPtr<ID3D11Device> device;
  ComPtr<ID3D11DeviceContext> context;
  ComPtr<IDXGISwapChain> chain;
  check(D3D11CreateDeviceAndSwapChain(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, 0,
        nullptr, 0, D3D11_SDK_VERSION, &desc, &chain, &device, nullptr, &context));
  ComPtr<ID3D11Texture2D> buffer;
  ComPtr<ID3D11RenderTargetView> target;
  check(chain->GetBuffer(0, IID_PPV_ARGS(&buffer)));
  check(device->CreateRenderTargetView(buffer.Get(), nullptr, &target));
  Sticks sticks;
  for (UINT sync : {1u, 2u, 0u, 1u}) {
    const double start = now();
    double prior = start;
    std::vector<double> ms;
    while (prior - start < 5) {
      MSG msg;
      while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
        if (msg.message == WM_QUIT || msg.message == WM_CLOSE) return 4;
        DispatchMessageW(&msg);
      }
      sticks.sample();
      const float color[4] = {0.08f, 0.16f, 0.24f + 0.03f * float(std::sin(prior)), 1};
      context->ClearRenderTargetView(target.Get(), color);
      check(chain->Present(sync, 0));
      double next = now();
      if (prior - start >= 1) ms.push_back(1000 * (next - prior));
      prior = next;
    }
    if (ms.empty()) return 5;
    double elapsed = 0;
    for (double dt : ms) elapsed += dt;
    std::sort(ms.begin(), ms.end());
    printf("Present sync=%u n=%zu calls/s=%.2f median=%.2fms p99=%.2fms\n",
           sync, ms.size(), ms.size()*1000/elapsed, ms[ms.size()/2], ms[size_t(std::ceil(ms.size()*.99))-1]);
    fflush(stdout);
  }
  sticks.report();
  DestroyWindow(window);
  return 0;
}
