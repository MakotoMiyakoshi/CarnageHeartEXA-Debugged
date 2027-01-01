"""Test target priority in an unpatched, controlled JP RAM fixture."""
from pathlib import Path
from hashlib import sha256
import json
import struct
import sys
sys.dont_write_bytecode=True
from tools.battle_samples import check,samples

def read(root,tag):
    h=sha256()
    rows=[]
    for t,v,x,d,rs in samples(root,tag,h):
        base=rs[1][0]-0x8800000
        lock,attack=struct.unpack_from("<ii",d,base+0x9f74)
        active=struct.unpack_from("<I",d,base+0xb118)[0]
        axis=v[0][4][0][1][2]
        rows.append((t,lock,attack,active,axis))
    return h.hexdigest(),rows

def evaluate(root,fine):
    names=["lock","override","direct"]
    runs=[read(root,name) for name in names]
    a,b,c=[r[1] for r in runs]
    check(len(a)==len(b)==len(c)==(15 if fine else 11),"count")
    check(a[:4]==b[:4]==c[:4],"pre-state")
    for x,y,z in zip(a[4:],b[4:],c[4:]):
        check(x[0]==y[0]==z[0] and x[1:4]==(4,-1,1) and z[1:4]==(3,-1,1)
              and y[1]==4 and y[3]==1,"control")
    if fine:
        check([y[2] for y in b[4:]]==[3]*8+[-1]*3,"attack lifetime")
    else:
        check(all(y[2]==-1 for y in b[4:]),"clearing")
    k=11 if fine else 4
    check(b[k][4]==c[k][4] and b[k][4][0]<0<a[k][4][0],"direction")
    return dict(hashes=[h for h,_ in runs],index=k,axis_x=[r[k][4][0] for r in (a,b,c)])

if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p2100_rotation"
    out.mkdir(exist_ok=True)
    dest=out/"priority.json"
    dest.unlink(missing_ok=True)
    fine,slow,melee=map(Path,sys.argv[1:])
    h,rows=read(melee,"early0")
    ids=[i for i,r in enumerate(rows) if r[2]==4]
    check(ids==list(range(11,25)),"natural melee target")
    report=dict(fine=evaluate(fine,True),slow=evaluate(slow,False),melee_hash=h,attack_indices=ids)
    dest.write_text(json.dumps(report,indent=2)+"\n")
    print(report["fine"]["axis_x"])
