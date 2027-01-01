"""Generate private boundary inputs, then compare raw PSP float results."""
import sys, json, struct, math
from pathlib import Path
from hashlib import sha256
from p1200_validate_v02 import decode
from p1300_depression_trials import elevation, check
from p3500_prx_boot import PRX, ISO, EXE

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

from tools.battle_samples import samples
from p1500_hit_boundary import frames, PAIRS, BASE, intersect, TOL
from p1600_aabb_trial import corner_error

def f(x):
    return struct.unpack("<f",struct.pack("<f",x))[0]

def geometry():
    data=bytearray()
    cases=[]
    hashes={}
    def add(unit,ram,a,m,tag,segment=None):
        def vec(addr):
            return struct.unpack_from("<3f",ram,addr-BASE)
        data.extend(struct.pack("<I",len(unit[4])))
        for j,(_,axes,widths) in unit[4].items():
            z=a+0x98b0+48*j
            bone=struct.unpack_from("<I",ram,z-BASE)[0]
            base=vec(m+192*bone+48)
            delta=vec(z+16)
            center=[]
            for b,row in zip(base,zip(*axes)):
                x,y,w=(f(l*r) for l,r in zip(delta,row))
                center.append(f(b+f(f(x+y)+w)))
            for axis,width in zip(axes,widths):
                data.extend(struct.pack("<4f",*(x*width for x in axis),0))
            data.extend(struct.pack("<4f",*center,1))
        cases.append((unit,tag,segment))
    for tag in ("airap","airbeam"):
        h=sha256()
        for _,units,_,ram,ranges in samples(lab/"r27",tag,h):
            for j,unit in enumerate(units):
                add(unit,ram,ranges[1+j*2][0],ranges[2+j*2][0],tag)
        hashes[tag]=h.hexdigest()
    for tag in ("inside","delayed","outside"):
        h=sha256()
        for i,_,ram,(units,shots) in frames(lab/"hit15",tag,20,h):
            if i==15:
                add(units[4],ram,*PAIRS[4],tag,shots[7][:2])
        hashes[tag]=h.hexdigest()
    check(len(cases)==183,"coverage")
    return data,cases,hashes

def compare_bounds(test,mode,poses,cases):
    check((test/"poses.bin").read_bytes()==poses,"pose input")
    raw=(test/"bounds.bin").read_bytes()
    check(len(raw)==24*len(cases),"length")
    err=ref=exact=bad=0
    boundary={}
    for (u,tag,seg),v in zip(cases,struct.iter_unpack("<6f",raw)):
        body=u[:2]+(v[:3],v[3:],u[4],None)
        e=corner_error(body)
        check(all(map(math.isfinite,v)),tag)
        bad+=int(e>TOL)
        err=max(e,err)
        if bool(mode)==(seg is None):
            ref=max(ref,max(abs(x-y) for x,y in zip(v,u[2]+u[3])))
            exact+=int(v==u[2]+u[3])
        if seg:
            gap,hit=intersect(*seg,body)
            check(hit and hit[1]==11 and (gap<=0)==bool(mode or tag=="inside"),tag)
            boundary[tag]=dict(gap=gap,entry=hit[0])
    check(ref<TOL and (bad==0 if mode else bad>0),str((ref,bad,err)))
    return dict(hash=sha256(raw).hexdigest(),max_error=err,reference_error=ref,
                exact=exact,failed_geometry=bad,boundary=boundary)

def turn_inputs():
    rows=[]
    archives={}
    for tag,n in (("zero",20),("finite",20),("far",38)):
        h=sha256()
        for _,_,_,ram,ranges in samples(lab/"r25",tag,h):
            for addr,_ in ranges[1::2]:
                lock,attack=struct.unpack_from("<ii",ram,addr-BASE+0x9f74)
                auto=struct.unpack_from("<i",ram,addr-BASE+0xb118)[0]
                rows.append((lock,attack,auto,0,1))
        archives[tag]=h.hexdigest()
    check(len(rows)==468,"p2500 coverage")
    for lock,attack in ((3,4),(2,0),(1,1),(-1,4),(3,-1),(-1,-1)):
        for auto in range(2):
            for fire in range(2):
                for success in range(2):
                    rows.append((lock,attack,auto,fire,success))
    return b"".join(struct.pack("<5i",*r) for r in rows),archives

def selections(test,mode,data):
    check((test/"turns.bin").read_bytes()==data,"steering inputs")
    raw=(test/"selected.bin").read_bytes()
    check(len(raw)==516*16,"steering count "+str(len(raw)))
    changed=[0,0]
    for i,((lock,attack,auto,fire,success),got) in enumerate(zip(
            struct.iter_unpack("<5i",data),struct.iter_unpack("<4i",raw))):
        shared=attack if attack>=0 else lock
        cone=lock if mode and lock>=0 else shared
        use=bool(mode and auto==1 and not fire and success and lock>=0 and
                 attack>=0 and lock!=attack)
        expect=(cone,lock if use else -99,int(use),shared)
        check(got==expect,str((i,got,expect)))
        changed[int(i>=468)]+=int(use)
    return dict(count=516,substitutions=changed,sha256=sha256(raw).hexdigest())

if __name__=="__main__":
    lab,root=map(Path,sys.argv[1:3])
    data,expected,rows=inputs()
    poses,units,archives=geometry()
    turns,sources=turn_inputs()
    reports={}
    out=Path(__file__).resolve().parent.parent/"p3600_prx_replay"
    out.mkdir(exist_ok=True)
    dest=out/"replay.json"
    dest.unlink(missing_ok=True)
    if sys.argv[3]=="prepare":
        root.mkdir()
        (root/"turns.bin").write_bytes(turns)
        (root/"poses.bin").write_bytes(poses)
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
        check(digest(test/"verify.prx")=="09856f5670c1917dd52563eaa9781d85936a3eeb640782362fbc8d4c653095db","verifier")
        main=ms/"EXACombined"
        check((digest(main/"combined.prx")==PRX and (main/"status.txt").read_text()=="APPLIED")
              if mode else not main.exists(),"release")
        check((test/"input.bin").read_bytes()==data,"input")
        reports[name]=compare_bounds(test,mode,poses,units)
        reports[name]["steering"]=selections(test,mode,turns)
        raw=(test/"output.bin").read_bytes()
        exp=expected[int(mode>0)]
        check(len(raw)==len(exp),str(len(raw)))
        for j in range(0,len(raw),4):
            check(raw[j:j+4]==exp[j:j+4],f"{name} {j} {raw[j:j+4].hex()} != {exp[j:j+4].hex()}")
        hashes[name]=sha256(raw).hexdigest()
    check(hashes["active"]==hashes["repeat"]=="f0dd6a6e0cccd94d5ddb297d3a4215ede27ffd5a57932e3458700e90197c8e46","p3200")
    check(reports["active"]["exact"]==180 and reports["stock"]["exact"]==3,"archived faces")
    check(reports["active"]==reports["repeat"],"repeat")
    print(reports["stock"],reports["active"])
    dest.write_text(json.dumps(dict(turn_sources=sources,geometry=reports,archives=archives,input=sha256(data).hexdigest(),outputs=hashes,rows=rows),indent=2)+"\n")
    for r in rows:
        print(r["name"],r["count"],*(round(r[k],5) for k in ("axis","stock","patched")))
