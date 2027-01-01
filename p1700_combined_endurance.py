"""Compare both patches against archived stock and elevation-only endurance."""
import sys
from pathlib import Path
import json
sys.dont_write_bytecode=True
from p1400_endurance import analyze,verify

if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p1700_combined_endurance"
    out.mkdir(exist_ok=True)
    dest=out/"summary.json"
    dest.unlink(missing_ok=True)
    past=Path(sys.argv[1])
    current=Path(sys.argv[2])
    report={}
    for tag,path in [("stock",past/"allc"),("elevation",past/"allp"),("both",current/"both")]:
        r=analyze(path)
        verify(r["patched"]==(tag!="stock"),"arm")
        verify(r["released"] and 299<=r["seconds"]<=305 and r["last_active_s"]>295,"timer")
        verify(r["owners"]==6 and r["slots_seen"]==1280 and r["cursor_wraps"]>0,"pool")
        verify(r["max_gap_s"]<2 and (tag=="stock" or r["marked_to_unmarked_observations"]>0),"sampling")
        report[tag]=r
        print(tag,r["seconds"],r["cursor_wraps"],r["marked_to_unmarked_observations"])
    dest.write_text(json.dumps(report,indent=2)+"\n")
