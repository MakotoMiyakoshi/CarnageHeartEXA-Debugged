"""Compare matched flight records for the v0.2 prototype."""
import base64
import json
import math
from pathlib import Path
import struct
import sys

root = Path(sys.argv[1])
out = Path(__file__).resolve().parent.parent/"p1100_velocity_gate"
out.mkdir(exist_ok=True)
target = out/"summary.json"
target.unlink(missing_ok=True)


def rows(name):
    return json.loads((root/name).read_text())["rows"]


def frames(name):
    for r in rows(name):
        yield base64.b64decode(r["ram"])


def record(buf, t):
    return buf[t:t+32]+buf[t+160:t+176]


normal = {round(r["age"]*30): bytes.fromhex(r["bits"]) for r in rows("gate/normal0.json")}
seen = set()
for buf in frames("v02/normal1.json"):
    age = round(struct.unpack_from("<f", buf, 0xd094)[0]*30)
    if age in normal:
        if record(buf, 0xcf00) != normal[age]:
            raise ValueError(f"Normal shot mismatch {age}")
        seen.add(age)
if len(seen) != 60:
    raise ValueError(len(seen))


def pellets(path):
    result = {}
    for buf in frames(path):
        for t in range(16, len(buf)-448, 16):
            if struct.unpack_from("<I", buf, t+392)[0] != 13 or buf[t-8] != 1:
                continue
            if abs(struct.unpack_from("<f", buf, t+404)[0]*30-1) > .0001:
                continue
            def elevation(offset):
                x,y,z = struct.unpack_from("<3f", buf, t+offset)
                return math.degrees(math.atan2(y,math.hypot(x,z)))
            result[t] = (elevation(64), elevation(160))
    return result


a = pellets("weapons/f8low0.json")
b = pellets("v02/f8low1.json")
if len(a) != 8 or a.keys() != b.keys() or any(a[k][0]!=b[k][0] for k in a):
    raise ValueError("Mismatch")
report = dict(normal_matches=len(seen), pellets=len(b),
              max_error=max(abs(x-y) for x,y in b.values()))
target.write_text(json.dumps(report))
print(report)

