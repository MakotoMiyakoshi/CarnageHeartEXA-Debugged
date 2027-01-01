"""Generate private boundary inputs, then compare raw PSP float results."""
import sys, json, struct
from pathlib import Path
from hashlib import sha256
from p1200_validate_v02 import decode
from p1300_depression_trials import elevation, check
from p3100_prx_boot import PRX, ISO, EXE

cases = dict(high=57, normal=63, beam=24, airap=2, airbeam=1, c185=20)
def digest(path):
    return sha256(path.read_bytes()).hexdigest()

def read(tag, mode):
    path = lab/("r03" if tag.startswith("air") else "r02")/(tag+str(mode)+".json")
    if mode and tag=="c185":
        path=lab/"r28c/c185.json"
    raw = json.loads(path.read_bytes())
    check(raw["test"]==bool(mode),"arm")
    if mode and tag=="c185":
        check(raw["bundle"],"v0.4")
    records = {}
    for row in raw["rows"]:
        for slot,x in decode(row["ram"]).items():
            if slot == (3 if tag.startswith("air") else 0) and x["age"]:
                records.setdefault(x["age"],x)
    if mode and tag.startswith("air"):
        from tools.battle_samples import samples
        h=sha256()
        for _,_,shots,_,_ in samples(lab/"r27",tag,h):
            if 3 in shots and shots[3][2]>0:
                owner,kind,age,p,q,axis,vel,mark=shots[3]
                x=records[1]
                check(owner==0 and abs(age*30-1)<1e-5 and
                      (kind,p,q,axis,vel,mark)==tuple(x[k] for k in
                      ("kind","p","q","axis","velocity","marker")),"v0.4 negative")
                return records,[digest(path),h.hexdigest()]
        raise ValueError("missing v0.4")
    return records, digest(path)

def inputs():
    data = bytearray()
    results = [bytearray(struct.pack("<i",m)) for m in range(2)]
    rows = []
    for tag,count in cases.items():
        (stock,h0),(ref,h1) = [read(tag,m) for m in range(2)]
        x = stock[1]
        beam = "beam" in tag
        for age in range(1,count+1):
            a,b = stock[age],ref[age]
            check(a["axis"]==b["axis"]==x["axis"] and a["velocity"][1]==b["velocity"][1],tag)
            data.extend(struct.pack("<10f",(age-1)/30,*x["axis"],*x["p"],
                                    480 if beam else 320 if tag=="c185" else 280,0 if beam else 20,a["velocity"][1]))
            for buf,r in zip(results,(a,b)):
                buf.extend(struct.pack("<6fI",*r["q"],*r["velocity"],r["marker"]))
        def angle(s):
            return elevation([q-p for q,p in zip(s["q"],x["p"])])
        check(x["p"]==ref[1]["p"],tag)
        rows.append(dict(name=tag,count=count,hashes=[h0,h1],axis=elevation(x["axis"]),
                         stock=angle(x),patched=angle(ref[1])))
    return data,results,rows

if __name__=="__main__":
    lab,root=map(Path,sys.argv[1:3])
    data,expected,rows=inputs()
    out=Path(__file__).resolve().parent.parent/"p3200_prx_replay"
    out.mkdir(exist_ok=True)
    dest=out/"replay.json"
    dest.unlink(missing_ok=True)
    if sys.argv[3]=="prepare":
        root.mkdir()
        (root/"input.bin").write_bytes(data)
        sys.exit()
    hashes={}
    for mode,name in enumerate(("stock","active","repeat")):
        ms=root/name/"PSP"/"PLUGINS"
        test=ms/"EXATest"
        run=json.loads((root/(name+".json")).read_bytes())
        check(run["exe"].lower()==EXE and run["iso"].lower()==ISO and run["listeners"]==0
              and run["arm"]==name and len(run["args"])==4
              and run["args"][0]=="--windowed" and run["args"][1].startswith("--memstick=")
              and run["args"][2].startswith("--nand=") and run["args"][3].endswith(".iso"),"boot")
        flags=dict(s.split(" = ",1) for s in (ms.parent/"SYSTEM/ppsspp.ini").read_text(encoding="utf-8-sig").splitlines() if " = " in s)
        check(all(flags[k]=="False" for k in ("DebuggerEnabled","GeDebuggerEnabled","EnableCheats",
              "ShowDebuggerOnLoad")) and flags["AutoLoadSaveState"]=="0" and
              flags["EnablePlugins"]==flags["LoadPlugins"]=="True","configuration")
        check(digest(test/"verify.prx")=="f930937acf2f8daee22dd8f301b0625c220e71e4d2cef3fff1e90ffe09c24978","verifier")
        main=ms/"EXAElevation"
        check((digest(main/"elevation.prx")==PRX and (main/"status.txt").read_text()=="APPLIED")
              if mode else not main.exists(),"release")
        check((test/"input.bin").read_bytes()==data,"input")
        raw=(test/"output.bin").read_bytes()
        exp=expected[int(mode>0)]
        check(len(raw)==len(exp),str(len(raw)))
        for j in range(0,len(raw),4):
            check(raw[j:j+4]==exp[j:j+4],f"{name} {j} {raw[j:j+4].hex()} != {exp[j:j+4].hex()}")
        hashes[name]=sha256(raw).hexdigest()
    dest.write_text(json.dumps(dict(input=sha256(data).hexdigest(),outputs=hashes,rows=rows),indent=2)+"\n")
    for r in rows:
        print(r["name"],r["count"],*(round(r[k],5) for k in ("axis","stock","patched")))
