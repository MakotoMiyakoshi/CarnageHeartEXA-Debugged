"""Three-fix endurance, same fixture as the archived stock and 0.3 runs."""
import json
from pathlib import Path
import sys
sys.dont_write_bytecode=True
from p1400_endurance import analyze,verify

if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p2600_release_endurance"
    out.mkdir(exist_ok=True)
    dest=out/"endurance.json"
    dest.unlink(missing_ok=True)
    stock,prev,new=map(Path,sys.argv[1:])
    report={}
    for arm,root in (("stock",stock/"allc"),("v03",prev/"both"),("rc1",new/"rc1")):
        meta=json.loads((root/"summary.json").read_text())
        r=analyze(root)
        verify(bool(meta.get("bundle"))==(arm=="rc1"),"bundle")
        verify(r["patched"]==(arm!="stock"),"arm")
        verify(r["released"] and 299<=r["seconds"]<=305 and r["last_active_s"]>295,"timer")
        verify(r["owners"]==6 and r["slots_seen"]==1280 and r["cursor_wraps"]>0,"pool")
        verify(r["max_gap_s"]<2 and (arm=="stock" or r["marked_to_unmarked_observations"]>0),"coverage")
        report[arm]=dict(begin=meta["begin"],**r)
        print(arm,meta["begin"],r["seconds"],r["cursor_wraps"],r["same_projectile_checks"])
    verify(len({v["begin"] for v in report.values()})==1,"checkpoint clock")
    dest.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
