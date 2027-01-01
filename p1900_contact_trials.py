"""Compare matched contact windows across stock, bundle and AABB alone."""
import json
from pathlib import Path
import sys
from hashlib import sha256
sys.dont_write_bytecode=True
from tools.battle_samples import samples,check,corner_error,TOL

def trial(root,tag,n,warm):
    hashes=[sha256() for _ in range(3)]
    streams=[samples(root,tag+str(i),h) for i,h in enumerate(hashes)]
    changes=[]
    first=None
    errors=[]
    for i,(a,b,c) in enumerate(zip(*streams)):
        check(a[0]==b[0] and b[:3]==c[:3],"time or bundle mismatch")
        for t,v,x,*_ in (a,b,c):
            check(len(v)==6 and not x,"fixture")
        hp=[[u[0] for u in s[1]] for s in (a,b)]
        if hp[0]!=hp[1]:
            changes.append(i)
        if first is None and min(map(min,hp))<980:
            first=[i,hp]
        if i>=warm:
            errors.extend(corner_error(u) for u in b[1])
        else:
            check(a[1]==b[1],"initial pose")
    check(i+1==n and all(next(s,None) is None for s in streams),"length")
    check(first and changes and max(errors)<TOL,"contact coverage")
    return dict(samples=n,initial_skipped=warm,poses=len(errors),max_error=max(errors),
                first_damage=first,hp_differences=changes,last_hp=hp,
                hashes=[h.hexdigest() for h in hashes])

if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p1900_contact_trials"
    out.mkdir(exist_ok=True)
    dest=out/"contact.json"
    dest.unlink(missing_ok=True)
    report=dict(melee=trial(Path(sys.argv[1]),"early",27,1),
                mines=trial(Path(sys.argv[2]),"mine",26,2))
    dest.write_text(json.dumps(report,indent=2)+"\n")
    for k,v in report.items():
        print(k,v["poses"],v["max_error"],v["hp_differences"][0])
