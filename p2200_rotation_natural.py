"""Natural JP Select and Fire with concurrent walking. No RAM intervention."""
import json
import math
import struct
import sys
from hashlib import sha256
from pathlib import Path
sys.dont_write_bytecode = True
from tools.battle_samples import BASE, check, samples


def heading(x, z):
    return math.degrees(math.atan2(x, -z))


def measure(root, tag):
    h = sha256()
    window = []
    for now, units, shots, data, ranges in samples(root, tag, h):
        check(len(units) == 6, "fixture")
        base = ranges[3][0] - BASE
        lock, attack = struct.unpack_from("<ii", data, base + 0x9f74)
        if not window and (lock, attack) != (3, 4):
            continue
        check((lock, attack) == (3, 4), "target change")
        auto, turning, direction, half = struct.unpack_from("<IIff", data, base + 0xb118)
        check(auto == int(tag != "off"), "auto")
        if tag != "move":
            check(direction == half == 0, "unexpected cone")
        else:
            check(abs(half - math.pi) < 1e-5, "wide control")
        check(units[1][0] == 980, "damage")
        center, axes, _ = units[1][4][0]
        def bearing(j):
            v = units[j][4][0][0]
            return heading(v[0]-center[0], v[2]-center[2])
        window.append(dict(us=now, yaw=heading(axes[2][0], axes[2][2]),
                           lock=bearing(3), attack=bearing(4), turning=turning,
                           script=units[1][1], bullets=len(shots)))
        if len(window) == 5:
            break
    check(len(window) == 5 and window[-1]["us"]-window[0]["us"] == 400000, "time")
    check(abs(window[0]["lock"]) < 2 and 12 < window[0]["attack"] < 16, "geometry")
    return dict(prefix_sha256=h.hexdigest(), window=window)


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent / "p2200_rotation_natural"
    out.mkdir(exist_ok=True)
    dest = out / "natural.json"
    dest.unlink(missing_ok=True)
    report = {tag: measure(Path(sys.argv[1]), tag) for tag in ("zero","repeat","off","move")}
    check(report["zero"]["window"] == report["repeat"]["window"], "repeat")
    w = report["zero"]["window"]
    check(w[0]["turning"] and all(a["yaw"] < b["yaw"] for a,b in zip(w,w[1:])), "turn")
    check(abs(w[-1]["yaw"]-w[-1]["attack"]) < 1 and
          abs(w[-1]["yaw"]-w[-1]["lock"]) > 10, "diversion")
    for tag in ("off","move"):
        check(max(abs(r["yaw"]) for r in report[tag]["window"]) < 1, "control")
    dest.write_text(json.dumps(report, indent=2, allow_nan=False)+"\n")
    print({k: v["window"][-1]["yaw"] for k,v in report.items()})
