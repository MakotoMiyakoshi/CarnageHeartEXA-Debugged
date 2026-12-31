"""Check paired initial flight in isolated PPSSPP debugger trials."""
from pathlib import Path
import math
import json
import sys


def elevation(v):
    return math.degrees(math.atan2(v[1], math.hypot(v[0], v[2])))


def measure(root, label):
    pairs = []
    for mode in range(2):
        doc = json.loads((root/f"{label}{mode}.json").read_text(encoding="utf-8-sig"))
        if doc["test"] != bool(mode):
            raise ValueError("Mode mismatch")
        rows = {}
        for item in doc["rows"]:
            step = round(item["age"]*30)
            if abs(item["age"]*30-step) > .0001:
                raise ValueError("Bad age")
            rows.setdefault(step, item)
        trajectory = [rows[i] for i in range(1,6)]
        for i, r in enumerate(trajectory):
            if i and math.dist(trajectory[i-1]["q"],r["p"]) > .0001:
                raise ValueError("Discontinuity")
            if math.dist([x+y/30 for x,y in zip(r["p"],r["v"])],r["q"]) > .0001:
                raise ValueError("Velocity disagrees with position")
        pairs.append(trajectory)
    a,b = pairs
    for field in ("us","p","axis"):
        if a[0][field] != b[0][field]:
            raise ValueError("Unpaired " + field)
    if label == "x76":
        reset = json.loads((root/"reset76.json").read_text(encoding="utf-8-sig"))
        if reset["test"] or [next(r for r in reset["rows"] if round(r["age"]*30)==i)
                             for i in range(1,6)] != a:
            raise ValueError("Baseline did not return")
    return dict(first_change=next((i for i,(x,y) in enumerate(zip(a,b),1)
                                  if any(x[k]!=y[k] for k in ("p","q","v"))),None),
                axis_deg=elevation(a[0]["axis"]),
                first_step_deg=[elevation([y-x for x,y in zip(r["p"],r["q"])]) for r in (a[0],b[0])],
                horizontal=[math.hypot(r["v"][0],r["v"][2]) for r in (a[0],b[0])],
                unchanged_vertical=all(x["v"][1]==y["v"][1] for x,y in zip(a,b)),
                unchanged_flight=all(x[k]==y[k] for x,y in zip(a,b) for k in ("p","q","v")))


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent/Path(__file__).stem
    out.mkdir(exist_ok=True)
    result = out/"summary.json"
    result.unlink(missing_ok=True)
    report = {label:measure(Path(sys.argv[1]),label) for label in sys.argv[2:]}
    result.write_text(json.dumps(report,indent=2)+"\n")
    print(report)

