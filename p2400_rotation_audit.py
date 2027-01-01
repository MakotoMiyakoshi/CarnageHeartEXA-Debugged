"""JP rotation candidate audit. Preserve observations of rejected prototype."""
from pathlib import Path
import json
import math
import sys
sys.dont_write_bytecode=True
from p2300_rotation_fix import load, summarize, check, heading


def bearings(row,j):
    t,v,x,ids,auto=row
    p,axes,_=v[j][4][0]
    def target(k):
        check(k>=0,"missing target")
        q=v[k][4][0][0]
        return heading(q[0]-p[0],q[2]-p[2])
    return [heading(axes[2][0],axes[2][2]),*map(target,ids[j])]


def error(angles):
    return abs(math.remainder(angles[0]-angles[1],360))


def trial(a,b,c,d):
    report={}
    for key,root,ref,n in (("off",a,"off",24),("wide",a,"move",20),
                           ("melee",b,"early0",27),("again",d,"both",20)):
        h,x=load(root,ref,n)
        g,y=load(d,key,n)
        check(x==y,key)
        report[key]=dict(equal=n,hashes=[h,g])
    for prefix in ("","finite"):
        h,x=load(c if prefix else a,prefix+"stock" if prefix else "zero",20)
        stock=summarize(x)
        report[prefix+"stock"]=dict(hash=h,**stock)
        for variant in ("both","cone","heading"):
            k=prefix+variant
            g,y=load(c if variant=="cone" else d,k,20)
            check([r[0] for r in x]==[r[0] for r in y],"clock")
            changes=[[i,j] for i,(l,r) in enumerate(zip(x,y))
                     for j,(s,t) in enumerate(zip(l[3],r[3])) if s!=t]
            summary=summarize(y)
            end=stock["start"]+4
            check(summary["start"]==stock["start"],"selection time")
            comparison=[bearings(rows[end],1) for rows in (x,y)]
            if variant=="both":
                check(error(comparison[0])>10 and error(comparison[1])<2,"lock tracking")
                check(all(j!=1 or i>end for i,j in changes),"measured shooter changed")
                check(x[stock["start"]][3]==y[stock["start"]][3],"first selection")
            report[k]=dict(hash=g,changed_targets=changes,angles=comparison,**summary)
    h,x=load(c,"farstock",38)
    g,y=load(d,"farboth",38)
    bad,z=load(c,"farboth",38)
    check(x[11]!=z[11] and x[:34]==y[:34],"prototype regression")
    check(all(l[0]==r[0] and l[3]==r[3] for l,r in zip(x,y)),"melee selection")
    check(x[24][3][2]==(3,5) and x[35][3][5]==(2,0),"different lock and attack")
    paths=[[bearings(rows[i],5) for i in (34,35)] for rows in (x,y)]
    # Compare yaw change against the initial bearing. Both targets move.
    for path,sign in zip(paths,(-1,1)):
        yaw,lock,attack=path[0]
        turn=math.remainder(path[1][0]-yaw,360)
        check(turn*math.remainder(lock-yaw,360)*sign>0 and
              turn*math.remainder(attack-yaw,360)*sign<0,"turn")
    report["far"]=dict(hashes=[h,g,bad],angles=paths)
    return report


if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p2400_rotation_audit"
    out.mkdir(exist_ok=True)
    dest=out/"audit.json"
    dest.unlink(missing_ok=True)
    report=trial(*map(Path,sys.argv[1:]))
    dest.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    for k,v in report.items():
        if "yaw" in v:
            print(k,round(v["yaw"][-1],3),v["auto_turn"],round(v["volley_deg"],2))
