"""TRACE p4720 and p4730. Validate motion in the initial body frame."""
import hashlib,json,math,sys
from pathlib import Path
from itertools import product

if not __debug__:
    raise RuntimeError('assertions required')
root=Path(sys.argv[1])
out=Path(__file__).resolve().parents[1]
catalog=(out/'p4710_catalog/report.json').read_bytes()
assert hashlib.sha256(catalog).hexdigest()=='698b5bea20661a99a3f1db5846a3309072572f397f9f01cf05e4851f7802f7c0'
ref=json.loads(catalog)
ref['counts']['je']=[11]*8+[8]*8
names={2:'je',3:'egng',33:'nh',5:'ras'}
slots=ref['slots']
directions=['left','right','forward','back','left forward','right forward','left back','right back']
observations={}
def check(body,quick,d,i,probe=False):
    key=('probe-' if probe else '')+f'{body}-{quick}-{d}-{i}'
    folder=Path(sys.argv[2]) if body==2 else root
    raw=(folder/(key+'.txt')).read_bytes()
    rows=[list(map(float,r.split())) for r in raw.decode('utf-8-sig').splitlines()]
    assert [r[8] for r in rows]==[0,33333,166665,333330,500000,1000000]
    slot=slots[8*quick+d]
    count=ref['counts'][names[body]][8*quick+d]
    if probe:
        assert d==6 and quick==0
        count=0 if body==5 else ref['counts'][names[body]][3]
    expected=[body,quick,d,i,slot,0 if count else 3,int(bool(count)),count]
    for r in rows:
        assert len(r)==19 and r[:8]==expected and all(map(math.isfinite,r)), (key,r)
    a=rows[0]
    sign=-1 if i==1 else 1
    assert a[9:13]==[sign,0,0,sign] and a[16]==0
    assert rows[1][16]==(slot if count else 0), (key,rows[1])
    def project(r):
        x,z=r[13]-a[13],r[15]-a[15]
        return x*a[9]+z*a[10],x*a[11]+z*a[12]
    path=[project(r) for r in rows]
    left,forward=path[-1]
    if not count:
        assert max(math.hypot(*v) for v in path)<1e-4 and all(r[16:18]==[0,1] for r in rows[1:]),key
    else:
        expected_dir=3 if probe else d
        for component,axis in zip(((1,0),(-1,0),(0,1),(0,-1),(1,1),(-1,1),(1,-1),(-1,-1))[expected_dir],(left,forward)):
            if component:
                assert component*axis>0.05,(key,path)
    observations[key]=dict(sha256=hashlib.sha256(raw).hexdigest(),accepted=bool(count),
                           slot=slot,left=left,forward=forward)
    return path

paths={}
for case in product(names,range(2),range(8),(1,3)):
    paths[case]=check(*case)
assert len(paths)==128 and sum(v['accepted'] for v in observations.values())==124
if '--probe' in sys.argv:
    for body,i in product((3,33,5),(1,3)):
        p=check(body,0,6,i,True)
        if body!=5:
            assert p==paths[body,0,3,i],(body,i,'back mismatch')
dest=out/('p4730_probe' if '--probe' in sys.argv else 'p4720_movement')
dest.mkdir(exist_ok=True)
raw=(json.dumps(observations,sort_keys=True,indent=2)+'\n').encode()
(dest/'report.json').write_bytes(raw)
print(len(observations),hashlib.sha256(raw).hexdigest())
