"""TRACE p4800. Reuse v1.1 reference computations and startup checks."""
from pathlib import Path
import sys, json, hashlib
import p4100_prx_boot as boot

PRX='9fe2f9d22afd165ed224c24b99a3855a7242d584389acd3e350c0d2ea7274f20'

if __name__=='__main__':
    lab,root=map(Path,sys.argv[1:])
    boot.PRX=PRX
    out=Path(__file__).resolve().parents[1]/'p4800_startup'
    out.mkdir(exist_ok=True)
    report=boot.validate(root/'cases')
    (out/'boots.json').write_text(json.dumps(report,indent=2)+'\n')
    # Keep the historical output intact while executing the pinned replay checks.
    script=Path(__file__).with_name('p4200_prx_replay.py')
    text=script.read_text(encoding='utf8')
    assert text.count('"/p4200_prx_replay"')==0 and text.count('"p4200_prx_replay"')==1
    sys.argv=[str(script),str(lab),str(root/'replay'),'validate']
    exec(compile(text.replace('"p4200_prx_replay"','"p4800_startup"'),str(script),'exec'),
         dict(__name__='__main__',__file__=str(script)))
    print(hashlib.sha256((out/'replay.json').read_bytes()).hexdigest())
