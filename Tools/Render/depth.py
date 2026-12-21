"""Summarize immediate-context depth evidence. Never select a game texture."""
from collections import Counter
from pathlib import Path
import argparse
import re


def frames(lines):
    """Keep groups inside a single device/present, even with interleaved logs."""
    pending = {}
    for line in lines:
        if "IDV Depth " not in line:
            continue
        row = dict(re.findall(r"(\w+)=([^\s]+)", line.partition("IDV Depth ")[2]))
        if "d" not in row or "f" not in row:
            continue
        device = row["d"]
        if " present " in line:
            if device in pending:
                yield pending.pop(device)
            pending[device] = (row, [])
        elif device in pending and pending[device][0]["f"] == row["f"]:
            pending[device][1].append(row)
    yield from pending.values()


def direction(compare, clear):
    if compare in ("2", "4") and clear == "1":
        return "forward"
    if compare in ("5", "7") and clear == "0":
        return "reverse"
    return "unknown"


def inspect(header, rows):
    """Classify metadata only. A match cannot prove camera identity or coverage."""
    if (header["lists"] != "0" or header["dropped"] != "0" or
            len(rows) != int(header["groups"]) or
            any(r["i"] != str(i) for i, r in enumerate(rows)) or
            sum(int(r.get("n", 0)) for r in rows) != int(header["draws"]) or
            sum("clear" in r for r in rows) != int(header["clears"])):
        return "incomplete", Counter()
    clears, direct, counts = {}, {}, Counter()
    last_write = -1
    for i, row in enumerate(rows):
        if "op" in row:
            if header.get("flow") != "1" or row["op"] not in ("reset", "copy", "resolve"):
                return "incomplete", Counter()
            if row["rt"] == header["bb"] and last_write >= 0:
                counts["later-color"] += 1
            continue
        key = row["z"], row["view"]
        if "clear" in row:
            clears[key] = row["clear"]
            if direct.pop(key, None):
                counts["recleared"] += 1
            continue
        n = int(row["n"])
        if row["omitted"] == "1":
            counts["omitted"] += n
        if row["write"] == "0":
            if row["rt"] == header["bb"] and last_write >= 0:
                counts["later-color"] += n
            continue
        order = direction(row["cmp"], clears.get(key))
        if row["rt"] == "0":
            counts["no-rt0"] += n
            continue
        if row["rt"] != header["bb"]:
            counts["offscreen"] += n
            counts[f'rt{row["rt"]}/z{row["z"]}/{row["size"]}/{order}'] += n
            continue
        last_write = i
        counts["later-color"] = 0
        counts["direct"] += n
        counts[order] += n
        viewport = "0,0," + header["input"].replace("x", ",")
        if (row["size"] != header["input"] or row["samples"] != "1" or
                row["vp"] != "1" or row["rect"] != viewport or row["range"] != "0,1" or
                row["layers"] not in ("0", "1") or row["targets"] != "1" or
                row["srv"] != "1" or row["fmt"] not in ("20", "40", "45", "55")):
            counts["unsupported"] += n
        direct.setdefault(key, set()).add(order)

    if not direct:
        return "no-current-direct-depth", counts
    if len(direct) != 1 or counts["recleared"] or counts["omitted"]:
        return "ambiguous", counts
    if counts["unknown"] or counts["unsupported"] or (counts["forward"] and counts["reverse"]):
        return "unverified-layout-or-order", counts
    if header["spatial"] != "0" or header["input"] != header["output"]:
        return "scaled", counts
    if counts["later-color"]:
        return "later-color", counts
    return "metadata-only", counts


def summary(lines):
    totals = Counter()
    for header, rows in frames(lines):
        try:
            reason, counts = inspect(header, rows)
            details = " ".join(f"{k}={v}" for k, v in sorted(counts.items()) if v)
            line = (f'd={header["d"]} f={header["f"]} {header["input"]}->{header["output"]} '
                    f'draws={header["draws"]} {reason} {details}').rstrip()
            totals[reason] += 1
            yield line
        except (ValueError, KeyError):
            totals["malformed"] += 1
    yield f"Color only. Sampled frames: {dict(totals)}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    for path in parser.parse_args().logs:
        with path.open(errors="replace") as stream:
            for result in summary(stream):
                print(result)
