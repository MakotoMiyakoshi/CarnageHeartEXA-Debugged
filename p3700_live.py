"""TRACE p3700. Usage: python -B p3700_live.py ARCHIVES PRIVATE_RUN."""
import json
import struct
import sys
from pathlib import Path
from hashlib import sha256
from p1400_endurance import analyze
from p2400_rotation_audit import check, load, summarize, bearings, error
from p2700_release_weapons import CASES, trial
from tools.battle_samples import corner_error, TOL

def panel(ref, root, report, folder, tag, name, n):
    h,x=load(ref/folder,tag,n)
    g,y=load(root/"panel",name,n)
    check(x==y,name+" decoded trace")
    report[name]=dict(samples=n,reference=h,live=g)
    return y

def validate(ref,root):
    long=analyze(root/"long")
    meta=json.loads((root/"long/summary.json").read_bytes())
    check(meta["begin"]==137636598 and meta["bundle"] and long["patched"],"start")
    check(long["released"] and 299<=long["seconds"]<=305 and long["last_active_s"]>295,"timer")
    check(long["owners"]==6 and long["slots_seen"]==1280 and long["cursor_wraps"]>0
          and long["max_gap_s"]<2 and long["marked_to_unmarked_observations"]>0,"reuse")
    panels={}
    def run(folder,tag,name,n):
        return panel(ref,root,panels,folder,tag,name,n)
    for tag in ("zero","finite"):
        rows=run("r25",tag,tag,20)
        info=summarize(rows)
        view=bearings(rows[info["start"]+4],1)
        check(error(view)<2,"tracking")
        panels[tag].update(yaw=view[0],bearing=view[1],volley=info["volley_deg"])
    far=run("r25","far","far",38)
    old=load(ref/"r25","basefar",38)[1]
    check(all(a[3]==b[3] for a,b in zip(far,old)),"melee indices")
    check(far[35][3][5]==(2,0) and bearings(far[35],5)[0]<bearings(far[34],5)[0],"turn")
    ag=run("r29","full","agrios",21)
    check(all(r[3][0]==(3,4) for r in ag[11:19]) and error(bearings(ag[18],0))<2,"Agrios")
    check(len(ag[18][2])==4 and all(s[1]==0 for s in ag[18][2].values()),"AP")
    for folder,tag,n in (("r19","early",27),("r20","mine",26)):
        rows=run(folder,tag+"1",tag,n)
        check(any(u[0]<980 for r in rows for u in r[1]),"damage")
    for tag,kind in CASES.items():
        name=tag+"b" if tag=="airplasma" else tag
        rows=run("r27b" if name!=tag else "r27",tag,name,15)
        if name!=tag:
            check(all(corner_error(u)<TOL for r in rows for u in r[1]),"plasma geometry")
            early=load(root/"panel",tag,15)[1]
            archived=load(ref/"r27",tag,15)[1]
            check(rows[0][0]-early[0][0]==13312 and early[1:]==archived[1:] and
                  early[0]!=archived[0],"early capture")
        if tag in ("airfg","airbs"):
            later=run("r27b",tag,tag+"b",15)
            check(later[12][0]-rows[12][0]==6000 and
                  max(map(corner_error,later[12][1]))<TOL,"resample")
        panels[name]["launch"]=trial(root/"panel",ref/"r03",tag,kind) if name==tag else trial(root/"aligned",ref/"r03",tag,kind)
    points={}
    for name,pair in (("fire",(3,4)),("finite",(3,4)),("melee",(2,0)),("agrios",(3,4))):
        raw=(root/(name+".json")).read_bytes()
        r=json.loads(raw)
        check((r["lock"],r["attack"])==pair==struct.unpack("<ii",bytes.fromhex(r["pairAfter"])),name)
        check(r["source"]==r["returned"]==r["consumed"] and r["offset"]==0xa0b0,"lookup")
        check(r["cache"]==r["after"]==r["attackPoint"]!=r["source"],"cache")
        points[name]=dict(pair=pair,sha256=sha256(raw).hexdigest())
    return dict(endurance=long,points=points,panels=panels)

if __name__=="__main__":
    out=Path(__file__).resolve().parent.parent/"p3700_live"
    out.mkdir(exist_ok=True)
    dest=out/"validation.json"
    dest.unlink(missing_ok=True)
    report=validate(*map(Path,sys.argv[1:]))
    dest.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    print(len(report["panels"]),max(r["launch"]["error"] for r in report["panels"].values() if "launch" in r))
    print(sha256(dest.read_bytes()).hexdigest())
