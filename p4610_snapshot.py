"""TRACE p4610. Private PPSSPP samples in, aggregate counters and digests out."""
import hashlib
import json
from pathlib import Path
import sys
from p4600_startup import PRX

if not __debug__:
    raise RuntimeError("enable assertions")
root, old = map(Path, sys.argv[1:])
assert hashlib.sha256((root/'combined.prx').read_bytes()).hexdigest() == PRX
inputs = {}
def rows(folder, name, numeric=True):
    path = folder/(name+'.txt')
    raw = path.read_bytes()
    inputs[str(path.relative_to(folder.parent)).replace('\\','/')]=hashlib.sha256(raw).hexdigest()
    data = [line.split() for line in raw.decode('utf-8-sig').splitlines()]
    return [list(map(int,r)) for r in data] if numeric else data

def pair(name):
    return rows(root/'ha',name), rows(old/'ha2',name)

actions = 'move turn jump fire melee guard special'.split()
early = total = 0
for name in actions + ['lock','fireAsJump']:
    for j in range(6):
        a,b = pair(f'{name}-{j}')
        assert len(a)==len(b)==24
        for k,(r,s) in enumerate(zip(a,b)):
            t,i,m,pc,last,ret,lock,ident,code = r
            assert (t+1,i)==divmod(k,6) and r[:4]==s[:4] and r[5:8]==s[5:8], (name,r,s)
            if i==j:
                assert r==s
                continue
            assert (pc,lock,ident)==(6,j,100*(j+1))
            if t in (0,1):
                yes = name in actions or (name=='lock' and i==5-j)
                assert last==(11 if yes and t==1 else 9), (name,r)
                assert s[4]==(11 if yes and (t==1 or i>j) else 9), (name,s)
                if name in actions and t==0:
                    total+=1
                    early+=s[4]==11
            assert code==(0 if t==0 else s[8]), (name,r,s)
assert (early,total)==(105,210)
for j in (1,4):
    for kind,level,n in [('heat',2185,17),('shield',0,7)]:
        a,b=pair(f'{kind}-{j}-{level}')
        assert len(a)==len(b)==n
        for k,(r,s) in enumerate(zip(a,b)):
            t=k-1
            assert r[:2]==s[:2] and r[0]==t and len(r)==len(s)==38
            for i in range(6):
                x=2+6*i
                assert all(r[x+h]==s[x+h] for h in (0,2,4,5))
                if i==j:
                    if kind=='shield':
                        assert bool(r[x+4])==(t>=0)
                    else:
                        assert r[x+5]==550-int(t>=11)
                    continue
                yes = t>=1 if kind=='shield' else t in (12,13)
                assert r[x+1]==(11 if yes else 9)
                if kind=='shield' and t==0:
                    assert s[x+1]==(11 if i>j else 9)
                if kind=='heat':
                    assert r[x+1]==s[x+1]
for name in actions:
    a,b=[rows(root/'ha',f'self-{v}-{name}',False) for v in ('v11','v12')]
    assert a==b and [int(r[0]) for r in a]==list(range(-1,31))
    assert a[1][1:3]==['15','15'] and all(len(r)==9 for r in a)
    if name=='fire':
        assert (a[0][5],a[-1][5],a[0][7],a[-1][7])==('550','548','0','15')
for f in ('airap','c215'):
    for mode in ('stop','control'):
        for op in ('judge','retry'):
            key=f'{f}-{mode}-{op}-v11-1'
            a,b=rows(root/'stop',key),rows(old/'panel',key)
            assert [r[:1]+r[2:] for r in a]==[r[:1]+r[2:] for r in b]
            assert a[-1][6]==(92 if mode=='control' else 99 if op=='judge' else 97)
out=Path(__file__).resolve().parents[1]/'p4610_snapshot'
out.mkdir(exist_ok=True)
report=dict(prx=PRX,actions=actions,original_early=early,next_tick=total,
            lock_pairs=30,negative_pairs=30,shield_pairs=10,heat_pairs=10,
            self_samples=224,stop_cases=8,inputs=inputs)
data=(json.dumps(report,sort_keys=True,indent=2)+'\n').encode()
(out/'report.json').write_bytes(data)
print(hashlib.sha256(data).hexdigest())
