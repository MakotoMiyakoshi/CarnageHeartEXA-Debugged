"""Measure Japanese F8 outline exclusions, with and without a controlled X shift."""
from collections import Counter
import gzip
from hashlib import sha256
import json
import math
from pathlib import Path
import struct
import sys
sys.dont_write_bytecode = True
import p0400_audit_pose_bounds as pose
from p0600_trace_battle import intersect

PAIRS = [(0x965f9f0, 0x96aee40),
         (0x96d8150, 0x97162c0),
         (0x97400b0, 0x977e300),
         (0x97a81b0, 0x97e6400),
         (0x9810270, 0x984e4c0),
         (0x9878370, 0x98b65c0)]
POOL = 0x094ed020
RANGES = [(POOL, 0x91010)] + [r for a,m in PAIRS for r in [(a,0xc000),(m,0x1800)]]
BASE = pose.BASE
TOL = .0001


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def frames(root, tag, n, digest):
    data = bytearray(0x1800000)
    times = (root/f"{tag}-times.txt").read_text().splitlines()
    check(len(times) == n, "capture length")
    for i, line in enumerate(times):
        index, now = map(int, line.split())
        check(i == index, "index")
        raw = gzip.decompress((root/f"{tag}-{i}.gz").read_bytes())
        digest.update(line.encode())
        digest.update(raw)
        pos = 0
        for addr, size in RANGES:
            data[addr-BASE:addr-BASE+size] = raw[pos:pos+size]
            pos += size
        check(len(raw) == pos, "layout")
        count, cap, cursor, start = struct.unpack_from("<4I", raw)
        check(cap==1280 and start==POOL+16 and cursor<cap, "pool moved")
        if not i:
            for pair in PAIRS:
                pose.inspect(data,*pair)
        yield i, now, data, snapshot(data)


def snapshot(data):
    def u(a):
        return struct.unpack_from("<I",data,a-BASE)[0]

    def vec(a):
        return struct.unpack_from("<3f",data,a-BASE)

    units = []
    for a,m in PAIRS:
        boxes = {}
        for j in range(32):
            addr = a+0x98b0+48*j
            bone = u(addr)
            if bone == 0xffffffff:
                continue
            check(bone<32, "invalid bone")
            t = m+192*bone
            axes = tuple(vec(t+16*k) for k in range(3))
            delta = vec(addr+16)
            c = tuple(o+sum(x*y for x,y in zip(row,delta))
                      for o,row in zip(vec(t+48),zip(*axes)))
            boxes[j] = c,axes,vec(addr+32)
        units.append((u(a),u(a+0x1ae0),vec(a+0xb164),vec(a+0xb170),boxes,None))
    shots = {}
    for k in range(1280):
        t = POOL+32+k*464
        if u(t-8)==1 and u(t+0x1c)==0x3f800000 and u(t+420)<6 and u(t+392)==13:
            shots[k] = (vec(t),vec(t+16),u(t+420),struct.unpack_from("<IIIf",data,t+208-BASE),
                        struct.unpack_from("<f",data,t+404-BASE)[0],vec(t+192),vec(t+160))
    return units,shots


def follows(a,b):
    return a and b and a[2]==b[2] and math.dist(a[1],b[0]) < TOL and abs(b[4]-a[4]-1/30)<TOL


def screen(root, tag, count):
    stats = Counter()
    h = sha256()
    before = None
    pending = []
    matches = []
    for i,now,data,(units,shots) in frames(root,tag,count,h):
        if before:
            last,prior = before
            for index,k,j in pending:
                if follows(prior[k],shots.get(k)) and now-last<34000:
                    matches.append([index,k,j])
            pending = []
            if 33000<=now-last<=34000:
                for k,s in shots.items():
                    if not follows(prior.get(k),s):
                        continue
                    stats["continuous_segments"] += 1
                    p,q,owner,(kind,target,part,fraction),age,point,v = s
                    if kind==1 and target<6:
                        stats["impacts"] += 1
                        _,hit = intersect(p,q,units[target])
                        if hit and part==hit[1] and abs(hit[0]-fraction)<TOL:
                            stats["matched"] += 1
                    if kind or fraction < 1:
                        continue
                    for j,unit in enumerate(units):
                        if j==owner or not unit[0]:
                            continue
                        # Coarse proximity screen only. No estimate of gameplay frequency.
                        if any(max(x,y)<l-3 or min(x,y)>r+3 for x,y,l,r in zip(p,q,unit[2],unit[3])):
                            continue
                        gap,hit = intersect(p,q,unit)
                        if hit and gap>.001 and hit[2]-hit[0]>.0001:
                            stats["candidates"] += 1
                            pending.append((i,k,j))
            else:
                stats["time_gaps"] += 1
        before = now,shots
    return dict(sha256=h.hexdigest(),stats=stats,continuations=matches)


