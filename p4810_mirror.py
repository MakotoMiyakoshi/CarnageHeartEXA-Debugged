"""TRACE p4810. Private RAM frames only. Run with assertions enabled."""
from pathlib import Path
import os,sys,math,struct,hashlib,json,itertools
from p0600_trace_battle import slab
from p4800_startup import PRX
if not __debug__:raise RuntimeError("enable assertions")
root=Path(sys.argv[1])
assert hashlib.sha256((root/"combined.prx").read_bytes()).hexdigest()==PRX
digests={}

def frames(v,k,q,d):
 f=root/f'{v}-{k}-{q}-{d}.bin'
 raw=f.read_bytes()
 digests[f.name]=hashlib.sha256(raw).hexdigest()
 return [raw[i:i+0xd000] for i in range(0,len(raw),0xd000)]
def xyz(r,i):return struct.unpack_from('<3f',r,i)
def integer(r,i):return struct.unpack_from('<i',r,i)[0]
def matrix(r,j):return [xyz(r,0xb800+j*192+16*i) for i in range(4)]
def box(r):
 for i in range(32):
  o=0x98b0+48*i
  j=integer(r,o)
  if j<0:continue
  yield j,xyz(r,o+16),xyz(r,o+32)
def mirror(p):
 return (-p[0],p[1],p[2])
def mapped(k,j):
 if k==3 and 2<=j<14:return j+(3 if (j-2)%6<3 else -3)
 if k==33 and 3<=j<=6:return j+2 if j<5 else j-2
 return j
def rotation_error(l,r,k,n):
 a,b=matrix(l,n),matrix(r,mapped(k,n))
 return max(math.dist(mirror(a[i]),tuple(-x if i==0 else x for x in b[i])) for i in range(3))
def joint_error(l,r,k,n):
 return math.dist(mirror(matrix(l,n)[3]),matrix(r,mapped(k,n))[3])
def bound_error(l,r):
 lo,hi=xyz(l,0xb164),xyz(l,0xb170)
 a,b=xyz(r,0xb164),xyz(r,0xb170)
 return max(math.dist(lo,(-b[0],*a[1:])),math.dist(hi,(-a[0],*b[1:])))
def corners(r):
 result={}
 for bone,off,size in box(r):
  m=matrix(r,bone)
  key=(bone,sum(j==bone for j,_ in result))
  points=[]
  for signs in itertools.product((-1,1),repeat=3):
   local=[o+s*w*.5 for o,s,w in zip(off,signs,size)]
   points.append(tuple(m[3][i]+sum(m[t][i]*local[t] for t in range(3)) for i in range(3)))
  result[key]=points
 return result
def excess(r,c):
 lo,hi=xyz(r,0xb164),xyz(r,0xb170)
 return max(max(lo[i]-p[i],p[i]-hi[i]) for ps in c.values() for p in ps for i in range(3))
def delta(k,l,r):
 n=14 if k==3 else 29
 cl,cr=corners(l),corners(r)
 errs={}
 for (j,b),pts in cl.items():
  target=cr[mapped(k,j),1-b if k==33 and j==7 else b]
  errs[j,b]=max(math.dist(mirror(p),target[i^4]) for i,p in enumerate(pts))
 core=[v for (j,b),v in errs.items() if j<n and not(k==33 and j==7)]
 return [math.dist(mirror(xyz(l,96)),xyz(r,96)),max(joint_error(l,r,k,j) for j in range(n)),max(rotation_error(l,r,k,j) for j in range(n)),bound_error(l,r),max(core),max(errs.values()),max(excess(l,cl),excess(r,cr))]
def compare(l,r):
 return all(l[a:b]==r[a:b] for a,b in [(48,128),(0x670,0xf30),(0x98b0,0x9eb0),(0xb164,0xb17c),(0xb800,0xd000),(0x1ae0,0x1af0),(0x1f08,0x1f14),(0xb5a8,0xb620),(0xb6c0,0xb6f0)])

def directed(r):
 for j,off,w in box(r):
  m=matrix(r,j)
  center=tuple(m[3][i]+sum(m[t][i]*off[t] for t in range(3))for i in range(3))
  yield j,(center,m[:3],w)
