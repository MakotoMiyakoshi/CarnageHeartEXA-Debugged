"""First displacement checks for paired armament and depression trials."""
import argparse
import base64
from hashlib import sha256
import json
import math
from pathlib import Path
import struct


def check(test, message):
    if not test:
        raise ValueError(message)


def elevation(v):
    return math.degrees(math.atan2(v[1], math.hypot(v[0], v[2])))


def observe(path, mode):
    raw = path.read_bytes()
    doc = json.loads(raw)
    check(doc["test"] == bool(mode) and not doc.get("stale") and
          not doc.get("recycle"), "unexpected mode")
    for row in doc["rows"]:
        data = base64.b64decode(row["ram"], validate=True)
        check(len(data) == 131072, "short memory window")
        def u(i):
            return struct.unpack_from("<I", data, i)[0]
        def vec(i):
            return struct.unpack_from("<3f", data, i)
        pools = [i for i in range(0, len(data)-480, 16)
                 if u(i+4) == 1280 and u(i+12) == 0x94e0010+i]
        check(len(pools) == 1, "unknown projectile pool")
        group = {}
        for k,t in enumerate(range(pools[0]+32,len(data)-448,464)):
            if u(t-8) != 1 or u(t+420) != 0:
                continue
            age = struct.unpack_from("<f", data, t+404)[0]
            if age == 0:
                continue
            check(abs(30*age-1) < .0001, "missed birth")
            p, q, axis, v = (vec(t+j) for j in (0,16,64,160))
            d = tuple(y-x for x,y in zip(p,q))
            check(abs(math.hypot(*axis)-1) < .0001, "invalid axis")
            check(math.dist(d,[x/30 for x in v]) < .0001, "position/velocity mismatch")
            group[k] = dict(kind=u(t+392), p=p, axis=axis, velocity=v,
                            direction=elevation(d), mark=u(t+172))
        if group:
            return sha256(raw).hexdigest(), row["us"], group
    raise ValueError(f"No launch in {path.name}")


def compare(root, tag, kind, count, steep):
    h,t,a = observe(root/(tag+"0.json"), 0)
    g,s,b = observe(root/(tag+"1.json"), 1)
    check(a.keys() == b.keys() and len(a) == count, "volley mismatch")
    check(t == s, f"birth clock mismatch {s-t}")
    shots = []
    for k,x in a.items():
        y = b[k]
        check(x["kind"] == y["kind"] == kind, "wrong weapon")
        check(x["p"] == y["p"] and x["axis"] == y["axis"], "different launch")
        axis = elevation(x["axis"])
        if steep:
            check(axis < -60, "not steep enough")
        old, new = x["direction"], y["direction"]
        changed = x["velocity"] != y["velocity"]
        check(x["mark"] == 0 and y["mark"] == int(changed), "inconsistent marker")
        check(x["velocity"][1] == y["velocity"][1], "vertical velocity changed")
        if changed:
            check(abs(new-axis) < abs(old-axis), "error increased")
        shots.append(dict(launch=axis, baseline=old, patched=new, selected=changed))
    return dict(sha256=[h,g], kind=kind, shots=shots)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("captures",type=Path)
    args = parser.parse_args()
    out = Path(__file__).resolve().parent.parent / "p1300_depression_trials"
    out.mkdir(exist_ok=True)
    target = out / "trials.json"
    target.unlink(missing_ok=True)
    report = {}
    cases = [("airap",0),("airu",1),("airn",2),("airbeam",3),("airplasma",4),
             ("airga",5),("airfg",6),("airbs",7),("airm4",8),("airm6",9),
             ("particle",10),("corpuscle",11),("c215",17)]
    for tag,kind in cases:
        report[tag] = compare(args.captures,tag,kind,1,kind < 10)
        shot = report[tag]["shots"][0]
        check(shot["selected"] == (kind not in (3,4,5)), "unexpected correction")
        check(abs(shot["patched"]-shot["launch"]) < .1, "residual over tolerance")
        if kind >= 10:
            check(shot["launch"] > 70, "not a positive high-angle trial")
        print(tag, *(round(shot[key],4) for key in ("launch","baseline","patched")))
    target.write_text(json.dumps(report, indent=2)+"\n", encoding="utf-8")
