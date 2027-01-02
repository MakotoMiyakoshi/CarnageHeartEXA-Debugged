"""TRACE p4510. Validate the target-action crossover and negative controls."""
from pathlib import Path
from hashlib import sha256
import json,sys

def require(p,msg):
    if not p:
        raise ValueError(msg)

def analyze(root):
    result={}
    inputs=sha256()
    for name in ('jump','fire','melee','guard','special','move','turn','lock','fireAsJump'):
        bins=[0,0,0]
        for j in range(6):
            path=root/f'{name}-{j}.txt'
            raw=path.read_bytes()
            inputs.update(raw)
            rows=[list(map(int,x.split())) for x in raw.splitlines()]
            require(len(rows)==24,path)
            for n,(t,i,m,pc,last,ret,lock,target,action) in enumerate(rows):
                require((t,i)==(n//6-1,n%6),path)
                if i==j:
                    if name=='lock' and t>=0:
                        require(lock==5-j,path)
                    continue
                require(lock==j and target==(j+1)*100 and pc==6 and last in (9,11),path)
                changed=t>0 or (t==0 and i>j)
                eligible=(name!='fireAsJump' and (name!='lock' or i==5-j))
                require((last==11)==(eligible and changed),(path,t,i,last))
                require((action!=0)==(changed and name!='lock'),(path,t,i,action))
                if t==0:
                    bins[2 if not eligible else int(last!=11)]+=1
        result[name]=dict(zip(('same','next','negative'),bins))
    return dict(arms=result,inputs=inputs.hexdigest())

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'p4510_actions'
    dest.mkdir(exist_ok=True)
    result=analyze(Path(sys.argv[1]))
    payload=(json.dumps(result,indent=2)+'\n').encode()
    (dest/'report.json').write_bytes(payload)
    print(sha256(payload).hexdigest())

