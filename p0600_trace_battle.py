import sys, gzip, struct, math, hashlib, json
from pathlib import Path
from collections import Counter
sys.dont_write_bytecode = True
import p0400_audit_pose_bounds as pose

BASE = pose.BASE
POOL = 0x94ECF00
RANGES = [(0x94e0000, 0x40000)] + [r for a, m in pose.PAIRS
                                    for r in [(a, 0xc000), (m, 0x1800)]]


def read(data, path):
    raw = gzip.decompress(path.read_bytes())
    if len(raw) != sum(n for _, n in RANGES):
        raise ValueError("Truncated record")
    pos = 0
    for start, n in RANGES:
        data[start-BASE:start-BASE+n] = raw[pos:pos+n]
        pos += n
    return raw


def snapshot(data):
    def u(a):
        return struct.unpack_from("<I", data, a-BASE)[0]

    def v(a):
        return struct.unpack_from("<3f", data, a-BASE)

    units = []
    for a, m in pose.PAIRS:
        boxes = {}
        for j in range(32):
            r = a + 0x98b0 + j*48
            k = u(r)
            if k == 0xffffffff:
                continue
            if k >= 32:
                raise ValueError("Different allocation")
            t = m + k*192
            axes = (v(t), v(t+16), v(t+32))
            x, y, z = v(r+16)
            center = tuple(o+x*i+y*h+z*l for o, i, h, l in zip(v(t+48), *axes))
            boxes[j] = (center, axes, v(r+32))
        units.append((u(a), u(a+0x1ae0), v(a+0xb164), v(a+0xb170), boxes, v(a+0xa0a0)))
    shots = {}
    for j in range(400):
        t = POOL + j*464
        if u(t-8) == 1 and u(t+28) == 0x3f800000 and u(t+0x1a4) < 6:
            shots[j] = (v(t), v(t+16), u(t+0x1a4),
                        struct.unpack_from("<IIIf", data, t+0xd0-BASE),
                        struct.unpack_from("<f", data, t+0x194-BASE)[0], v(t+0xc0))
    return units, shots


def slab(p, q, box):
    center, axes, sizes = box
    delta = [v-w for v, w in zip(p, center)]
    step = [v-w for v, w in zip(q, p)]
    enter, leave = 0., 1.
    for axis, width in zip(axes, sizes):
        a = sum(x*y for x, y in zip(delta, axis))
        b = sum(x*y for x, y in zip(step, axis))
        h = width/2
        if abs(b) < 1e-10:
            if abs(a) > h:
                return None
        else:
            left, right = (-h-a)/b, (h-a)/b
            enter, leave = max(enter, min(left, right)), min(leave, max(left, right))
            if enter > leave:
                return None
    return enter, leave


def intersect(p, q, unit):
    _, _, low, high, boxes, _ = unit
    gap = max(max(min(x, y)-h, l-max(x, y)) for x, y, l, h in zip(p, q, low, high))
    hits = [(seg[0], k, seg[1]) for k, box in boxes.items()
            if (seg := slab(p, q, box)) is not None]
    return gap, min(hits, default=None)


def trial(root, tag, limit):
    data = bytearray(0x1800000)
    digest = hashlib.sha256()
    stats = Counter()
    events, candidates, confirmed = [], [], []
    last = pending = None
    times = (root/f'{tag}-times.txt').read_text().splitlines()
    if not times or len(times) < limit:
        raise ValueError("Missing samples")
    for line in times[:limit]:
        i, now = map(int, line.split())
        digest.update(line.encode())
        digest.update(read(data, root/f'{tag}-{i}.gz'))
        if last is None:
            for pair in pose.PAIRS:
                pose.inspect(data, *pair)
        units, shots = snapshot(data)
        stats['samples'] += 1
        if last is not None:
            then, old, prior = last
            if not 33000 <= now-then <= 34000:
                stats['gaps'] += 1
                pending = None
            else:
                stats['steps'] += 1
                if pending:
                    for item in pending:
                        _, j, k, _, _ = item
                        if j in shots and math.dist(shots[j][0], prior[j][1]) < .0001 and shots[j][2] == prior[j][2] and units[k][0] == old[k][0]:
                            confirmed.append(item)
                pending = []
                for j, (p, q, owner, (kind, k, part, t), age, point) in shots.items():
                    if j not in prior or prior[j][2] != owner or math.dist(prior[j][1], p) > .0001 or math.dist(p, q) < .001:
                        continue
                    stats['segments'] += 1
                    if kind == 1 and k < 6 and 0 <= t <= 1:
                        stats['reported'] += 1
                        gap, hit = intersect(p, q, units[k])
                        if hit and hit[1] == part and abs(hit[0]-t) < .0001 and math.dist(point, [x+t*(y-x) for x, y in zip(p,q)]) < .001:
                            stats['matched'] += 1
                            events.append((i, k, old[k][0]-units[k][0], old[k][1], units[k][1], part))
                        continue
                    if kind or t < 1 or not math.isfinite(t):
                        continue
                    for target, unit in enumerate(units):
                        if owner == target or not unit[0] or old[target][0] != unit[0]:
                            continue
                        # Conservative prefilter using each OBB's circumscribed sphere.
                        if all(any(min(x,y) > o+r or max(x,y) < o-r
                                   for x,y,o in zip(p,q,center))
                               for center, _, size in unit[4].values()
                               for r in [math.hypot(*size)/2+.001]):
                            continue
                        stats['near'] += 1
                        gap, hit = intersect(p,q,unit)
                        if hit and hit[2]-hit[0] > .0001:
                            stats['unreported'] += 1
                            if gap > .001:
                                item = (i,j,target,hit[1],gap)
                                candidates.append(item)
                                pending.append(item)
        last = now, units, shots
    return dict(stats=dict(stats), events=events, candidates=candidates, confirmed=confirmed, digest=digest.hexdigest())

if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=Path)
    parser.add_argument("trials", nargs="+", help="tag:sample_count")
    args = parser.parse_args()
    out = Path(__file__).resolve().parent.parent / Path(__file__).stem
    out.mkdir(exist_ok=True)
    for spec in args.trials:
        tag, length = spec.split(":")
        if not tag.isalnum() or int(length) < 2:
            raise ValueError("Invalid trial")
        target = out / (tag + ".json")
        target.unlink(missing_ok=True)
        result = trial(args.root, tag, int(length))
        target.write_text(json.dumps(result, indent=2) + "\n")
        print(tag, result["stats"], len(result["confirmed"]))

