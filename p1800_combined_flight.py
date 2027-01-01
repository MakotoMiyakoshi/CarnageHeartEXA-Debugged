"""Compare paired air launches and envelopes, then replay the controlled miss."""
from pathlib import Path
from hashlib import sha256
import json
import sys
import math
sys.dont_write_bytecode=True
from tools.battle_samples import samples,corner_error,check,TOL,elevation
from p1600_aabb_trial import compare
from p1300_depression_trials import observe

def flight(root,tag,kind,archived):
    hashes=[sha256(),sha256()]
    runs=[samples(root,tag+str(j),h) for j,h in enumerate(hashes)]
    errors=[]
    legacy=[]
    launch=None
    times=[]
    for left,right in zip(*runs):
        now,units,shots,_,_=right
        check(now==left[0],"clock")
        times.append(now)
        for a,b in zip(left[1],units):
            check(a[:2]==b[:2] and a[4]==b[4],"pose")
            errors.append(corner_error(b))
            legacy.append(corner_error(a))
        if launch:
            continue
        for k,(owner,weapon,age,p,q,axis,v,mark) in shots.items():
            if owner or age<=0:
                continue
            check(weapon==kind and abs(age*30-1)<TOL,"first tick")
            ref=left[2][k]
            check(ref[:4]==shots[k][:4] and ref[5]==axis and ref[7]==0,"launch")
            old=elevation([y-x for x,y in zip(p,ref[4])])
            new=elevation([y-x for x,y in zip(p,q)])
            check(math.dist(q,[x+y/30 for x,y in zip(p,v)])<TOL,"movement")
            check(mark==int(kind==0) and (abs(new-elevation(axis))<abs(old-elevation(axis))
                  if mark else ref==shots[k]),"correction")
            digest,t,prior=observe(archived/(tag+"1.json"),1)
            check(prior[k]["velocity"]==v and prior[k]["p"]==p,"v0.2 parity")
            launch=dict(axis=elevation(axis),stock=old,both=new,reference=digest)
            break
    check(len(times)==15 and launch and max(errors)<TOL and max(legacy)>TOL,"coverage")
    return dict(launch=launch,poses=len(errors),max_error=max(errors),stock_max=max(legacy),
                sha256=[h.hexdigest() for h in hashes])

if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p1800_combined_flight"
    out.mkdir(exist_ok=True)
    dest=out/"paired.json"
    dest.unlink(missing_ok=True)
    root,old,archived=map(Path,sys.argv[1:])
    result={tag:flight(root,tag,kind,archived) for tag,kind in (("airap",0),("airbeam",3))}
    result["outside"]=compare(old,root,"outside",1.754865,20)
    dest.write_text(json.dumps(result,indent=2)+"\n")
    for tag in ("airap","airbeam"):
        print(tag,result[tag]["poses"],result[tag]["launch"]["both"])
