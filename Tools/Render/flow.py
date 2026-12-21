"""Trace possible same-present color paths. Never authorize a depth read."""
import argparse
from collections import Counter, defaultdict
from pathlib import Path

if __package__:
    from .depth import direction, frames, inspect
else:
    from depth import direction, frames, inspect


def eligible(row, order):
    return (order != "unknown" and row["srv"] == "1" and row["omitted"] == "0"
            and row["fmt"] in ("20", "40", "45", "55") and row["samples"] == "1"
            and row["layers"] in ("0", "1") and row["targets"] == "1"
            and row["range"] == "0,1" and row["vp"] == "1"
            and row["rect"] == "0,0," + row["size"].replace("x", ","))


def route(header, rows):
    if header.get("flow") != "1":
        return "missing-flow"
    if inspect(header, rows)[0] == "incomplete":
        return "incomplete"
    bb = header["bb"]
    clears = {}
    paths = defaultdict(dict)
    # A key identifies the depth view and its paired target, never a GPU allocation.
    for i, row in enumerate(rows):
        if "clear" in row:
            z = row["z"]
            clears[z] = row["view"], row["clear"]
            for origins in paths.values():
                for key in list(origins):
                    if key[0] == z:
                        del origins[key]
            continue

        rt = row["rt"]
        op = row.get("op", "sample")
        reads = row["reads"].split(",")
        if reads[0] != "0" or any(not item.isdecimal() for item in reads):
            return "incomplete"
        sources = reads[1:]
        if rt == "0":
            continue
        if op != "sample":
            # Even a partial overwrite ends our evidence for the old contents.
            paths.pop(rt, None)
        if op == "reset":
            continue
        for src in sources:
            if src == rt:
                return "ambiguous"
            for key, (path, _) in paths.get(src, {}).items():
                # The same draw may bind both original and postprocessed color.
                # Prefer a shortest observed path for each distinct origin.
                candidate = f"{path}-{op}->{rt}"
                previous, group = paths[rt].get(key, ("", -1))
                if group != i or candidate.count("->") < previous.count("->"):
                    paths[rt][key] = (candidate, i)

        if row.get("write") == "1":
            z = row["z"]
            view, clear = clears.get(z, (None, None))
            order = direction(row["cmp"], clear)
            if view != row["view"] or not eligible(row, order):
                paths.pop(rt, None)
                continue
            key = z, view, rt, order, row["size"], row["fmt"]
            paths[rt][key] = (rt, i)

    origins = paths[bb]
    if not origins:
        return "no-route"
    if len(origins) != 1:
        return "ambiguous"
    (z, _, _, order, size, fmt), (path, last) = next(iter(origins.items()))
    # The final pixel shader may already use depth. Its slot mask does not
    # establish a sample coordinate, surviving fragments or a matching camera.
    depth_input = z in rows[last]["reads"].split(",")[1:] and "op" not in rows[last]
    later = sum(int(r.get("n", 0)) for r in rows[last+1:] if r.get("rt") == bb)
    return (f"metadata-only z={z} fmt={fmt} size={size} {order} {path} "
            f"group={last} depth-input={int(depth_input)} later={later}")


def summary(lines):
    reasons = Counter()
    for header, rows in frames(lines):
        try:
            result = route(header, rows)
            yield (f'd={header["d"]} f={header["f"]} {header["input"]}->{header["output"]} '
                   f'spatial={header["spatial"]} {result}')
            reasons[result.split()[0]] += 1
        except (ValueError, KeyError):
            reasons["malformed"] += 1
    yield f"Color only. Sampled frames: {dict(reasons)}"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    for path in parser.parse_args().logs:
        with path.open(errors="replace") as stream:
            for result in summary(stream):
                print(result)
