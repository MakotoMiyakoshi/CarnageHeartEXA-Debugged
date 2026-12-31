"""Compare the first live displacement per projectile in private paired trials."""
import argparse
import base64
from collections import Counter
import hashlib
import json
import math
from pathlib import Path
import struct

EXPECTED = {"c185": {16: 1}, "f8": {13: 8}, "f10": {14: 10},
            "f12": {15: 12}, "burst": {12: 4, 51: 16}, "f8low": {13: 8}}


def angle(v):
    return math.degrees(math.atan2(v[1], math.hypot(v[0], v[2])))


def check(condition, message):
    if not condition:
        raise ValueError(message)


def collect(path, mode, counts):
    raw = path.read_bytes()
    doc = json.loads(raw)
    check(doc["test"] is bool(mode), "Unexpected mode")
    shots = {}
    for row in doc["rows"]:
        buf = base64.b64decode(row["ram"], validate=True)
        check(len(buf) == 131072, "Incomplete window")
        for t in range(16, len(buf)-448, 16):
            if buf[t-8:t-4] != b"\x01\0\0\0" or buf[t+420:t+424] != bytes(4):
                continue
            kind, = struct.unpack_from("<I", buf, t+392)
            age, = struct.unpack_from("<f", buf, t+404)
            if kind not in counts or abs(age*30-1) > .00001:
                continue
            def vec(delta):
                return struct.unpack_from("<3f", buf, t+delta)
            p, q, axis, v = map(vec, (0, 16, 64, 160))
            delta = tuple(y-x for x, y in zip(p, q))
            check(abs(math.hypot(*axis)-1) < .0001, "Non-unit axis")
            check(math.dist(delta, [x/30 for x in v]) < .0001, "Motion mismatch")
            shots.setdefault((kind, t), (row["us"], axis, p, v, angle(delta)))
    check(Counter(k for k, t in shots) == counts, f"Incomplete births: {path.name}")
    return shots, hashlib.sha256(raw).hexdigest()


def measure(root, label, counts):
    a, sha = collect(root/f"{label}0.json", 0, counts)
    b, shb = collect(root/f"{label}1.json", 1, counts)
    check(a.keys() == b.keys(), "Slot mismatch")
    results = []
    for key, (time, axis, p, v, old) in a.items():
        when, direction, origin, speed, new = b[key]
        check(time == when and direction == axis, "Launch mismatch")
        check(key[0] == 51 or p == origin, "Primary origin mismatch")
        check(speed[1] == v[1], "Vertical velocity mismatch")
        high = axis[1]**2 > .75
        if not high:
            check(v == speed, "Unintended low-angle change")
        results.append(dict(kind=key[0], launch=angle(axis), original=old,
                            patched=new, selected=high, same_speed_vector=v == speed,
                            shifted_origin=p != origin, error=abs(new-angle(axis))))
    return dict(inputs=[sha, shb], observations=results)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("captures", type=Path)
    args = parser.parse_args()
    out = Path(__file__).resolve().parent.parent/"p1000_weapon_comparison"
    out.mkdir(exist_ok=True)
    result = out/"comparisons.json"
    result.unlink(missing_ok=True)
    report = {k: measure(args.captures, k, c) for k, c in EXPECTED.items()}
    result.write_text(json.dumps(report, indent=2)+"\n", encoding="utf-8")
    for name, data in report.items():
        for kind in EXPECTED[name]:
            rows = [x for x in data["observations"] if x["kind"] == kind]
            selected = [x for x in rows if x["selected"]]
            print(name, kind, len(rows), len(selected),
                  round(max(x["error"] for x in selected), 5),
                  round(max(x["error"] for x in rows), 5),
                  sum(x["shifted_origin"] for x in rows),
                  sum(x["error"] < abs(x["original"]-x["launch"]) for x in selected))

