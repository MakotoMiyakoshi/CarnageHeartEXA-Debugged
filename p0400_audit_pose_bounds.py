"""Audit JP posed boxes against bone centers and the stored world envelope."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import struct

BASE = 0x08800000
# Allocation-specific pairs for the p0300 t76 operation test.
PAIRS = [(0x965F8B0, 0x96AED00), (0x96D8010, 0x9716840),
         (0x973ABC0, 0x9779500), (0x979D8E0, 0x97D0340),
         (0x97F0910, 0x9823380), (0x9843980, 0x9876400)]
EPS = 0.0001


def inspect(data, unit, pose):
    def vec(at):
        xyz = struct.unpack_from("<3f", data, at - BASE)
        if not all(math.isfinite(x) for x in xyz):
            raise ValueError("Nonfinite coordinate")
        return xyz

    lo, hi = vec(unit + 0xB164), vec(unit + 0xB170)
    if any(x >= y for x, y in zip(lo, hi)):
        raise ValueError("Invalid envelope")
    centers = {}
    boxes = []
    legacy = []
    witness = False
    for slot in range(32):
        addr = unit + 0x98B0 + 48 * slot
        bone, = struct.unpack_from("<i", data, addr - BASE)
        if bone == -1:
            continue
        if not 0 <= bone < 32:
            raise ValueError("Unexpected bone")
        offset, size = vec(addr + 16), vec(addr + 32)
        if min(size) <= 0:
            raise ValueError("Invalid box")
        x, y, z, origin = [vec(pose + bone * 192 + j * 16) for j in range(4)]
        axes = list(zip(x, y, z))
        if any(abs(math.hypot(*axis) - 1) > .001 for axis in axes):
            raise ValueError("Unexpected transform")
        center = tuple(o + sum(v*w for v, w in zip(row, offset))
                       for o, row in zip(origin, axes))
        radius = tuple(sum(abs(v)*w for v, w in zip(row, size))/2 for row in axes)
        # PR 291 scales each local axis length by its own absolute column sum.
        half = tuple(w*sum(map(abs, axis))/2 for w, axis in zip(size, (x, y, z)))
        legacy.append((center, half))
        # Independently transform corners. An interior point outside a face
        # admits a segment parallel to that face through the detailed box.
        for mask in range(8):
            delta = [w*(.5 if mask >> j & 1 else -.5) for j, w in enumerate(size)]
            for i, row in enumerate(axes):
                shift = sum(v*w for v, w in zip(row, delta))
                if abs(shift) > radius[i] + 1e-8:
                    raise ValueError("Corner outside exact projection")
                q = center[i] + .99*shift
                witness |= q < lo[i]-EPS or q > hi[i]+EPS
        centers.setdefault(bone, []).append(center)
        boxes.append((center, radius))
    # Exclude bones with multiple boxes from the independent center check.
    errors = [math.dist(group[0], vec(unit + 0xA0A0 + 16 * bone))
              for bone, group in centers.items() if len(group) == 1]
    if not errors or max(errors) > EPS:
        raise ValueError(f"Center mismatch at {unit:x}: {max(errors, default=None)}")
    outside = [max(max(lo[i] - c[i] + r[i], c[i] + r[i] - hi[i], 0)
                   for i in range(3)) for c, r in boxes]
    predicted = tuple(fn(c[i] + sign*r[i] for c, r in legacy)
                      for fn, sign in ((min, -1), (max, 1)) for i in range(3))
    residual = max(abs(x-y) for x, y in zip(predicted, lo + hi))
    return lo + hi, boxes, len(errors), max(errors), max(outside), residual, witness


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("captures", type=Path)
    args = parser.parse_args()
    out = Path(__file__).resolve().parent.parent / Path(__file__).stem
    out.mkdir(exist_ok=True)
    result = out / "bounds.json"
    result.unlink(missing_ok=True)
    series = [[] for _ in PAIRS]
    digest = hashlib.sha256()
    for index in range(23, 37):
        data = (args.captures / f"t76-ram-{index}.bin").read_bytes()
        if len(data) != 0x1800000:
            raise ValueError("Expected full user RAM")
        digest.update(data)
        for samples, pair in zip(series, PAIRS):
            samples.append(inspect(data, *pair))
    summary = []
    for samples in series:
        bounds, boxes, counts, errors, excess, residual, witness = zip(*samples)
        summary.append(dict(samples=len(samples), distinct_bounds=len(set(bounds)),
                            distinct_box_sets=len(set(map(tuple, boxes))),
                            center_checks=sum(counts), max_center_error=max(errors),
                            outside_samples=sum(x > EPS for x in excess),
                            max_axis_excess=max(excess),
                            max_pr291_error=max(residual),
                            interior_witness_samples=sum(witness)))
    result.write_text(json.dumps(dict(input_sha256=digest.hexdigest(), units=summary),
                                 indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

