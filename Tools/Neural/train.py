"""Train a paired ReLU residual network on procedurally generated luma only."""
import json
import math
import random
import sys
from pathlib import Path


def patches(rng, count):
    for _ in range(count):
        angle = rng.random() * math.tau
        u, v = math.cos(angle), math.sin(angle)
        frequency = rng.uniform(.25, 2.5)
        offset = rng.uniform(-2, 2)
        level = rng.uniform(.2, .8)
        gain = rng.uniform(.015, min(level, 1 - level))
        kind = rng.randrange(7)
        phase = rng.uniform(-2, 2)

        def sample(x, y):
            d = u * x + v * y + offset
            t = v * x - u * y + phase
            if kind == 0:
                signal = math.sin(d * frequency)
            elif kind == 1:
                signal = math.tanh(d * 4)
            elif kind == 2:
                signal = math.exp(-d*d*3)
            elif kind == 3:
                signal = math.tanh(d * 5) * math.tanh(t * 5)
            elif kind == 4:
                signal = math.cos(d * frequency) * math.sin(t * frequency)
            elif kind == 5:
                signal = rng.uniform(-.45, .45)
            else:
                signal = 0
            return round((level + gain * signal)*255)/255

        sharp = [sample(x, y) for y in range(-3, 4) for x in range(-3, 4)]
        strength = rng.uniform(.08, .16)
        noisy = rng.uniform(0, .003)
        blurred = []
        for p in (y*7+x for y in range(1, 6) for x in range(1, 6)):
            laplacian = sum(sharp[p+i] - sharp[p] for i in (-7, -1, 1, 7))
            value = sharp[p] + strength * laplacian + rng.uniform(-noisy, noisy)
            blurred.append(round(value*255)/255)
        yield [x - blurred[12] for x in blurred], sharp[24] - blurred[12]


def train():
    rng = random.Random(4004)
    # Four zero-sum filters. Share weights across bright and dark transitions.
    filters = [[rng.uniform(-.04, .04) for _ in range(25)] + [.008, .1] for _ in range(4)]
    first = [[0.] * 27 for _ in filters]
    second = [[0.] * 27 for _ in filters]
    for step in range(1, 1001):
        gradient = [[0.] * 27 for _ in filters]
        for x, target in patches(rng, 32):
            response = [sum(a*b for a, b in zip(x, f)) for f in filters]
            hidden = [math.copysign(max(0, abs(r)-f[25]), r) for f, r in zip(filters, response)]
            error = sum(f[26]*h for f, h in zip(filters, hidden)) - target
            for g, f, h in zip(gradient, filters, hidden):
                if h:
                    for i in range(25):
                        g[i] += error * f[26] * x[i]
                    g[25] -= error * f[26] * math.copysign(1, h)
                    g[26] += error * h
        rate = .003 * math.sqrt(1-.999**step) / (1-.9**step)
        for f, g, m, s in zip(filters, gradient, first, second):
            for i in range(27):
                m[i] = .9*m[i] + .1*g[i]
                s[i] = .999*s[i] + .001*g[i]*g[i]
                f[i] -= rate*m[i] / (math.sqrt(s[i]) + 1e-8)
            f[25] = max(.001, min(.04, f[25]))
            f[12] = -sum(f[:12] + f[13:25])
    kernels, bias, mixing = [], [], []
    for f in filters:
        for sign in (1, -1):
            kernels.extend(sign * a for a in f[:25])
            bias.append(-f[25])
            mixing.append(sign * f[26])
    return kernels + bias + mixing


if __name__ == "__main__":
    Path(sys.argv[1]).write_text(json.dumps(train(), allow_nan=False))
