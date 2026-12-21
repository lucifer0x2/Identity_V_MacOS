#pragma once

// Check the raw backbuffer before the normal presentation filter. Only
// background pixels beside the rectangle may darken. Rows 20–21 are HUD.
static void checkContact(D3D11_MAPPED_SUBRESOURCE rgb, D3D11_MAPPED_SUBRESOURCE map,
                         UINT w, UINT h, LONG x, bool reverse, int expected) {
  bool graphics = getenv("IDV_GRAPHICS_FIXTURE") != nullptr;
  int changed = 0, left = 0, right = 0;
  int edge[3]{}, outer[3]{};
  for (LONG j = 0; j < LONG(h); ++j) for (LONG i = 0; i < LONG(w); ++i) {
    bool foreground = i >= x && i < x+32 && j >= 8 && j < 48;
    bool red = foreground != reverse;
    bool overlay = j == 20 || j == 21;
    auto p = (BYTE *)rgb.pData + j*rgb.RowPitch + 4*i;
    float z = ((float *)((BYTE *)map.pData + j*map.RowPitch))[i];
    int band = j < 17 ? 0 : j < 32 ? 1 : 2;
    float disparity = (red ? (graphics ? .2575f : .30f) : .25f) * (band == 0 ? .1f : band == 1 ? .5f : 1.f);
    bool ok = std::abs(z - (1.f - disparity)) <= 1e-7f && p[1] == 0 && p[3] == 255;
    if (graphics && !overlay) {
      auto intensity = p[red ? 0 : 2];
      ok &= p[red ? 2 : 0] == 0;
      if (intensity != 255) {
        ok &= expected && band != 0 && intensity >= 198 && i >= x-10 && i < x+42 && j < 58;
        ++changed;
        if (i < LONG(w/2)) ++left; else ++right;
      }
    } else if (red || overlay) ok &= p[0] == 255 && p[2] == 0;
    else {
      ok &= p[0] == 0;
      if (p[2] != 255) {
        ok &= expected && band != 0 && p[2] >= 198 && i >= x-4 && i < x+36 && j < 52;
        if (band == 1) ok &= i == x-1 || i == x+32;
        ++changed;
        if (i < LONG(w/2)) ++left; else ++right;
      }
    }
    if (j == 12 || j == 26 || j == 40) {
      if (i == x+32) edge[band] = 255 - p[2];
      if (i == x+35) outer[band] = 255 - p[2];
    }
    if (!ok) {
      fprintf(stderr, "SSAO mismatch %ld,%ld: z=%g rgba=%u,%u,%u,%u\n", i,j,z,p[0],p[1],p[2],p[3]);
      exit(5);
    }
  }
  printf("contact expected=%d changed=%d left=%d right=%d\n", expected,changed,left,right);
  if (expected) {
    printf("blue loss near/mid/far: edge=%d/%d/%d outer=%d/%d/%d\n",
           edge[2], edge[1], edge[0], outer[2], outer[1], outer[0]);
    if (graphics) {
      if (edge[0] || outer[0] || edge[2] <= edge[1]) exit(8);
    } else if (edge[0] || !edge[1] || 2*edge[1] >= edge[2] || outer[0] || outer[1] || !outer[2])
      exit(8);
  }
  fflush(stdout);
  if ((expected && !right) || (expected == 1 && !left) || (expected == 2 && left)) exit(6);
}

static void step(const char *name) {
  printf("ready %s\n", name);
  fflush(stdout);
  for (int i = 0; i < 1500; ++i) {
    if (GetFileAttributesA(name) != INVALID_FILE_ATTRIBUTES) return;
    Sleep(20);
  }
  exit(7);
}

template<class Fixture>
static void contactSequence(Fixture &test) {
  test.frame(128,72,48,false);
  step("enable");
  test.frame(128,72,48,false,false,1);
  step("split");
  test.frame(128,72,48,false,false,2);
  test.frame(128,72,48,true);
  test.frame(128,72,48,false,true);
  CHECK(test.chain->ResizeBuffers(1,160,90,DXGI_FORMAT_UNKNOWN,0));
  test.frame(160,90,64,false); // First frame after resize has no known backbuffer.
  test.frame(160,90,64,false,false,2);
  step("zero");
  test.frame(160,90,64,false);
  step("basic");
  test.frame(160,90,64,false);
  step("disable");
  test.frame(160,90,64,false);
}
