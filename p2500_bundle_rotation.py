"""Paired v0.3 versus v0.3 plus the corrected Auto Rotate candidate."""
import json
import sys
from pathlib import Path
sys.dont_write_bytecode=True
from p2400_rotation_audit import check,load,summarize,bearings,error

if __name__=="__main__":
    root=Path(sys.argv[1])
    out=Path(__file__).resolve().parent.parent/"p2500_bundle_rotation"
    out.mkdir(exist_ok=True)
    dest=out/"comparison.json"
    dest.unlink(missing_ok=True)
    report={}
    for tag,n in (("zero",20),("finite",20),("far",38)):
        h,x=load(root,"base"+tag,n)
        g,y=load(root,tag,n)
        check(all(l[0]==r[0] for l,r in zip(x,y)),"clock mismatch")
        delta=[[i,j] for i,(l,r) in enumerate(zip(x,y)) for j in range(6)
               if l[3][j]!=r[3][j]]
        entry=dict(hashes=[h,g],changed_indices=delta)
        if tag=="far":
            check(not delta and x[:34]==y[:34],"melee selection")
            check(x[35][3][5]==(2,0),"conflict")
            paths=[[bearings(rows[i],5) for i in (34,35)] for rows in (x,y)]
            check(paths[0][1][0]>paths[0][0][0] and paths[1][1][0]<paths[1][0][0],
                  "melee turn direction")
            entry["paths"]=paths
        else:
            entry["arms"]=[summarize(r) for r in (x,y)]
            i=entry["arms"][0]["start"]
            check(i==entry["arms"][1]["start"] and x[i][3]==y[i][3],"initial selection")
            angles=[bearings(r[i+4],1) for r in (x,y)]
            check(error(angles[0])>10 and error(angles[1])<2,"tracking")
            entry["angles"]=angles
            print(tag,angles,delta[:2])
        report[tag]=entry
    dest.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
