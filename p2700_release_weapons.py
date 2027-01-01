"""RC1 launch regression versus the stock and archived elevation-only arms."""
from pathlib import Path
from hashlib import sha256
import math
import sys
import json
sys.dont_write_bytecode=True
from tools.battle_samples import samples,corner_error,check,TOL
from p1300_depression_trials import observe,elevation

CASES=dict(zip("airap airu airn airbeam airplasma airga airfg airbs airm4 airm6 particle corpuscle c215".split(),
               [*range(12),17]))


def trial(root,old,tag,kind):
    a,t0,stock=observe(old/(tag+"0.json"),0)
    b,t1,ref=observe(old/(tag+"1.json"),1)
    h=sha256()
    errors=[]
    launch=None
    for i,(now,v,shots,_,_) in enumerate(samples(root,tag,h)):
        check(len(v)==6,"six bodies")
        for j,u in enumerate(v):
            if tag in ("airfg","airbs") and i==12 and j==5:
                partial_us=now
                partial_error=corner_error(u)
                prefix=u[:4]+(dict(list(u[4].items())[:10]),)
                check(partial_error>TOL and corner_error(prefix)<TOL,"unexpected partial union")
            else:
                errors.append(corner_error(u))
        if launch is not None:
            continue
        volley={k:r for k,r in shots.items() if r[0]==0 and r[2]>0}
        if not volley:
            continue
        check(now==t0==t1 and stock.keys()==ref.keys()==volley.keys() and len(volley)==1,"time/slots")
        k,s=next(iter(volley.items()))
        _,weapon,age,p,q,axis,vel,mark=s
        x,y=stock[k],ref[k]
        check(weapon==x["kind"]==y["kind"]==kind and abs(30*age-1)<TOL,"row/age")
        check(p==x["p"]==y["p"] and axis==x["axis"]==y["axis"],"launch")
        check(vel==y["velocity"] and mark==y["mark"] and vel[1]==x["velocity"][1],"velocity")
        delta=[v-u for u,v in zip(p,q)]
        check(math.dist(delta,[z/30 for z in vel])<TOL,"integration")
        angle=elevation(delta)
        residual=abs(angle-elevation(axis))
        check(angle==y["direction"] and residual<0.1,"first step")
        if kind in (3,4,5):
            check(not mark and vel==x["velocity"],"beam")
        else:
            check(mark==1 and residual<abs(x["direction"]-elevation(axis)),"correction")
        launch=dict(row=kind,axis=elevation(axis),stock=x["direction"],rc1=angle,error=residual)
    check(i==14 and launch,"coverage")
    check(max(errors)<TOL,"envelope")
    if tag in ("airfg","airbs"):
        launch.update(partial_us=partial_us,partial_error=partial_error)
    return dict(hashes=[a,b,h.hexdigest()],poses=len(errors),max_face_error=max(errors),**launch)


if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p2700_release_weapons"
    out.mkdir(exist_ok=True)
    dest=out/"launches.json"
    dest.unlink(missing_ok=True)
    root,old,retry=map(Path,sys.argv[1:])
    results={}
    for tag,kind in CASES.items():
        try:
            if tag=="airplasma":
                raw=list((i,t) for i,(t,*_) in enumerate(samples(root,tag,sha256())))
                results[tag]=trial(retry,old,tag,kind)
                results[tag]["excluded_initial_offset_us"]=raw[13][1]-observe(old/(tag+"1.json"),1)[1]
            elif tag in ("airfg","airbs"):
                results[tag]=trial(root,old,tag,kind)
                h=sha256()
                for i,(t,v,x,_,_) in enumerate(samples(retry,tag,h)):
                    if i==12:
                        check(t==results[tag]["partial_us"]+6000,"follow-up timing")
                        check(max(map(corner_error,v))<TOL,"incomplete resample")
                        results[tag]["followup_max"]=max(map(corner_error,v))
                check(i==14 and "followup_max" in results[tag],"missing follow-up")
                results[tag]["followup_hash"]=h.hexdigest()
            else:
                results[tag]=trial(root,old,tag,kind)
        except Exception as exc:
            raise ValueError(tag) from exc
    dest.write_text(json.dumps(results,indent=2,allow_nan=False)+"\n")
    print(len(results),sum(r["poses"] for r in results.values()),
          max(r["max_face_error"] for r in results.values()),max(r["error"] for r in results.values()))
