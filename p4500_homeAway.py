"""TRACE p4500. Read private six-unit PPSSPP traces. No game files emitted."""
from pathlib import Path
import hashlib, json, sys

def check(test, label):
    if not test:
        raise ValueError(label)

def analyze(root):
    manifest = {}
    def read(name):
        data = (root / (name + '.txt')).read_bytes()
        manifest[name] = hashlib.sha256(data).hexdigest()
        return [line.split() for line in data.decode('utf-8-sig').splitlines()]
    ids = [list(map(int,r)) for r in read('identity')]
    check(ids == [[j//3,j%3,90] for j in range(6)], 'team and slot')
    base=[]
    matrix = [[None]*6 for _ in ids]
    arm_counts = {}
    for arm in ('z','repeat','late','code','idle','v11'):
        counts = [0,0]
        for j in range(6):
            name = f'{arm}-{j}'
            rows = [list(map(int,r)) for r in read(name)]
            check(len(rows)==42, name)
            for n,r in enumerate(rows):
                t,us,i,motion,pc,last,ret,lock,request,target,value = r
                check((t,i)==(n//6-2,n%6) and us==rows[n-i][1], name+' index')
                if n>=6:
                    check(32000 < us-rows[n-6][1] < 35000, name+' cadence')
                active = arm!='idle' and t>=0
                if i==j:
                    check(motion==(15 if active else 0), name+' actor')
                    continue
                check(lock==j and request==target==100*(j+1), name+' lock')
                seen = active and (t>0 or i>j)
                check(pc==6 and last==(11 if seen else 9) and motion==0, name+' branch')
                if arm=='code':
                    check(value==1500*seen, name+' action code')
                else:
                    check(value==rows[n-i+int(j==0)][10], name+' observer agreement')
                    if t<=0 or arm=='idle':
                        check(value==rows[i][10], name+' initial height')
                    else:
                        check(value>rows[n-6][10], name+' ascent')
                if t==0 and arm!='idle':
                    counts[int(last==11)] += 1
                    if arm=='z':
                        matrix[i][j]=int(last!=11)
            normalized = [r[:1]+r[2:] for r in rows]
            if arm=='z':
                base.append(normalized)
            if arm in ('repeat','late','v11'):
                check(normalized==base[j], name+' matched relative window')
        arm_counts[arm]=counts
    for j in range(6):
        reversed_rows=read('reverse-'+str(j))
        check(len(reversed_rows)==6, 'reverse count')
        for i,r in enumerate(reversed_rows):
            value=base[j][12+i][9]
            expected=[j if i!=j else -1,value if i<j else -10000,value if i>j else -10000]
            check(list(map(int,r))==expected, 'judge before Z')
        order=read('order-'+str(j))
        expected=[]
        for i in range(6):
            expected.extend([(k,i) for k in (('jump','accepted') if i==j else ('z','judge','return'))])
        expected.append(('z',int(j==0)))
        check([(r[0],int(r[1])) for r in order]==expected,'order')
        times=[int(r[-1]) for r in order]
        check(times==sorted(times) and 32000<times[-1]-times[0]<35000,'clock')
        live=False
        for n,(key,slot,m,z,ret,us) in enumerate(order):
            live |= key=='accepted'
            check(int(m)==15*live, 'live motion')
            if key=='return':
                check(int(ret)==int(live),'category result')
            if n<17:
                check(float(z)==float(order[0][3]),'unchanged Z')
            else:
                check(float(z)>float(order[0][3]),'Z next update')
            if key=='z':
                check(int(float(z)*100)==base[j][(3 if n==17 else 2)*6+int(slot)][9],'height scale')
        (w,)=read('write-'+str(j))
        pc,stamp,z,*last=w
        check(int(pc)==0x0884eea8 and times[-2]<int(stamp)<times[-1], 'write timing')
        check(float(z)==float(order[0][3]), 'before store')
        check(list(map(int,last))==[r[4] for r in base[j][12:18]], 'all branches before write')
    return dict(observer_rows_actor_columns=matrix,late_then_same=arm_counts,
                reverse_pairs=30, order_traces=6, write_traces=6,
                private_input_sha256=hashlib.sha256(json.dumps(manifest,sort_keys=True).encode()).hexdigest())

if __name__=='__main__':
    dest=Path(__file__).resolve().parents[1]/'p4500_homeAway'
    dest.mkdir(exist_ok=True)
    report=dest/'report.json'
    report.unlink(missing_ok=True)
    data=analyze(Path(sys.argv[1]))
    report.write_bytes((json.dumps(data,indent=2)+'\n').encode())
    print(data,hashlib.sha256(report.read_bytes()).hexdigest())
