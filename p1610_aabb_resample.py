"""Resample the seven flagged windows 6 ms later, stock and AABB only."""
from pathlib import Path
from hashlib import sha256
import json
import sys
sys.dont_write_bytecode = True
from p1600_aabb_trial import corner_error, frames, check, TOL

if __name__=="__main__":
    base=Path(__file__).resolve().parent.parent
    out=base/"p1610_aabb_resample"
    out.mkdir(exist_ok=True)
    result=out/"resample.json"
    result.unlink(missing_ok=True)
    h=json.loads((base/"p1600_aabb_trial"/"paired.json").read_text())["h"]
    indices=sorted({r[0] for r in h["incomplete"]+h["transient_differences"]})
    times=(Path(sys.argv[1])/"h-times.txt").read_text().splitlines()
    hashes=[sha256(),sha256()]
    streams=[frames(Path(sys.argv[2]),tag,len(indices),digest)
             for tag,digest in zip(("stock","fixed"),hashes)]
    errors=[]
    for i,left,right in zip(indices,*streams):
        target=int(times[i].split()[1])+6000
        check(left[1]==right[1] and abs(right[1]-target)<=200,"time")
        old,x=left[3]
        new,y=right[3]
        check(x==y,"shots")
        for a,b in zip(old,new):
            check(a[:2]==b[:2] and a[4]==b[4],"unit")
            errors.append(corner_error(b))
    check(len(errors)==6*len(indices) and max(errors)<TOL,"bounds")
    result.write_text(json.dumps(dict(indices=indices,poses=len(errors),max_error=max(errors),
        sha256=[h.hexdigest() for h in hashes]),indent=2)+"\n")
    print(len(errors),max(errors))
