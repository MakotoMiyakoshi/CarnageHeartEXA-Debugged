"""TRACE endurance analysis. Read-only input from the isolated six-OKE fixture."""
import argparse
import gzip
from hashlib import sha256
import json
from pathlib import Path
import struct
import math


def verify(ok, reason):
    if not ok:
        raise ValueError(reason)


def analyze(root):
    meta = (root/"summary.json").read_bytes()
    h = sha256(meta)
    doc = json.loads(meta)
    verify((doc["id"],doc["revision"]) == ("ULJM05698","1.01"), "revision")
    start = prev = doc["begin"]
    slots, flags, owners = {}, [0,0], set()
    wraps = transitions = consecutive = peak = gaps = 0
    last_cursor = None
    active_times = []
    for i,record in enumerate(doc["records"]):
        verify(record["file"] == f"pool-{i:04}.gz", "order")
        now = record["us"]
        verify(now > prev, "clock")
        gaps = max(gaps, now-prev)
        prev = now
        buf = gzip.decompress((root/record["file"]).read_bytes())
        h.update(buf)
        count, cap, cursor, addr = struct.unpack_from("<4I",buf)
        verify(cap==1280 and addr==0x094ef3b0 and cursor<cap and
               len(buf)==16+464*cap, "pool layout")
        if last_cursor is not None and cursor < last_cursor:
            wraps += 1
        last_cursor = cursor
        active = 0
        for k in range(cap):
            t = 32 + 464*k
            def u(delta):
                return struct.unpack_from("<I",buf,t+delta)[0]
            verify(u(-8) in (0,1), "occupancy flag")
            if not u(-8):
                continue
            active += 1
            marker, owner = u(172), u(420)
            verify(marker in (0,1) and owner<6 and u(392)==13, "unknown record")
            verify(doc["test"] or not marker, "unexpected control marker")
            flags[marker] += 1
            owners.add(owner)
            for offset in (0,16,64,160):
                verify(all(math.isfinite(x) for x in struct.unpack_from("<3f",buf,t+offset)),
                       "nonfinite projectile")
            age, = struct.unpack_from("<f",buf,t+404)
            verify(0<=age<60, "age")
            key = (owner,buf[t+64:t+76])
            if k in slots:
                old_key, old_age, old_marker = slots[k]
                if key == old_key and age >= old_age:
                    consecutive += 1
                    verify(old_marker==marker, "marker changed mid-flight")
                elif old_marker and not marker:
                    transitions += 1
            slots[k] = (key,age,marker)
        verify(active == count, "inconsistent active count")
        peak = max(peak,count)
        if count:
            active_times.append((now-start)/1e6)
    return dict(input_sha256=h.hexdigest(),patched=doc["test"],released=doc["released"],
                seconds=(doc["ended"]-start)/1e6,samples=len(doc["records"]),
                max_gap_s=gaps/1e6,active_samples=len(active_times),
                last_active_s=max(active_times,default=None),peak=peak,owners=len(owners),
                slots_seen=len(slots),cursor_wraps=wraps,marker_samples=flags,
                same_projectile_checks=consecutive,marked_to_unmarked_observations=transitions)


if __name__=="__main__":
    args=argparse.ArgumentParser()
    args.add_argument("capture", type=Path)
    out=Path(__file__).resolve().parent.parent/"p1400_endurance"
    out.mkdir(exist_ok=True)
    result=out/"endurance.json"
    result.unlink(missing_ok=True)
    root=args.parse_args().capture
    report={tag:analyze(root/tag) for tag in ("allp","allc")}
    for tag,run in report.items():
        verify(run["patched"] == (tag=="allp"), "wrong arm")
        verify(run["released"] and 299 <= run["seconds"] <= 305 and
               run["last_active_s"] > 295, "did not reach the timer")
        verify(run["owners"] == 6 and run["slots_seen"] == 1280 and
               run["cursor_wraps"] > 0 and run["max_gap_s"] < 2, "coverage")
    verify(report["allp"]["marked_to_unmarked_observations"] > 0, "no mixed reuse")
    result.write_text(json.dumps(report,indent=2)+"\n")
    print(report)
