"""TRACE paired flight and slot reuse checks for the offline JP patch."""
from collections import Counter, defaultdict
import argparse
import base64
import hashlib
import json
import math
from pathlib import Path
import struct

# Label, expected row, first volley size and sampled window length.
CASES = [
    ("normal", 0, 1, 100), ("high", 0, 1, 98), ("beam", 3, 1, 46),
    ("f8low", 13, 8, 40), ("f8", 13, 8, 40), ("f10", 14, 10, 40),
    ("f12", 15, 12, 40), ("c185", 16, 1, 40), ("burst", 12, 1, 110),
    ("reuse", 13, 8, 152), ("stale", 0, 1, 100),
]


def check(ok, why):
    if not ok:
        raise ValueError(why)


def angle(vector):
    x, y, z = vector
    return math.degrees(math.atan2(y, math.hypot(x, z)))


def decode(data):
    buf = base64.b64decode(data, validate=True)
    check(len(buf) == 131072, "bad window")
    def u(i):
        return struct.unpack_from("<I", buf, i)[0]
    def vec(i):
        return struct.unpack_from("<3f", buf, i)
    pools = [p for p in (0xcee0, 0xf2e0)
             if u(p+4) == 1280 and u(p+12) == 0x94e0010+p]
    check(len(pools) == 1, "unknown pool allocation")
    active = {}
    for k, t in enumerate(range(pools[0]+32, len(buf)-448, 464)):
        if u(t-8) != 1:
            continue
        age = struct.unpack_from("<f", buf, t+404)[0]*30
        check(abs(age-round(age)) < .001, "unexpected battle step")
        active[k] = dict(age=round(age), owner=u(t+420), kind=u(t+392),
                         marker=u(t+172), axis=vec(t+64), p=vec(t), q=vec(t+16),
                         velocity=vec(t+160), bits=buf[t:t+32]+buf[t+160:t+172])
    return active


