"""TRACE p4520. Separate action-induced and post-action transitions."""
from pathlib import Path
import hashlib,json,sys

def require(test,where):
    if not test:
        raise ValueError(where)

def analyze(root):
    digest=hashlib.sha256()
    def read(kind,j,heat,end):
        path=root/f'{kind}-{j}-{heat}.txt'
        raw=path.read_bytes()
        digest.update(raw)
        result={}
        for line in raw.splitlines():
            t,h,*v=map(int,line.split())
            require(len(v)==36 and t not in result,path)
            units=[v[k:k+6] for k in range(0,36,6)]
            obs=[u for i,u in enumerate(units) if i!=j and (kind!='hit' or i//3==j//3)]
            require(all(u[1] in (9,11) for u in obs),path)
            if kind=='hit' and t>=(133 if j==1 else 137):
                require(all(u[2]==-1 and u[1]==9 for u in obs),'lost target')
            else:
                require(all(u[2]==j for u in obs),path)
            result[t]=(h,units[j],obs)
        require(sorted(result)==list(range(-1,end+1)),path)
        return result
    events={}
    for j in [1,4]:
        shield=read('shield',j,0,5)
        for t,(_,a,obs) in shield.items():
            require((a[4]>0)==(t>=0),'shield timer')
            for i in range(6):
                if i!=j:
                    require((obs[i-(i>j)][1]==11)==(t>0 or (t==0 and i>j)),'shield split')
        heat=read('heat',j,2185,15)
        require(heat[10][0]<2200<heat[11][0] and heat[12][0]>2200>heat[13][0],'crossing')
        require(heat[10][1][-1]-heat[11][1][-1]==1,'F8')
        for t,(_,a,obs) in heat.items():
            require(all((u[1]==11)==(t in (12,13)) for u in obs),'overheat')
        hit=read('hit',j,0,145)
        onsets=[]
        for t,(_,a,obs) in hit.items():
            if obs[0][2]==-1:
                continue
            require(obs[0][1]==obs[1][1] and obs[0][3]==obs[1][3],('reaction',j,t))
            if t>=0 and a[0]==87 and hit[t-1][1][0]!=87:
                require(obs[0][1]==9 and hit[t+1][2][0][1]==11,'hit timing')
                onsets.append(t)
        require(onsets,'no reaction')
        events[j+1]=onsets
    for h,end,positive in [(0,16,False),(9999,3,True)]:
        for t,(_,_,obs) in read('heat',4,h,end).items():
            require(all((x[1]==11)==(positive and t>=0) for x in obs),'heat control')
    for offset,source in [(-1,16),(0,16),(1,16),(0,8),(0,13)]:
        raw=(root/f'loss-{offset}-{source}.txt').read_bytes()
        digest.update(raw)
        lines=[list(map(int,x.split())) for x in raw.splitlines()]
        require(len(lines)==4,'loss length')
        for t,row in enumerate(lines):
            valid=t+offset<=0
            for i,sentinel in enumerate((-777700,888800)):
                lock,last,value=row[2+3*i:5+3*i]
                require((lock,last)==((1,11) if valid else (-1,9)),row)
                if valid:
                    expected={8:200,13:0,16:9100 if t+offset<0 else 9600}[source]
                elif source==8:
                    expected=0
                elif offset<0 or t==0:
                    expected=9600
                else:
                    expected=sentinel
                require(value==expected,row)
    trace=(root/'loss-trace.txt').read_bytes()
    digest.update(trace)
    require([list(map(int,x.split())) for x in trace.splitlines()]==
            [[0,16,12,-1,-777700],[2,16,12,-1,888800]],'failure return')
    return dict(reaction_sample_index=events,inputs=digest.hexdigest())

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'p4520_states'
    dest.mkdir(exist_ok=True)
    data=analyze(Path(sys.argv[1]))
    payload=(json.dumps(data,indent=2)+'\n').encode()
    (dest/'report.json').write_bytes(payload)
    print(data,hashlib.sha256(payload).hexdigest())
