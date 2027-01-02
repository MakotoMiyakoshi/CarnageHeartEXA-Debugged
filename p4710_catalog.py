"""Read-only structural check. Use upstream chexa_pack at 67f87167."""
import struct,sys,json,hashlib
from pathlib import Path
sys.path.insert(0,str(Path(sys.argv[2]).resolve()/'tools'))
from chexa_pack import arz_decode

def read_at(f,offset,n):
    f.seek(offset)
    data=f.read(n)
    if len(data)!=n:
        raise ValueError('short read')
    return data

def contents(f,entry):
    block,size=struct.unpack_from('<I4xI',entry,2)
    data=read_at(f,2048*block,size)
    result={}
    i=0
    while i<len(data):
        if not data[i]:
            i=(i//2048+1)*2048
            continue
        row=data[i:i+data[i]]
        result[row[33:33+row[32]].lower().split(b';')[0]]=row
        i+=len(row)
    return result

def measure(f):
    pvd=read_at(f,16*2048,2048)
    assert pvd[1:6]==b'CD001'
    root=contents(f,pvd[156:])
    usr=contents(f,contents(f,root[b'psp_game'])[b'usrdir'])
    idx=usr[b'chexa.idx']
    d=read_at(f,2048*struct.unpack_from('<I',idx,2)[0],struct.unpack_from('<I',idx,10)[0])
    assert d[:4]==b'PIDX'
    off,n,roots=struct.unpack_from('<III',d,12)
    strings=struct.unpack_from('<I',d,32)[0]
    def name(i):
        return d[strings+i:d.index(b'\0',strings+i)].lower()
    def listing(start,count):
        for i in range(start,start+count):
            kind,key,a,b,size,stored=struct.unpack_from('<6I',d,off+24*i)
            yield name(key),kind,a,b,size,stored
    _,_,count,first,_,_=next(r for r in listing(0,roots) if r[0]==b'okeedit')
    for key,kind,a,b,size,stored in listing(first,count):
        if kind or not key.endswith(b'.txt'):
            continue
        arc=usr[name(a)]
        assert b+(stored or size)<=struct.unpack_from('<I',arc,10)[0]
        buf=read_at(f,2048*struct.unpack_from('<I',arc,2)[0]+b,stored or size)
        buf=arz_decode(buf) if stored else buf
        assert len(buf)==size
        sections=buf.split(b'!SCRIPT')[1:]
        yield key[:-4].decode(),sections

if __name__=='__main__':
    if not __debug__:
        raise RuntimeError("enable assertions")
    with open(sys.argv[1],'rb') as f:
        digest=hashlib.sha256()
        for chunk in iter(lambda:f.read(1<<20),b''):
            digest.update(chunk)
        assert digest.hexdigest()=='f1c32a6ac0243e2043c4b0a5ec2e8d3234a90d24f2fc05bccb5da8caaf847289'
        data=dict(measure(f))
    assert len(data)==37 and all(len(s)==256 for s in data.values())
    def length(section):
        return section.splitlines().count(b'COMMAND')
    unequal={}
    for name,s in data.items():
        for left,right in ((4,3),(8,7),(10,9),(31,30),(25,24),(27,26)):
            if bool(length(s[left]))!=bool(length(s[right])):
                unequal.setdefault(name,[]).append([left,right])
    assert unequal=={'egng':[[10,9]],'nh':[[10,9]]}
    for name in unequal:
        assert data[name][10].split()==[b'END']
    slots=[4,3,1,2,8,7,10,9,31,30,28,29,25,24,27,26]
    report=dict(bodies=len(data),pairs_checked=6*len(data),unequal=unequal,slots=slots,
                counts={k:[length(data[k][i]) for i in slots] for k in ['egng','nh','ras']})
    dest=Path(__file__).resolve().parents[1]/'p4710_catalog'
    dest.mkdir(exist_ok=True)
    raw=(json.dumps(report,sort_keys=True,indent=2)+'\n').encode()
    (dest/'report.json').write_bytes(raw)
    print(hashlib.sha256(raw).hexdigest())
