"""TRACE numerical validation of paired local PPSSPP captures, Python 3.9+."""
import argparse
import hashlib
import json
import math
import struct
from pathlib import Path


def require(condition, message):
    if not condition:
        raise ValueError(message)


def angle(v):
    return math.degrees(math.atan2(v[1], math.hypot(v[0], v[2])))


def unpack(row):
    values = struct.unpack("<12f", bytes.fromhex(row["bits"]))
    return values[:3], values[4:7], values[8:11]


def index(rows):
    result = {}
    for r in rows:
        n = round(r["age"] * 30)
        require(n > 0 and abs(r["age"] * 30 - n) < 0.001, "Invalid time")
        require(result.setdefault(n, r)["bits"] == r["bits"], "Ambiguous sample")
    return result


def load_pair(root, tag, length):
    records, hashes = [], []
    for m in (0, 1):
        raw = (root / f"{tag}{m}.json").read_bytes()
        doc = json.loads(raw)
        require(doc["test"] is bool(m), "Wrong comparison mode")
        hashes.append(hashlib.sha256(raw).hexdigest())
        samples = index(doc["rows"])
        require(set(samples) == set(range(1, length + 1)), "Missing or extra flight step")
        prev = None
        for n in range(1, length + 1):
            p, q, v = unpack(samples[n])
            require(prev is None or p == prev, "Discontinuous positions")
            require(math.dist([x + y/30 for x, y in zip(p, v)], q) < 0.0001,
                    "Velocity does not predict displacement")
            prev = q
        records.append(samples)
    a, b = records
    require(a[1]["us"] == b[1]["us"] and a[1]["axis"] == b[1]["axis"]
            and unpack(a[1])[0] == unpack(b[1])[0], "Unmatched launch")
    return a, b, hashes


def measure(root, tag, length):
    a, b, hashes = load_pair(root, tag, length)
    initial = angle(a[1]["axis"])
    elevations = []
    for record in (a, b):
        p, q, _ = unpack(record[1])
        elevations.append(angle([y-x for x, y in zip(p, q)]))
    same = all(a[n]["bits"] == b[n]["bits"] for n in a)
    require(all(unpack(a[n])[2][1] == unpack(b[n])[2][1] for n in a), "Vertical change")
    report = dict(sha256=hashes, steps=length, launch=initial, displacement=elevations,
                  bitwise_equal=same)
    if tag == "ap76long":
        require(abs(initial - 76) < 1 and initial-elevations[0] > 10
                and abs(initial-elevations[1]) < .05, "High AP correction failed")
    else:
        require(same, "Control changed")
    if tag == "normal":
        require(59 < initial <= 60, "Wrong normal shot")
        speeds = [math.hypot(unpack(a[n])[2][0], unpack(a[n])[2][2]) for n in a]
        require(speeds[0] > 140.5 and abs(speeds[3]-140) < .01, "Floor not exercised")
        controls = []
        for j in range(3):
            shots = []
            for r in (a, b):
                shots.append(index([r[n]["other"][j] for n in r if r[n]["other"][j]["active"] == 1]))
            x, y = shots
            require(x == y and len(x) >= 20 and set(x) == set(range(1, len(x)+1)),
                    "Secondary shot changed or incomplete")
            require(abs(angle(x[1]["axis"])) < 2, "Wrong secondary angle")
            controls.append(dict(angle=angle(x[1]["axis"]), steps=len(x)))
        report["near_horizontal"] = controls
    if tag == "bm76":
        require(abs(initial - 76) < 1 and abs(elevations[0]-initial) < .01, "Unexpected beam")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("captures", type=Path)
    args = parser.parse_args()
    out = Path(__file__).resolve().parent.parent / "p0900_validate_elevation"
    out.mkdir(exist_ok=True)
    target = out/"results.json"
    target.unlink(missing_ok=True)
    results = {name: measure(args.captures, name, count)
               for name, count in (("normal", 60), ("ap76long", 57), ("bm76", 18))}
    target.write_text(json.dumps(results, indent=2)+"\n", encoding="utf-8")

