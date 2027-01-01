"""Private dynamic battle captures for JP compatibility experiments."""
from pathlib import Path
import gzip
import json
import struct
import math
import sys
from hashlib import sha256
sys.dont_write_bytecode=True
from p1500_hit_boundary import check,BASE,TOL,pose
from p1600_aabb_trial import corner_error
from p1300_depression_trials import elevation

def samples(root,tag,digest):
    ranges=json.loads((root/f"{tag}-ranges.json").read_text())
    times=(root/f"{tag}-times.txt").read_text().splitlines()
    digest.update(json.dumps(ranges).encode())
    data=bytearray(0x1800000)
    def u(a):
        return struct.unpack_from("<I",data,a-BASE)[0]
    def vec(a):
        return struct.unpack_from("<3f",data,a-BASE)
    for i,line in enumerate(times):
        raw=gzip.decompress((root/f"{tag}-{i}.gz").read_bytes())
        digest.update(line.encode())
        digest.update(raw)
        pos=0
        for a,n in ranges:
            check(BASE<=a<=BASE+len(data)-n and pos+n<=len(raw),"range")
            data[a-BASE:a-BASE+n]=raw[pos:pos+n]
            pos+=n
        index,now=map(int,line.split())
        check(pos==len(raw) and index==i,"layout")
        units=[]
        for (a,n),(m,k) in zip(ranges[1::2],ranges[2::2]):
            check((n,k)==(0xc000,0x1800),"unit block")
            boxes={}
            for j in range(32):
                z=a+0x98b0+j*48
                bone=u(z)
                if bone==0xffffffff:
                    continue
                check(bone<32,"bone")
                t=m+192*bone
                axes=tuple(vec(t+16*l) for l in range(3))
                center=tuple(x+sum(y*v for y,v in zip(row,vec(z+16)))
                             for x,row in zip(vec(t+48),zip(*axes)))
                boxes[j]=center,axes,vec(z+32)
            units.append((u(a),u(a+0x1ae0),vec(a+0xb164),vec(a+0xb170),boxes))
        pool=ranges[0][0]
        check(u(pool+4)==1280 and u(pool+12)==pool+16,"pool")
        shots={}
        for j in range(1280):
            t=pool+32+j*464
            if u(t-8)==1:
                age=struct.unpack_from("<f",data,t+404-BASE)[0]
                shots[j]=(u(t+420),u(t+392),age,vec(t),vec(t+16),vec(t+64),vec(t+160),u(t+172))
        yield now,units,shots,data,ranges
