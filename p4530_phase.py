"""TRACE p4530. Single-transition intervention. Compare with p4510."""
from pathlib import Path
import hashlib,json,sys

def check(ok,where):
    if not ok:
        raise ValueError(where)

def analyze(root):
    digest=hashlib.sha256()
    transitions=0
    for kind in ('jump','fire','melee','guard'):
        for j in [2,3]:
            name=f'{kind}-{j}.txt'
            baseline=(root/name).read_bytes()
            raw=(root/('probe-'+name)).read_bytes()
            digest.update(baseline+raw)
            lines=raw.decode().splitlines()
            check(len(lines)==48,name)
            control=[list(map(int,s.split())) for s in baseline.splitlines()]
            for t in (-1,0,1):
                start=16*(t+1)
                data=[list(map(int,s.split())) for s in lines[start:start+10]]
                last=[list(map(int,s.split()[1:])) for s in lines[start+10:start+16]]
                k=0
                for i,row in enumerate(last):
                    frame,motion,pc,code,ammo=row
                    ref=control[6*(t+1)+i]
                    check(frame==t and motion==ref[2] and ammo==550,name)
                    if i==j:
                        check(pc==ref[4],name)
                        continue
                    check(pc==(11 if t>0 else 9) and code==(ref[8] if t>0 else 0),name)
                    for addr,orig in [(0x88550a0,ref[8]//100),(0x8846d14,int(ref[4]==11))]:
                        tick,who,site,before,after,us=data[k]
                        check((tick,who,site,before)==(t,i,addr,orig),name)
                        check(after==(0 if t==0 else before),name)
                        k+=1
                    if t==0:
                        transitions+=1
    return dict(observer_transitions=transitions,inputs=digest.hexdigest())

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'p4530_phase'
    dest.mkdir(exist_ok=True)
    data=analyze(Path(sys.argv[1]))
    payload=(json.dumps(data,indent=2)+'\n').encode()
    (dest/'report.json').write_bytes(payload)
    print(data,hashlib.sha256(payload).hexdigest())
