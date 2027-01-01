"""Agrios with AP, centered front unit selected by position, not allocation ID."""
import json
from pathlib import Path
import sys
sys.dont_write_bytecode=True
from p2400_rotation_audit import load,check,bearings,error
from tools.battle_samples import corner_error,TOL

if __name__=="__main__":
    root=Path(sys.argv[1])
    out=Path(__file__).resolve().parent.parent/"p2900_release_agrios"
    out.mkdir(exist_ok=True)
    dest=out/"check.json"
    dest.unlink(missing_ok=True)
    h,x=load(root,"stock",21)
    g,y=load(root,"full",21)
    check([r[0] for r in x]==[r[0] for r in y],"clock")
    for rows in (x,y):
        for row in rows[11:19]:
            check(row[3][0]==(3,4) and row[1][0][0]==820,"targets")
        check(all(abs(rows[0][1][j][4][0][0][0])<1 for j in (0,3)),"center")
        check(len(rows[18][2])==4 and all(s[1]==0 for s in rows[18][2].values()),"AP")
    angles=[bearings(r[18],0) for r in (x,y)]
    check(error(angles[0])>10 and error(angles[1])<2,"heading")
    errors=[corner_error(u) for row in y[10:] for u in row[1]]
    check(len(errors)==66 and max(errors)<TOL,"bounds")
    result=dict(hashes=[h,g],angles=angles,max_error=max(errors))
    dest.write_text(json.dumps(result,indent=2,allow_nan=False)+"\n")
    print(angles)
