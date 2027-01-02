"""TRACE p4600. Reuse v1.1 reference computations and startup checks."""
from pathlib import Path
import sys, json, hashlib
import p4100_prx_boot as boot

PRX='fa3de763398f38a0ef97ecd84530379a58fc5f5546e768eea6b52014911b76a3'

if __name__=='__main__':
    lab,root=map(Path,sys.argv[1:])
    boot.PRX=PRX
    out=Path(__file__).resolve().parents[1]/'p4600_startup'
    out.mkdir(exist_ok=True)
    report=boot.validate(root/'r45')
    (out/'boots.json').write_text(json.dumps(report,indent=2)+'\n')
    # Keep the historical output intact while executing the pinned replay checks.
    script=Path(__file__).with_name('p4200_prx_replay.py')
    text=script.read_text(encoding='utf8')
    assert text.count('"/p4200_prx_replay"')==0 and text.count('"p4200_prx_replay"')==1
    sys.argv=[str(script),str(lab),str(root/'r46'),'validate']
    exec(compile(text.replace('"p4200_prx_replay"','"p4600_startup"'),str(script),'exec'),
         dict(__name__='__main__',__file__=str(script)))
    print(hashlib.sha256((out/'replay.json').read_bytes()).hexdigest())
