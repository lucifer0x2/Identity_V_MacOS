#pragma once
#include "Native.hpp"

namespace dxmt {

// Aligned little-endian words. The host owns request, DXMT reports the
// state it sent to Metal and refreshes the timestamp while encoding.
class ComparisonControl {
  struct Shared {
    uint32_t request;
    uint32_t seconds;
    uint64_t report;
  };
  static_assert(sizeof(Shared) == 16);
  Shared *view = nullptr;
  NativeControl legacy;
  uint64_t last = ~uint64_t(0);
  unsigned frames = 0;

public:
  ComparisonControl() {
    if (env::getEnvVar("IDV_NATIVE_RENDER") != "v2") return;
    HANDLE file = CreateFileW(L"C:\\idv-render-v2.bin", GENERIC_READ | GENERIC_WRITE,
        FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (file != INVALID_HANDLE_VALUE) {
      LARGE_INTEGER bytes;
      if (GetFileSizeEx(file, &bytes) && bytes.QuadPart == sizeof(Shared)) {
        HANDLE map = CreateFileMappingW(file, nullptr, PAGE_READWRITE, 0, 0, nullptr);
        if (map) {
          view = static_cast<Shared *>(MapViewOfFile(map, FILE_MAP_WRITE, 0, 0, sizeof(Shared)));
          CloseHandle(map);
        }
      }
      CloseHandle(file);
    }
    if (!view) Logger::warn("IDV Comparison: OFF (control unavailable)");
  }

  ~ComparisonControl() {
    if (view) UnmapViewOfFile(view);
  }

  uint32_t level(uint32_t surface, bool matched, bool sdr, uint32_t width, uint32_t height) {
    uint32_t spatial = surface & 128;
    uint32_t reason = surface & 127;
    if (!reason) reason = !matched ? 3 : !sdr ? 4 : 0;
    if (!view) return legacy.level(!reason, width, height);

    const uint32_t request = __atomic_load_n(&view->request, __ATOMIC_ACQUIRE);
    uint32_t mode = request & 255;
    uint32_t strength = (request >> 8) & 255;
    uint32_t split = (request >> 16) & 255;
    if ((request >> 24) != 2 || mode > 2 || strength > 100 || split > 1) {
      reason = 5;
      strength = split = 0;
    } else if (!reason && mode && !strength) {
      reason = 6;
    }
    if (reason) mode = 0;
    uint64_t report = (uint64_t(height) << 48) | (uint64_t(width) << 32) |
        ((reason | spatial) << 24) | (split << 16) | (strength << 8) | mode;
    if (report != last || ++frames >= 16) {
      if (report != last) {
        const char *levels[] = {"OFF", "ON", "SUPER"};
        const char *reasons[] = {"ok", "HDR", "MSAA", "size", "format", "control", "zero"};
        Logger::info(str::format("IDV Comparison: ", levels[mode], " ", strength, "% split=", split,
            " ", width, "x", height, spatial ? " MetalFX" : " direct", " reason=", reasons[reason]));
        last = report;
      }
      frames = 0;
      FILETIME ft;
      GetSystemTimeAsFileTime(&ft);
      const uint64_t ticks = (uint64_t(ft.dwHighDateTime) << 32) | ft.dwLowDateTime;
      __atomic_store_n(&view->report, report, __ATOMIC_RELEASE);
      __atomic_store_n(&view->seconds, uint32_t(ticks / 10000000 - 11644473600ULL), __ATOMIC_RELEASE);
    }
    return mode ? request : 0;
  }
};

} // namespace dxmt
