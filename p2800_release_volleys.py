"""Match all tracked pool records to archived v0.2 volleys and fragments."""
import sys
import json
from pathlib import Path
from hashlib import sha256
sys.dont_write_bytecode=True
from p1200_validate_v02 import CASES,decode,check


def compare(root,reference,tag,n):
    raw=(root/(tag+".json")).read_bytes()
    old=(reference/(tag+"1.json")).read_bytes()
    doc=json.loads(raw)
    historical=json.loads(old)
    check(doc["bundle"] and doc["test"] and historical["test"],"mode")
    check(len(doc["rows"])==len(historical["rows"])==n,"count")
    records=births=0
    kinds=set()
    for i,(a,b) in enumerate(zip(doc["rows"],historical["rows"])):
        check(a["us"]==b["us"],f"{tag} clock {i}")
        current=decode(a["ram"])
        check(current==decode(b["ram"]),f"{tag} projectile data {i}")
        records+=len(current)
        for s in current.values():
            if s["age"]==1:
                kinds.add(s["kind"])
                births+=1
    check(births>0,"empty run")
    print(tag,n,records,sorted(kinds))
    return dict(hashes=[sha256(buf).hexdigest() for buf in (raw,old)],
                samples=n,active_records=records,age_one_records=births,kinds=sorted(kinds))


if __name__=="__main__":
    root,ref,repeat,aligned=map(Path,sys.argv[1:])
    out=Path(__file__).resolve().parent.parent/"p2800_release_volleys"
    out.mkdir(exist_ok=True)
    dest=out/"volleys.json"
    dest.unlink(missing_ok=True)
    report={tag:compare(aligned if tag=="c185" else root,ref,tag,n) for tag,_,_,n in CASES[3:9]}
    archived=json.loads((ref/"c1851.json").read_text())["rows"]
    rejected=[]
    for source in (root,repeat):
        raw=(source/"c185.json").read_bytes()
        rows=json.loads(raw)["rows"]
        check(len(rows)==len(archived),"length")
        check(all(decode(a["ram"])==decode(b["ram"]) for a,b in zip(rows,archived)),"drift")
        rejected.append(dict(hash=sha256(raw).hexdigest(),
                             max_us=max(abs(a["us"]-b["us"]) for a,b in zip(rows,archived))))
    report["c185"]["excluded"]=rejected
    dest.write_text(json.dumps(report,indent=2)+"\n")
