"""p4620. Check the retained private capture series, not its visual interpretation."""
import hashlib
import json
import sys
from pathlib import Path
from p4600_startup import PRX

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def audit(root):
    psp = root / "ms/PSP"
    plugin = psp / "PLUGINS/EXACombined"
    status = plugin / "status.txt"
    frames = [psp / f"SCREENSHOT/ULJM05698_{i:05d}.png" for i in range(69)]
    if (digest(root.parent/"PPSSPPWindows64.exe") !=
        "e03edb69f2863dbe2327372169e09c04acc79aafb684bd41b027d7b3a71fbb05"):
        raise ValueError("emulator")
    if status.read_text().strip() != "APPLIED" or digest(plugin/"combined.prx") != PRX:
        raise ValueError("plugin")
    if list((psp/"PLUGINS").rglob("*.prx")) != [plugin/"combined.prx"]:
        raise ValueError("extra plugin")
    if any((psp/"PPSSPP_STATE").iterdir()):
        raise ValueError("state files")
    if digest(psp/"SAVEDATA/ULJM05698B004/DATA.BIN") != "e9122971b9006898009af414e0789f0827beac1f16974ccf03f77202d1ebf17d":
        raise ValueError("fixture")
    hashes = []
    prev = status.stat().st_mtime_ns
    for f in frames:
        if f.stat().st_mtime_ns <= prev or f.read_bytes()[:8] != b"\x89PNG\r\n\x1a\n":
            raise ValueError(f.name)
        hashes.append(digest(f))
        prev = f.stat().st_mtime_ns
    results = [24,40,44,46,57,67]
    if len({hashes[i] for i in results}) != 6:
        raise ValueError("duplicate result")
    return dict(prx=PRX, frames=hashes, result_indices=results)

if __name__ == "__main__":
    out = Path(__file__).resolve().parents[1]/"p4620_normal"
    out.mkdir(exist_ok=True)
    data = (json.dumps(audit(Path(sys.argv[1])), indent=2)+"\n").encode()
    (out/"capture.json").write_bytes(data)
    print(hashlib.sha256(data).hexdigest())
