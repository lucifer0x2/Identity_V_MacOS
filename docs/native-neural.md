# Task 004 phase 4 · Offline neural detail

## Decision

Keep the [playable profile](native-super.md) unchanged. This trial tests single-image detail recovery. The model has a small advantage over a simple unsharp mask on one generated scene and essentially ties it on a second. There is no evidence that the additional processing improves moving game footage. The model has no motion vectors, scene geometry or learned lighting. [DLSS 5 feasibility](dlss5-feasibility.md) covers the distinction.

## Try it

Open **Neural Preview.command** from Finder on Apple Silicon with Xcode and Python 3. The script trains locally, builds the Swift viewer and shows a synthetic image. Click **Open PNG…** for a local screenshot. The divider reveals the original to its left and the Metal result to its right. Move the slider across text, silhouettes and foliage. Close the window to exit. No launcher, microphone, game process, recording, account or external weights are involved. The viewer keeps images in memory and leaves the input file intact.

```sh
./Neural\ Preview.command
./Neural\ Preview.command --preview "$image"
./Neural\ Preview.command --test
./Neural\ Preview.command --benchmark
./Neural\ Preview.command --benchmark "$image"
```

Set `image` to a local PNG before the optional input commands. The decoder accepts sides of 8–4096 pixels and up to 9 megapixels. It converts the first frame to premultiplied 8-bit sRGB. The viewer fits the window. All measurements use the original decoded dimensions. Temporary weights, model files and the executable live under the ignored build tree for a single run. No Python packages are required.

## Model and checks

[Training](../Tools/Neural/train.py) uses seed 4004 and Adam for 1,000 batches of 32 procedural patches. Synthetic edges, waves, corners, noise and flat areas receive variable blur, noise and quantization. No game data trains the model. A 5 × 5 convolution, ReLU and a 1 × 1 convolution predict a luma correction. Eight channels share four opposite filter pairs. The kernels have zero spatial sum. A two-pixel border, transparency checks, local RGB limits, contrast taper and a 12-level cap constrain the [Metal composite](../Tools/Neural/Detail.metal). The contrast taper cannot identify arbitrary HUD text.

The [exporter](../Tools/Neural/model.py) writes the small fixed graph using Apple's [model](https://raw.githubusercontent.com/apple/coremltools/main/mlmodel/format/Model.proto), [feature](https://raw.githubusercontent.com/apple/coremltools/main/mlmodel/format/FeatureTypes.proto) and [layer](https://raw.githubusercontent.com/apple/coremltools/main/mlmodel/format/NeuralNetwork.proto) schemas. [Core ML and native Metal](../Tools/Neural/Benchmark.swift) use the same generated weights. Tests reject nonfinite predictions, residual disagreement of 0.005 or more, or a backend difference above two RGB levels. The observed maximum was one level. The Core ML compute plans preferred the Neural Engine for both convolutions under CPU+ANE and All. These preferences do not prove actual hardware occupancy.

## Quality on matched inputs

The first 3 × 3 prototype scored 36.96 dB against 37.20 dB for the unsharp control on the development pan. Adding more textures alone gave 36.85 dB. Widening the receptive field to 5 × 5 required a wider evaluation border. Results below compare all three paths on identical interiors of the final [two synthetic pans](../Tools/Neural/Frames.swift). Each uses eight one-pixel steps. The rings use a different blur with diagonal neighbors. The baseline adds 0.68 times the difference from the mean of four adjacent luma samples through the same composite. It measures a simple sharpening filter independently of the SUPER grade.

| Pooled RGB PSNR against sharp reference | Input | Unsharp | CNN |
| --- | ---: | ---: | ---: |
| Texture and silhouettes | 34.501 dB | 37.205 dB | 37.499 dB |
| Rings | 27.801 dB | 29.457 dB | 29.447 dB |

Both fixed HUD strips and aligned interior pixels matched exactly across the pans. Flat color, transparency and replay checks passed. The private 1114 × 1000 screenshot changed by an average 1.10 RGB levels out of 255. It has no sharp reference. Inspection showed subtle detail changes and the existing distant contours were still visible. No matched gameplay clip was available. Subpixel motion, camera cuts, actual HUD preservation and visual preference remain open.

## Warm measurements

M3 Pro, macOS 26.7.3, native ARM64. The following run used five warm-ups and 41 sequential wall-clock samples per case. Values give median / p95 milliseconds for the full offline operation from decoded RGBA to a new RGBA array. This includes luma conversion, buffer copies, prediction, Metal composition and waiting for completion. The CPU, GPU, ANE and All labels refer to the permitted Core ML devices for prediction. All use Metal for the final composite. Native Metal combines prediction and composition in one command buffer.

| Input | Native Metal | CPU | CPU+GPU | CPU+ANE | All |
| --- | ---: | ---: | ---: | ---: | ---: |
| 512 × 288 synthetic | 0.51 / 0.57 | 0.79 / 0.82 | 0.72 / 0.79 | 0.88 / 1.27 | 1.05 / 1.16 |
| 1512 × 949 synthetic | 3.14 / 3.20 | 7.36 / 7.52 | 6.94 / 8.99 | 5.98 / 6.15 | 5.96 / 6.10 |
| 1114 × 1000 private PNG | 2.75 / 3.25 | 6.10 / 6.57 | 5.60 / 5.83 | 4.92 / 4.99 | 4.74 / 4.95 |

At 1512 × 949 the median network step alone took 1.09 ms on Metal and 1.79 ms with CPU+ANE, including input and output copies. The benchmark process reached a peak memory footprint of about 260 MiB across all configurations. Training, compilation, load, decoding, presentation, capture and contention with the game are excluded from latency. These results do not establish a game frame rate. No live integration or game timing run was attempted.
