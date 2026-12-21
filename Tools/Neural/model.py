"""Export our fixed 3-layer model without installing a Python ML toolchain.

Field numbers follow Apple's Model, FeatureTypes and NeuralNetwork schemas.
https://github.com/apple/coremltools/tree/main/mlmodel/format
"""
import json
import struct
import sys
from pathlib import Path


def varint(n):
    data = bytearray()
    while n >= 128:
        data.append((n & 127) | 128)
        n >>= 7
    return bytes(data + bytes([n]))


def field(index, value):
    if isinstance(value, int):
        return varint(index << 3) + varint(value)
    if isinstance(value, str):
        value = value.encode("ascii")
    return varint(index << 3 | 2) + varint(len(value)) + value


def feature(name, width, height):
    shape = b"".join(field(1, n) for n in (1, height, width))
    array = shape + field(2, 65568)  # Float32 multi-array
    return field(1, name) + field(3, field(5, array))


def layer(source, destination, tag, parameters):
    names = field(1, destination) + field(2, source) + field(3, destination)
    return field(1, names + field(tag, parameters))


def convolution(inputs, outputs, size, kernel, bias):
    def weights(values):
        return field(1, struct.pack(f"<{len(values)}f", *values))

    channels = field(1, outputs) + field(2, inputs) + field(10, 1)
    geometry = field(20, size)*2 + field(30, 1)*2 + field(40, 1)*2 + field(51, b"")
    return channels + geometry + field(70, 1) + field(90, weights(kernel)) + field(91, weights(bias))


def export(weights, width, height):
    description = field(1, feature("luma", width, height)) + field(10, feature("delta", width, height))
    first = convolution(1, 8, 5, weights[:200], weights[200:208])
    last = convolution(8, 1, 1, weights[208:], [0.])
    graph = (layer("luma", "features", 100, first)
             + layer("features", "positive", 130, field(10, b""))
             + layer("positive", "delta", 100, last))
    return field(1, 3) + field(2, description) + field(500, graph)


if __name__ == "__main__":
    root = Path(sys.argv[1])
    weights = json.loads((root / "weights.json").read_text())
    sizes = [(512, 288), (1512, 949)]
    if len(sys.argv) > 2:
        with Path(sys.argv[2]).open("rb") as image:
            header = image.read(24)
        if len(header) != 24 or not header.startswith(b"\x89PNG\r\n\x1a\n"):
            raise ValueError("Expected a PNG file")
        sizes.append(struct.unpack(">II", header[16:24]))
    for w, h in sizes:
        if not (8 <= w <= 4096 and 8 <= h <= 4096 and w*h <= 9_000_000):
            raise ValueError("Unsupported frame size")
        (root / f"detail{w}x{h}.mlmodel").write_bytes(export(weights, w, h))
