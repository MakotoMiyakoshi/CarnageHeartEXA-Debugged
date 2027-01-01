"""Locate active JP unit/pose pairs in a private paused battle RAM window."""
from pathlib import Path
import struct
import sys
import json
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from p0400_audit_pose_bounds import inspect, BASE

def locate(data):
    def u(a):
        return struct.unpack_from("<I",data,a-BASE)[0]
    stop=BASE+len(data)
    pools=[a for a in range(0x94e0000,0x9500000,16) if u(a+4)==1280 and u(a+12)==a+16]
    if len(pools)!=1:
        raise ValueError("pool")
    units=[]
    for a in range(0x95a0000,stop-0xc000,16):
        z=a+0x98b0
        if not (0<u(a)<10000 and u(z)<32 and u(z+48)<32 and u(z+96)<32
                and len({u(z),u(z+48),u(z+96)})==3 and u(z+44)==0x3f800000 and u(z+92)==0x3f800000):
            continue
        for m in range(a+0xc000,min(a+0x100000,stop-0x1800),16):
            if u(m+60)!=0x3f800000 or u(m+252)!=0x3f800000 or u(m+444)!=0x3f800000:
                continue
            try:
                inspect(data,a,m)
            except (ValueError,OverflowError):
                continue
            units.append((a,m))
            break
    if not 1<=len(units)<=6:
        raise ValueError(f"detected {len(units)} units")
    return dict(pool=pools[0],units=units)

if __name__=="__main__":
    print(json.dumps(locate(bytes(0x94e0000-BASE)+Path(sys.argv[1]).read_bytes())))
