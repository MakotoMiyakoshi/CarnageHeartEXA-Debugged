"""p4000 live JP v1.0 vs v1.1. Inputs stay local."""
import json, sys
from hashlib import sha256
from pathlib import Path

def require(ok,msg):
    if not ok:
        raise ValueError(msg)

def compare(root):
    output={}
    for fixture,tick in (("airap",17),("c215",13)):
        records={}
        for mode in ("control","stop","all","off"):
            for action in ("judge","retry"):
                for arm,rep in (("v10",1),("v11",1),("v11",2)):
                    if rep==2 and mode!="stop":
                        continue
                    tag=f"{fixture}-{mode}-{action}-{arm}-{rep}"
                    raw=(root/(tag+".txt")).read_bytes()
                    rows=[list(map(int,r.split())) for r in raw.splitlines()]
                    end=(60 if fixture=="airap" else 140) if mode=="control" else (
                        31 if action=="judge" else (52 if fixture=="airap" else 64))
                    require([r[0] for r in rows]==list(range(8,end)),tag+" length")
                    require(all(len(r)==12 and r[-1] in (0,1) for r in rows),tag)
                    require(all(32000<y[1]-x[1]<35000 for x,y in zip(rows,rows[1:])),tag+" clock")
                    born=[r[0] for r in rows if r[-1]]
                    require(len(born)>0 and born[0]<tick and rows[-1][6]==100-len(born),tag+" ammo")
                    pre=rows[tick-9]
                    r=rows[tick-8]
                    require(pre[6:9]==[99,0,7] and r[3]==7 and r[6]==99,tag+" command")
                    failed=mode=="stop" and arm=="v10"
                    if action=="judge":
                        value=int(failed or mode=="control")
                        require(r[4]==value and r[2]==10+value,tag+" predicate")
                    else:
                        require(r[7]==(0 if failed or mode=="control" else 2),tag+" queue")
                    count=8 if mode=="control" else (3 if action=="retry" and not failed else 1)
                    require(len(born)==count,tag+" emitted "+str(born))
                    trace=[r[2:] for r in rows]
                    if rep==2:
                        require(trace==records[mode,action,arm],tag+" repeat")
                    if arm=="v11" and mode!="stop":
                        require(trace==records[mode,action,"v10"],tag+" regression")
                    records[mode,action,arm]=trace
                    output[tag]=dict(input=sha256(raw).hexdigest(),born=born,
                        result=r[4],pending=r[7],remaining=rows[-1][6])
        for arm in ("v10","v11"):
            a,b=[records["control",k,arm] for k in ("judge","retry")]
            require([r[4:] for r in a]==[r[4:] for r in b],"duplicate altered burst")
    return output

if __name__=="__main__":
    dest=Path(__file__).resolve().parent.parent/"p4000_halt"
    dest.mkdir(exist_ok=True)
    result=dest/"panel.json"
    result.unlink(missing_ok=True)
    report=compare(Path(sys.argv[1]))
    result.write_text(json.dumps(report,indent=2)+"\n")
    print(len(report),sha256(result.read_bytes()).hexdigest())
