"""Offline controlled segment tests on the p0400 pose samples."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import struct
import sys
sys.dont_write_bytecode = True
from p0400_audit_pose_bounds import BASE, PAIRS, inspect

STEP = 0.1
MARGIN = 0.001


def run(data, unit, pose):
    env, boxes, *_ = inspect(data, unit, pose)
    # Horizontal segments travel along world Z. Intersect all three local
    # slabs, dropping a small spatial margin to exclude grazing contacts.
    def vec(at):
        return struct.unpack_from("<3f", data, at - BASE)

    bones = [struct.unpack_from("<i", data, unit + 0x98B0 + 48*i - BASE)[0]
             for i in range(32)]
    shapes = []
    for slot, k in enumerate(bones):
        if k == -1:
            continue
        center, radius = boxes[len(shapes)]
        size = vec(unit + 0x98D0 + slot*48)
        axes = [vec(pose + k*192 + i*16) for i in range(3)]
        shapes.append((center, radius, axes, size))
    low = [min(c[i]-r[i] for c, r in boxes) for i in range(3)]
    high = [max(c[i]+r[i] for c, r in boxes) for i in range(3)]
    z0, z1 = low[2]-1, high[2]+1
    # Anchor grid at the stored outline midpoint, with an extra grid cell
    # around the exact projection. Deduplicate lines shared by many boxes.
    anchor = [(env[i] + env[i+3])/2 for i in range(2)]
    def grid(i):
        return range(math.floor((low[i]-anchor[i])/STEP)-1,
                     math.ceil((high[i]-anchor[i])/STEP)+2)

    hits = set()
    for center, _, axes, size in shapes:
        for ix in grid(0):
            dx = anchor[0]+ix*STEP-center[0]
            for iy in grid(1):
                dy = anchor[1]+iy*STEP-center[1]
                if (ix, iy) in hits:
                    continue
                start, end = z0-center[2], z1-center[2]
                for (a, b, c), width in zip(axes, size):
                    offset = a*dx+b*dy
                    h = width/2-MARGIN
                    if abs(c) < 1e-10:
                        if abs(offset) > h:
                            break
                    else:
                        t, u = (-h-offset)/c, (h-offset)/c
                        start, end = max(start, min(t, u)), min(end, max(t, u))
                        if end <= start:
                            break
                else:
                    if not all(abs(a*dx+b*dy+c*(start+end)/2) < w/2
                               for (a, b, c), w in zip(axes, size)):
                        raise ValueError("Intersection midpoint outside box")
                    hits.add((ix, iy))
    rejected = control = 0
    for ix, iy in hits:
        x, y = anchor[0]+ix*STEP, anchor[1]+iy*STEP
        rejected += max(env[0]-x, env[1]-y, x-env[3], y-env[4],
                        env[2]-z1, z0-env[5]) > MARGIN
        control += not (low[0] <= x <= high[0] and low[1] <= y <= high[1])
    return len(hits), rejected, control


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("captures", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parent.parent
    previous = json.loads((root / "p0400_audit_pose_bounds/bounds.json").read_text())
    out = root / Path(__file__).stem
    out.mkdir(exist_ok=True)
    result = out / "segments.json"
    result.unlink(missing_ok=True)
    digest = hashlib.sha256()
    rows = []
    for index in range(23, 37):
        data = (args.captures / f"t76-ram-{index}.bin").read_bytes()
        digest.update(data)
        if index % 2:
            for slot, pair in enumerate(PAIRS):
                hits, rejected, control = run(data, *pair)
                rows.append(dict(index=index, slot=slot, hits=hits,
                                 rejected=rejected, control=control))
    if digest.hexdigest() != previous["input_sha256"]:
        raise ValueError("Inputs differ from p0400")
    summary = {k: sum(row[k] for row in rows) for k in ("hits", "rejected", "control")}
    summary["affected"] = sum(bool(row["rejected"]) for row in rows)
    print(summary)
    result.write_text(json.dumps(dict(summary=summary, samples=rows), indent=2)
                      + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