def rays(l,r,k):
    # Mirror finite segments through the center or outside each paired OBB.
    right=list(directed(r))
    tests=0
    for j,obb in directed(l):
        if (k==3 and j>=14) or (k==33 and j==7):continue
        candidates=[ob for jj,ob in right if jj==mapped(k,j)]
        c,axes,w=obb
        other=min(candidates,key=lambda ob:math.dist(ob[0],mirror(c)))
        for t in range(3):
            for gain in (0,0.6):
                p,q=[tuple(c[i]+gain*w[(t+1)%3]*axes[(t+1)%3][i]+s*w[t]*axes[t][i] for i in range(3)) for s in (-1,1)]
                a=slab(p,q,obb)
                b=slab(mirror(p),mirror(q),other)
                assert (a is None)==(b is None)==bool(gain)
                if a:assert math.dist(a,b)<0.0001
                tests+=1
    return tests

report={'prx':PRX,'phase_sensitive':{},'controls':0,'reflection':{}}
for k,q,d in itertools.product((3,33,5,2),range(2),range(8)):
    a,b=[frames(v,k,q,d) for v in (12,13)]
    assert len(a)==len(b)==(65 if k in (3,33) and not q and d>=6 else 6)
    changed=k in (3,33) and not q and d==6
    for v in (12,13):
        row=list(map(int,(root/f'{v}-{k}-{q}-{d}.txt').read_text().split()))
        assert row[:4]==[k,q,d,1] and row[5]==(3 if changed and v==12 else 0)
    if changed:
        assert abs(xyz(a[-1],96)[0])<1e-5 and xyz(a[-1],96)[2]==40
        assert xyz(b[-1],96)[0]<0 and xyz(b[-1],96)[2]>40
        continue
    diff=[i for i,(l,r) in enumerate(zip(a,b)) if not compare(l,r)]
    if diff:
        report['phase_sensitive'][f'{k}-{q}-{d}']=diff
        assert k==33 and max(diff)<=7
    if k==33:
        x,y=[frames(v,k,q,d) for v in ('sync12','sync13')]
        assert len(x)==len(y)==8 and all(compare(l,r) for l,r in zip(x,y))
    report['controls']+=1
assert report['controls']==62
for k,version in [(3,'long13'),(33,'long13'),(33,'match13')]:
    left,right=frames(version,k,0,6),frames('long13',k,0,7)
    assert len(left)==len(right)==56
    pairs=list(zip(left,right))[1:]
    errors=[delta(k,l,r) for l,r in pairs]
    steady=23 if k==33 and version=='long13' else 0
    peak=[max(x) for x in zip(*errors)]
    settled=[max(x) for x in zip(*errors[steady:])]
    assert peak[0]<1e-4 and peak[6]<1e-4 and max(settled[:5])<1e-4
    for a,b in pairs:
        assert integer(a,0x1ae0)==10 and integer(b,0x1ae0)==9
        for off in (0xb5c0,0xb6c0,0xb6e0):
            assert math.dist(mirror(xyz(a,off)),xyz(b,off))<1e-4
    report['reflection'][f'{k}-{version}']=dict(peak=peak,from_tick=steady+1,settled=settled,
         rays=sum(rays(l,r,k) for l,r in pairs[steady:]),endpoint=xyz(left[-1],96))
for j in [1,4]:
    for name in 'fire melee guard special move turn lock jump fireAsJump'.split():
        key=f'{name}-{j}.txt'
        assert (root/key).read_bytes()==(root.parent/'ha'/key).read_bytes(),key
def halt(path):
    return [r.split()[:1]+r.split()[2:] for r in path.read_text().splitlines()]
for fixture,mode,action in itertools.product(('airap','c215'),('stop','control'),('judge','retry')):
    key=f'{fixture}-{mode}-{action}-v11-1.txt'
    assert halt(root/'stop'/key)==halt(root.parent/'stop'/key)
report.update(target_cases=18,stop_cases=8)
report['input_hashes']=digests
dest=Path(__file__).resolve().parents[1]/'p4810_mirror'
dest.mkdir(exist_ok=True)
data=(json.dumps(report,sort_keys=True,indent=2)+'\n').encode()
(dest/'report.json').write_bytes(data)
print(hashlib.sha256(data).hexdigest(),[v['rays'] for v in report['reflection'].values()])
