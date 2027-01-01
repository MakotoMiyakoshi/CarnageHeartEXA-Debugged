"""Compare natural stock, rotation interventions and regression controls."""
from pathlib import Path
from hashlib import sha256
import json
import struct
import sys
sys.dont_write_bytecode=True
from tools.battle_samples import BASE, check, samples
from p2200_rotation_natural import heading


def load(root,tag,n):
    h=sha256()
    rows=[]
    for now,v,x,data,ranges in samples(root,tag,h):
        ids=[struct.unpack_from("<ii",data,a-BASE+0x9f74) for a,nbytes in ranges[1::2]]
        auto=struct.unpack_from("<IIfff",data,ranges[3][0]-BASE+0xb118)
        check(len(v)==6,"layout")
        rows.append((now,v,x,ids,auto))
        if len(rows)==n:
            break
    check(len(rows)==n,"length")
    return h.hexdigest(),rows


def summarize(rows):
    start=next(i for i,row in enumerate(rows) if row[3][1]==(3,4))
    yaw=[]
    for t,v,x,ids,auto in rows[start:start+5]:
        check(ids[1]==(3,4) and auto[0]==1 and v[1][0]==980,"selection or HP")
        f=v[1][4][0][1][2]
        yaw.append(heading(f[0],f[2]))
    check(len(yaw)==5,"window")
    volley=next([s for s in row[2].values() if s[0]==1] for row in rows
                if any(s[0]==1 for s in row[2].values()))
    check(len(volley)==8 and all(s[1]==13 for s in volley),"F8")
    bearing=sum(heading(s[5][0],s[5][2]) for s in volley)/len(volley)
    check(8<bearing<20,"volley direction")
    return dict(start=start,yaw=yaw,volley_deg=bearing,auto_turn=rows[start][4][1])


if __name__=="__main__":
    a,b,c=map(Path,sys.argv[1:])
    out=Path(__file__).resolve().parent.parent/"p2300_rotation_fix"
    out.mkdir(exist_ok=True)
    dest=out/"rotation.json"
    dest.unlink(missing_ok=True)
    report={}
    for key,root,ref,n in (("off",a,"off",24),("wide",a,"move",20),
                           ("melee",b,"early0",27),("again",c,"both",20)):
        h,x=load(root,ref,n)
        g,y=load(c,key,n)
        check(x==y,key)
        report[key]=dict(equal=n,hashes=[h,g])
    for prefix in ("","finite"):
        h,x=load(c if prefix else a,prefix+"stock" if prefix else "zero",20)
        report[prefix+"stock"]=dict(hash=h,**summarize(x))
        for variant in ("both","cone","heading"):
            k=prefix+variant
            g,y=load(c,k,20)
            check([r[0] for r in x]==[r[0] for r in y],"clock")
            changes=[[i,j] for i,(l,r) in enumerate(zip(x,y))
                     for j,(s,t) in enumerate(zip(l[3],r[3])) if s!=t]
            report[k]=dict(hash=g,changed_targets=changes,**summarize(y))
    dest.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    for k,v in report.items():
        if "yaw" in v:
            print(k,v["start"],round(v["yaw"][-1],3),v["auto_turn"],round(v["volley_deg"],2))
