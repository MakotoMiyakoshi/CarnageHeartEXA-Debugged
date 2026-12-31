"""Measure reactions only at confirmed p0600 impact samples."""
from pathlib import Path
from collections import Counter
import hashlib
import json
import struct
import sys
sys.dont_write_bytecode = True
from p0600_trace_battle import BASE, pose, read


def main(root, tag):
    parent = Path(__file__).resolve().parent.parent
    source = json.loads((parent/"p0600_trace_battle"/(tag+".json")).read_text())
    count = source["stats"]["samples"]
    samples = {}
    data = bytearray(0x1800000)
    digest = hashlib.sha256()
    for line in (root/f"{tag}-times.txt").read_text().splitlines()[:count]:
        i, now = map(int, line.split())
        digest.update(line.encode())
        digest.update(read(data, root/f"{tag}-{i}.gz"))
        def state(a):
            def u(offset):
                return struct.unpack_from("<I", data, a+offset-BASE)[0]
            return (u(0), u(0x1ae0), u(0xb684),
                    struct.unpack_from("<f", data, a+0xa0a4-BASE)[0])
        samples[i] = now, [state(a) for a, _ in pose.PAIRS]
    if digest.hexdigest() != source["digest"]:
        raise ValueError("Capture digest mismatch")
    stats = Counter()
    events = []
    seen = set()
    for i, slot, damage, before, after, part in source["events"]:
        if (i,slot) in seen:
            continue
        seen.add((i,slot))
        hp, script, flag, y = samples[i][1][slot]
        assert script == after and samples[i-1][1][slot][0]-hp == damage
        prior = 0x57 <= before <= 0x5a
        current = 0x57 <= after <= 0x5a
        category = ("same_marker" if flag == 2 else "same_no_marker") if prior and after == before else (
            "switch" if prior and current else "enter" if current else "other")
        stats[category] += 1
        length = None
        trajectory = []
        if current:
            for n in range(20):
                if i+n not in samples or (n and not 33000 <= samples[i+n][0]-samples[i+n-1][0] <= 34000):
                    break
                _, sc, mark, height = samples[i+n][1][slot]
                if sc != after:
                    length = n
                    break
                trajectory.append((mark, height-y))
        events.append(dict(index=i, slot=slot, hp_delta=damage, before=before,
                           after=after, marker=flag, category=category,
                           remaining_steps=length, trajectory=trajectory))
    out = parent/Path(__file__).stem
    out.mkdir(exist_ok=True)
    (out/(tag+".json")).write_text(json.dumps(dict(stats=stats, events=events), indent=2)+"\n")
    print(tag, dict(stats), [(e["index"], e["remaining_steps"], e["hp_delta"])
                             for e in events if e["category"].startswith("same")])


if __name__ == "__main__":
    for trial in sys.argv[2:]:
        if not trial.isalnum():
            raise ValueError("Invalid tag")
        main(Path(sys.argv[1]), trial)

