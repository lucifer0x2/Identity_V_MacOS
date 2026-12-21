#pragma once
#include "log/log.hpp"
#include "util_env.hpp"
#include <array>
#include <atomic>
#include <format>

namespace dxmt {

// Immediate-context metadata only. Never retain a view, touch its allocation
// or issue a GPU command. Texture serials survive renames, not destruction.
class DepthTrace {
  struct Event {
    uint64_t depth = 0, view = 0, color = 0;
    unsigned width = 0, height = 0, format = 0, samples = 0, layers = 0;
    unsigned targets = 0, compare = 0, viewports = 0;
    bool write = false, omitted = false, rename = false, srv = false;
    float clear = 0;
    std::array<float, 6> viewport{};

    bool operator==(const Event &) const = default;
  };
  struct Group {
    Event event;
    unsigned draws;
  };
  static inline std::atomic_uint nextDevice{0};
  const unsigned device = ++nextDevice;
  std::array<Group, 96> groups{};
  unsigned used = 0, binds = 0, draws = 0, clears = 0, lists = 0, dropped = 0;
  uint64_t frame = 0, previousBuffer = 0;
  unsigned previousWidth = 0, previousHeight = 0;
  bool previousScale = false;

  template<class View>
  static Event describe(View *dsv) {
    Event e;
    if (!dsv) return e;
    auto &p = dsv->description();
    D3D11_DEPTH_STENCIL_VIEW_DESC desc{};
    dsv->GetDesc(&desc);
    e.depth = dsv->texture_->idvSerial;
    e.view = dsv->viewId();
    e.width = p.Width;
    e.height = p.Height;
    e.samples = p.SampleCount;
    e.layers = p.RenderTargetArrayLength;
    e.format = desc.Format;
    e.rename = dsv->renamable_ != nullptr;
    e.srv = (dsv->bindFlags() & D3D11_BIND_SHADER_RESOURCE) != 0;
    return e;
  }

  void append(const Event &e, bool draw) {
    if (draw && used && !dropped && groups[used-1].draws && groups[used-1].event == e)
      ++groups[used-1].draws;
    else if (used < groups.size())
      groups[used++] = {e, unsigned(draw)};
    else
      ++dropped;
  }

public:
  const bool enabled = env::getEnvVar("DXMT_IDV_DEPTH") == "v1" &&
                       env::getEnvVar("IDV_NATIVE_RENDER") == "v1";
  void bind() { ++binds; }
  void deferred() { ++lists; }

  template<class View>
  void clear(View *dsv, float value) {
    ++clears;
    auto e = describe(dsv);
    e.clear = value;
    append(e, false);
  }

  template<class State>
  void draw(State &state, ID3D11DepthStencilState *fallback) {
    ++draws;
    auto &om = state.OutputMerger;
    auto &rs = state.Rasterizer;
    auto e = describe(om.DSV.ptr());
    e.omitted = om.DSVLeftOut.ptr() != nullptr;
    e.targets = om.NumRTVs;
    if (om.RTVs[0] && om.RTVs[0]->texture_)
      e.color = om.RTVs[0]->texture_->idvSerial;
    if (om.DSV) {
      D3D11_DEPTH_STENCIL_DESC desc{};
      (om.DepthStencilState ? om.DepthStencilState : fallback)->GetDesc(&desc);
      if (desc.DepthEnable) {
        e.compare = desc.DepthFunc;
        e.write = desc.DepthWriteMask == D3D11_DEPTH_WRITE_MASK_ALL &&
                  !(om.DSV->readonlyFlags() & D3D11_DSV_READ_ONLY_DEPTH);
      }
    }
    e.viewports = rs.NumViewports;
    if (e.viewports) {
      auto &v = rs.viewports[0];
      e.viewport = {v.TopLeftX, v.TopLeftY, v.Width, v.Height, v.MinDepth, v.MaxDepth};
    }
    append(e, true);
  }

  void reset() {
    used = binds = draws = clears = lists = dropped = 0;
    previousBuffer = 0;
  }

  void present(uint64_t buffer, unsigned w, unsigned h, unsigned ow, unsigned oh, bool scale) {
    ++frame;
    bool change = previousBuffer != buffer || previousScale != scale ||
                  previousWidth != ow || previousHeight != oh;
    if (frame <= 8 || change || frame % 120 == 0) {
      auto prefix = std::format("IDV Depth d={} f={} ", device, frame);
      Logger::info(prefix + std::format(
          "present bb={} input={}x{} output={}x{} spatial={} binds={} clears={} draws={} lists={} dropped={} groups={}",
          buffer, w, h, ow, oh, int(scale), binds, clears, draws, lists, dropped, used));
      for (unsigned i = 0; i < used; ++i) {
        auto &e = groups[i].event;
        auto &v = e.viewport;
        Logger::info(prefix + std::format(
            "i={} z={} view={} size={}x{} fmt={} samples={} layers={} rename={} srv={} ",
            i, e.depth, e.view, e.width, e.height, e.format, e.samples, e.layers, int(e.rename), int(e.srv)) +
            (groups[i].draws ? std::format(
                "n={} rt={} targets={} cmp={} write={} omitted={} vp={} rect={},{},{},{} range={},{}",
                groups[i].draws, e.color, e.targets, e.compare, int(e.write), int(e.omitted),
                e.viewports, v[0], v[1], v[2], v[3], v[4], v[5]) : std::format("clear={}", e.clear)));
      }
    }
    reset();
    previousBuffer = buffer;
    previousScale = scale;
    previousWidth = ow;
    previousHeight = oh;
  }
};
} // namespace dxmt