def study(root):
    out = {}
    reference = {}
    for tag,dx,expected in (("h",0,16),("inside",1.714865,15),
                            ("outside",1.754865,None),("delayed",1.736865,16)):
        h = sha256()
        if dx:
            intervention=(root/f"{tag}-intervention.txt").read_text().split()
            check(intervention[0]=="15" and float(intervention[1])==dx,"shift log")
        observations = []
        events = []
        prev = None
        for i,now,data,(units,shots) in frames(root,tag,20 if dx else 285,h):
            if i < 14:
                continue
            if i > 18:
                break
            unit = units[4]
            shot = shots.get(7)
            if tag=="h":
                reference[i] = now,unit,shot
            clock,control,original = reference[i]
            check(now==clock, "clock mismatch")
            if i==14:
                check(unit==control and shot==original and shot[2]==0, "pre-state")
            if i==15:
                check(unit[2:5]==control[2:5], "pose mismatch")
                check(shot[0][1:]==original[0][1:] and shot[6]==original[6] and
                      abs(shot[0][0]-original[0][0]-dx)<TOL, "uncontrolled change")
            for k,s in shots.items():
                if s[3][:2]==(1,4):
                    events.append((i,k,s[3][2]))
            if not shot:
                check(expected and i>expected, "unexpected disappearance")
                continue
            p,q,owner,(kind,target,part,fraction),age,point,v = shot
            if i>15:
                check(follows(prev,shot), "flight continuity")
            prev = shot
            check(math.dist(q,[x+y/30 for x,y in zip(p,v)])<TOL,"integration")
            gap,hit = intersect(p,q,unit)
            check(pose.inspect(data,*PAIRS[4])[5]<TOL,"outline model")
            if dx and (i==15 or (i==16 and expected!=15)):
                check(hit and hit[1]==11 and hit[2]-hit[0]>.02,"no part crossing")
                check((gap<0)==(expected==i),"unexpected overlap")
                # Transform the midpoint independently to check strict interior.
                c,axes,width=unit[4][11]
                mid=[x+(y-x)*(hit[0]+hit[2])/2-z for x,y,z in zip(p,q,c)]
                margin=min(w/2-abs(sum(x*y for x,y in zip(mid,axis)))
                           for axis,w in zip(axes,width))
                check(margin>.0001, "grazing only")
            if expected==i:
                check(kind==1 and target==4 and hit and part==hit[1] and
                      abs(fraction-hit[0])<TOL, "hit discrepancy")
                check(math.dist(point,[x+fraction*(y-x) for x,y in zip(p,q)])<TOL,"hit point")
            else:
                check(kind==0, "unexpected impact")
            observations.append(dict(index=i, gap=gap, detailed=hit, hp=unit[0],
                                     script=unit[1], impact=fraction if kind==1 else None))
        out[tag]=dict(window_sha256=h.hexdigest(),dx=dx,observations=observations,
                      all_target_impacts=events)
    return out


if __name__=="__main__":
    root=Path(sys.argv[1])
    out=Path(__file__).resolve().parent.parent/"p1500_hit_boundary"
    out.mkdir(exist_ok=True)
    result=out/"study.json"
    result.unlink(missing_ok=True)
    controlled=study(root)
    regular={tag:screen(root,tag,n) for tag,n in (("h",285),("j",480))}
    print(regular)
    result.write_text(json.dumps(dict(regular=regular,controlled=controlled),indent=2)+"\n")
