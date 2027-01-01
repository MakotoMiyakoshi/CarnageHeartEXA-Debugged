"""Paired JP AABB intervention. Private captures only. Python 3.9+."""
from hashlib import sha256
from itertools import product
import json
from pathlib import Path
import sys
sys.dont_write_bytecode = True
from p1500_hit_boundary import follows, frames, check, intersect, TOL


def corner_error(unit):
    vertices = []
    for center, axes, widths in unit[4].values():
        for signs in product((-.5, .5), repeat=3):
            vertices.append(tuple(c + sum(s*w*x for s,w,x in zip(signs,widths,row))
                                  for c,row in zip(center,zip(*axes))))
    check(bool(vertices), "empty pose")
    faces = [op(row) for op in (min,max) for row in zip(*vertices)]
    return max(abs(a-b) for a,b in zip(faces,unit[2]+unit[3]))


def compare(old, new, tag, dx, n):
    last = None
    matched = 0
    hashes = [sha256(),sha256()]
    streams = [frames(root,tag,n,h) for root,h in zip((old,new),hashes)]
    events = [[],[]]
    max_error = 0
    poses = changed = 0
    detail = {}
    differences = []
    incomplete = []
    previous = previous_old = None
    if dx:
        for root in old,new:
            trigger,offset = (root/f"{tag}-intervention.txt").read_text().split()
            check(int(trigger)==15 and float(offset)==dx,"trigger")
    for left,right in zip(*streams):
        i,now,_,(units,shots) = right
        check(left[:2]==(i,now),"clock mismatch "+str((tag,i,left[1],now)))
        prior,original = left[3]
        for j,(a,b) in enumerate(zip(prior,units)):
            err = corner_error(b)
            if err<TOL:
                max_error=max(err,max_error)
            else:
                check(not dx and 0<i<n-1 and not any(t==i-1 and slot==j for t,slot,*_ in incomplete),
                      "persistent or boundary error")
                if (b[2:4]==previous[j][2:4] and a[2:4]==previous_old[j][2:4]
                        and corner_error(previous[j])<TOL):
                    reason="previous bounds"
                else:
                    prefixes=[m for m in range(1,len(b[4]))
                              if corner_error(b[:4]+(dict(list(b[4].items())[:m]),))<TOL]
                    check(prefixes and previous[j][4]==b[4],"unexplained bounds")
                    reason=f"prefix {prefixes}"
                incomplete.append([i,j,reason,err])
            poses+=1
            changed+=int(a[2:4]!=b[2:4])
            if not dx or i<15:
                check(a[:2]==b[:2] and a[4]==b[4],"HP, motion or pose")
        if not dx or i<15:
            check(original.keys()==shots.keys(),"slot mismatch")
            if original!=shots:
                check(not dx and i<n-1 and (not differences or differences[-1][0]<i-1),"persistent divergence")
                slots=[]
                for j,a in original.items():
                    b=shots[j]
                    if a==b:
                        continue
                    fields=[k for k in range(len(a)) if a[k]!=b[k]]
                    check(a[3][0]==0 and ((fields==[4] and abs(a[4]-b[4]-1/30)<TOL)
                          or (fields==[0,1,6] and b[1]==a[0])),"unexplained projectile change")
                    slots.append([j,fields])
                differences.append([i,slots])
        previous,previous_old=units,prior
        for k,source in enumerate((original,shots)):
            for slot,s in source.items():
                kind,target,part,t=s[3]
                if kind==1 and target<6:
                    events[k].append([i,slot,target,part,t])
                    if k and not dx and last and 33000<=now-last[0]<=34000 and follows(last[1].get(slot),s):
                        matched+=1
                        _,hit=intersect(*s[:2],units[target])
                        check(hit and hit[1]==part and abs(hit[0]-t)<TOL,"ordinary hit")
        last=now,shots
        if dx and i==15:
            a,b=original[7],shots[7]
            check(a[:3]==b[:3] and a[6]==b[6] and prior[4][4]==units[4][4],"trajectory/pose")
            gap,hit=intersect(*b[:2],units[4])
            oldgap,ref=intersect(*a[:2],prior[4])
            check(hit==ref and hit[1]==11 and gap<0 and (oldgap>0)==(tag!="inside"),"geometry")
            t=b[3][3]
            check(b[3][:3]==(1,4,11) and abs(hit[0]-t)<TOL,"contact")
            check(max(abs(x+t*(y-x)-z) for x,y,z in zip(*b[:2],b[5]))<TOL,"point")
            detail=dict(old_gap=oldgap,new_gap=gap,entry=hit[0],observed=t)
    if dx:
        selected=[[e for e in es if e[1]==7] for es in events]
        expected={"outside":[],"inside":[15],"delayed":[16]}[tag]
        check([e[0] for e in selected[0]]==expected and len(selected[1])==1,"event history")
        if tag=="inside":
            check(selected[0]==selected[1],"inside control")
        detail["pellet7"]=selected
    else:
        detail["continuous_hits"]=matched
        check(matched and events[0]==events[1] and events[0],"ordinary control")
    return dict(transient_differences=differences,dx=dx,frames=n,poses=poses,changed=changed,incomplete=incomplete,max_complete_error=max_error,
                sha256=[h.hexdigest() for h in hashes],impact_counts=list(map(len,events)),**detail)


if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p1600_aabb_trial"
    out.mkdir(exist_ok=True)
    result=out/"paired.json"
    result.unlink(missing_ok=True)
    pairs={tag:compare(Path(sys.argv[1]),Path(sys.argv[2]),tag,dx,20 if dx else 285)
           for tag,dx in (("inside",1.714865),("outside",1.754865),("delayed",1.736865),("h",0))}
    result.write_text(json.dumps(pairs,indent=2,allow_nan=False)+"\n")
