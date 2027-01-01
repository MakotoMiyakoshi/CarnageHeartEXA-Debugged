"""TRACE p4300. Analyze private JP RC1 weapon and endurance traces."""
from pathlib import Path
from hashlib import sha256
import sys,json
from p1400_endurance import analyze,verify

def validate(root):
    end=analyze(root/"long")
    meta=json.loads((root/"long/summary.json").read_bytes())
    verify(meta["begin"]==137636598 and meta["bundle"] and end["patched"],"anchor")
    verify(end["released"] and 299<=end["seconds"]<=305 and end["last_active_s"]>295,"timer")
    verify(end["owners"]==6 and end["slots_seen"]==1280 and end["cursor_wraps"]>0
           and end["max_gap_s"]<2 and end["marked_to_unmarked_observations"]>0,"pool")
    files={}
    def read(name):
        raw=(root/"extended"/(name+".txt")).read_bytes()
        r=[list(map(int,x.split())) for x in raw.splitlines()]
        verify(all(len(x)==11 for x in r),name)
        verify(all(y[0]==x[0]+1 and 32000<y[1]-x[1]<35000 for x,y in zip(r,r[1:])),name+" clock")
        files[name]=sha256(raw).hexdigest()
        return r
    def retry(name,at=None):
        r=read(name)
        i=next(i for i,x in enumerate(r) if x[3]==5)
        x=r[i]
        verify(i>0 and r[i-1][3]==3 and x[2:6]==[4,5,0,0],name+" branch")
        verify(at is None or x[0]==at,name+" timing")
        verify(x[6]==r[i-1][6] and x[7:9]==[2,0],name+" reissue")
        verify(x[6]-r[-1][6]==2 and r[-1][7:9]==[0,0],name+" ammo")
        verify(all(0<=a[6]-b[6]<=1 for a,b in zip(r[i:],r[i+1:])),name+" cadence")
        return r
    def values(rows):
        return [[x[0],*x[2:]] for x in rows]
    grid={}
    controls={}
    for mode,last in (("range",50),("sight",50),("dir",56)):
        seen=set()
        for wait in range(5,last+1):
            rows=retry(f"{mode}-{wait}",wait-2)
            seen.add(100-next(x[6] for x in rows if x[3]==5))
        verify(seen==set(range(9)),mode+" phase coverage")
        grid[mode]=last-4
    for mode in ("range","sight"):
        for f,start in (("airap",100),("f8",550)):
            a,b=[read(f"{f}-{mode}-normal-{v}") for v in ("v10","v11")]
            verify(values(a)==values(b) and a[-1][6]==start-8,f+mode)
            controls[f+"-"+mode]=[y[0] for x,y in zip(a,a[1:]) if x[6]>y[6]]
        old=read("airap-"+mode+"-legacy")
        verify(old[-1][6]==97 and old[-1][2]==10,"v1.0 stop")
        verify(values(retry(mode+"-23"))==values(retry("airap-"+mode+"-repeat")),"repeat")
        for f in "airga airn airfg airbs particle corpuscle airplasma airu c215".split():
            rows=retry(f+"-"+mode+"-test")
            verify(92<next(x[6] for x in rows if x[3]==5)<100,"mid burst "+f)
        early=read("f8-"+mode+"-test")
        full=retry("f8-"+mode+"-long")
        verify(early[-1][8]==1 and values(early)==values(full[:len(early)]),"F8 resample")
    return dict(grid=grid,controls=controls,files=files,endurance=end)

if __name__=="__main__":
    dest=Path(__file__).resolve().parent.parent/"p4300_extended"
    dest.mkdir(exist_ok=True)
    out=dest/"report.json"
    out.unlink(missing_ok=True)
    r=validate(Path(sys.argv[1]))
    out.write_text(json.dumps(r,indent=2,allow_nan=False)+"\n")
    print(len(r["files"]),r["grid"],r["controls"],r["endurance"],sha256(out.read_bytes()).hexdigest())