def trial(root, label, kind, volley, length):
    docs, digests = [], []
    for mode in (0, 1):
        prefix = "normal" if label == "stale" and not mode else label
        raw = (root / f"{prefix}{mode}.json").read_bytes()
        digests.append(hashlib.sha256(raw).hexdigest())
        doc = json.loads(raw)
        check(doc["test"] == bool(mode) and doc["recycle"] == (label == "reuse"),
              "wrong capture options")
        check(doc.get("stale", False) == (label == "stale" and mode == 1), "stale fixture")
        check(len(doc["rows"]) == length, "short capture")
        docs.append(doc["rows"])
    # A new generation requires age reset or a confirmed inactive interval.
    seen, history = {}, defaultdict(list)
    first = {}
    previous = {}
    times = []
    frames = ([], [])
    for i, (left, right) in enumerate(zip(*docs)):
        check(left["us"] == right["us"], f"time mismatch {i}")
        times.append(left["us"])
        a, b = decode(left["ram"]), decode(right["ram"])
        frames[0].append(a)
        frames[1].append(b)
        for k, v in b.items():
            if v["age"] == 1 and (k not in previous or previous[k]["age"] != 1):
                seen[k] = i
                history[k].append(i)
                first[i, k] = (a.get(k), v)
            if k in seen and k in previous and v["age"] >= previous[k]["age"] > 0:
                check(v["marker"] == previous[k]["marker"], f"marker changed {i} {k}")
        previous = b
    check(all(0 < y-x < 34000 for x,y in zip(times,times[1:])), "sampling gap")
    initial = min(i for (i,k),(_,v) in first.items() if v["owner"] == 0)
    if label == "stale":
        for row in docs[1][:initial]:
            buf = base64.b64decode(row["ram"])
            check(struct.unpack_from("<I",buf,0xcef8)[0] == 0 and
                  struct.unpack_from("<I",buf,0xcfac)[0] == 1, "missing stale marker")
        check(initial > 0 and frames[1][initial][0]["marker"] == 0, "stale leak")
    chosen = {(i,k): pair for (i,k),pair in first.items()
              if pair[1]["owner"] == 0 and (i == initial or label == "burst")}
    check(sum(i == initial and v["kind"] == kind for (i,k),(_,v) in chosen.items()) == volley,
          "unexpected first volley")
    if label == "burst":
        check(Counter(v["kind"] for _,v in chosen.values()) == {12: 4, 51: 16},
              "fragment count")
    reuse = Counter()
    resets = []
    if label == "reuse":
        for k, indices in history.items():
            for old, new in zip(indices, indices[1:]):
                prev = first[old,k][1]
                curr = first[new,k][1]
                baseline = first[new,k][0]
                check(baseline and baseline["marker"] == 0 and baseline["age"] == 1
                      and all(curr[key] == baseline[key] for key in ("axis","owner","kind","p")),
                      "unpaired recycled shot")
                check((baseline["velocity"] != curr["velocity"]) == bool(curr["marker"]),
                      "wrong decision on reuse")
                reuse[f'{prev["marker"]}->{curr["marker"]}'] += 1
                if prev["marker"] == 1 and curr["marker"] == 0:
                    raw = base64.b64decode(docs[1][new-1]["ram"])
                    check(struct.unpack_from("<I", raw, 0xcfac+464*k)[0] == 1, "lost old marker")
                    before = frames[1][new-1]
                    check(k not in before, "release not observed")
                    resets.append((new,k))
                    chosen[new,k] = first[new,k]
        check(resets, "no marked-to-ordinary reuse")
    entries = []
    for (start, k), (x,y) in sorted(chosen.items()):
        check(x and x["age"] == 1 and x["owner"] == y["owner"]
              and x["kind"] == y["kind"] and x["axis"] == y["axis"], "unpaired birth")
        check(x["marker"] == 0 and y["marker"] in (0,1), "marker encoding")
        same_origin = x["p"] == y["p"]
        check(same_origin or y["kind"] == 51, "unexpected origin change")
        axis = angle(x["axis"])
        angles = []
        for shot in (x,y):
            delta = tuple(b-a for a,b in zip(shot["p"], shot["q"]))
            check(math.dist(delta, [v/30 for v in shot["velocity"]]) < .0001, "motion")
            angles.append(angle(delta))
        changed = x["velocity"] != y["velocity"]
        check(changed == bool(y["marker"]), "selection mismatch")
        check(x["velocity"][1] == y["velocity"][1], "vertical change")
        if changed:
            check(abs(axis-angles[1]) < .05 and abs(axis-angles[1]) < abs(axis-angles[0]),
                  "ineffective correction")
        steps = set()
        for r in range(start, length):
            old, new = [decoded[r].get(k) for decoded in frames]
            if not old or not new or old["age"] < max(steps, default=0):
                break
            check(old["age"] == new["age"], "trajectory age mismatch")
            steps.add(new["age"])
            check(old["velocity"][1] == new["velocity"][1], "vertical drift")
            if not changed and same_origin:
                check(old["bits"] == new["bits"], "ordinary trajectory changed")
        check(steps == set(range(1,len(steps)+1)), "missing age")
        entries.append(dict(index=start, slot=k, type=y["kind"], selected=changed,
                            launch=axis, original=angles[0], patched=angles[1],
                            common_steps=len(steps), same_origin=same_origin))
    if label in ("beam", "normal", "stale"):
        check(not entries[0]["selected"] and entries[0]["common_steps"] >=
              (18 if label == "beam" else 60), "control too short")
    if label in ("normal", "stale"):
        speed = lambda v: math.hypot(v[0], v[2])
        trajectory = {frame[0]["age"]:speed(frame[0]["velocity"])
                      for frame in frames[1] if 0 in frame and frame[0]["age"] > 0}
        check(trajectory[1] > 140.5 and abs(trajectory[4]-140) < .01, "floor not exercised")
    if label == "reuse":
        check(all(e["common_steps"] >= 20 for e in entries if (e["index"],e["slot"]) in resets),
              "short reuse control")
    if label == "f8low":
        check(any(e["selected"] and e["launch"] < 59 and abs(e["launch"]-e["original"]) > .6
                  for e in entries), "v0.1 residual not exercised")
    return dict(input_sha256=digests, reuse=dict(reuse), shots=entries)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path)
    args = parser.parse_args()
    out = Path(__file__).resolve().parent.parent/"p1200_validate_v02"
    out.mkdir(exist_ok=True)
    result = out/"validation.json"
    result.unlink(missing_ok=True)
    report = {}
    for case in CASES:
        label = case[0]
        report[label] = trial(args.root, *case)
        shots = report[label]["shots"]
        print(label, len(shots), sum(x["selected"] for x in shots),
              min(x["common_steps"] for x in shots), report[label]["reuse"])
    # Keep a provenance record for mismatched-clock acquisitions when supplied.
    rejected = args.root/"excluded"
    if rejected.exists():
        failed = [(rejected/f"f12{i}.json").read_bytes() for i in (0,1)]
        us = [json.loads(raw)["rows"][0]["us"] for raw in failed]
        check(us[0] != us[1], "unexpected exclusion")
        report["f12"]["rejected_sha256"] = [hashlib.sha256(raw).hexdigest() for raw in failed]
        report["f12"]["rejected_start_delta_us"] = us[1]-us[0]
    result.write_text(json.dumps(report, indent=2)+"\n", encoding="utf-8")
