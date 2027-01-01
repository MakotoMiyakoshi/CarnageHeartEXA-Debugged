"""Validate private, independent PPSSPP cold boots. No debugger required."""
from hashlib import sha256
import json
from pathlib import Path
import sys

LINE = "EXA_BOOT_PROBE 0.5 module_start\n"
PRX = "e6e73df503e281208967d41fab79ae459e6ff50664bd1d3de3b123caa7a1314c"
ISO = "f1c32a6ac0243e2043c4b0a5ec2e8d3234a90d24f2fc05bccb5da8caaf847289"
EXE = "e03edb69f2863dbe2327372169e09c04acc79aafb684bd41b027d7b3a71fbb05"


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def validate(root):
    report = {}
    profiles = set()
    pids = set()
    manifest = (Path(__file__).parent/"tools/prx/plugin.ini").read_text().splitlines()
    for tag in ("absent", "wrong", "disabled", "enabled", "repeat"):
        raw = (root/(tag+".json")).read_bytes()
        r = json.loads(raw)
        check(r["arm"] == tag and r["pid"] not in pids, tag)
        pids.add(r["pid"])
        check(r["iso"].lower() == ISO and r["exe"].lower() == EXE, "fixture")
        check("v2.0.2 - ULJM05698" in r["title"] and r["alive"], "title")
        check(r["elapsed_ms"] >= 8000 and r["listeners"] == 0, "observation")
        args = r["args"]
        name = "enabled" if tag == "repeat" else tag
        check(len(args) == 4 and args[0] == "--windowed" and
              args[1].startswith("--memstick=") and Path(args[1].split("=",1)[1]).name == name
              and args[2].startswith("--nand=") and args[3].lower().endswith(".iso"), "arguments")
        flags = dict(line.split(" = ") for line in r["flags"])
        check(all(flags[k] == "False" for k in ("EnableCheats","ShowDebuggerOnLoad",
              "DebuggerEnabled","GeDebuggerEnabled")) and flags["AutoLoadSaveState"] == "0", "flags")
        check(flags["EnablePlugins"] == flags["LoadPlugins"] == str(tag != "disabled"), "mode")
        if tag != "disabled":
            profiles.add(r["profile"])
        if tag == "absent":
            check(r["plugin"] is None and r["manifest"] is None, "unexpected plugin")
        else:
            game = "ULJM00000" if tag == "wrong" else "ULJM05698"
            check(r["plugin"].lower() == PRX and r["manifest"].splitlines() ==
                  [line.replace("ULJM05698",game) for line in manifest], "manifest")
        expected = int(tag in ("enabled","repeat"))
        check(r["before"] == LINE * int(tag == "repeat") and
              r["after"] == r["before"] + LINE * expected, "marker")
        check((0 < r["seen_ms"] <= r["elapsed_ms"]) if expected else r["seen_ms"] is None, "poll")
        report[tag] = dict(sha256=sha256(raw).hexdigest(), added=expected,
                           first_seen_ms=r["seen_ms"], observed_ms=r["elapsed_ms"])
    check(len(profiles) == 1, "profile drift")
    return report


if __name__ == "__main__":
    out = Path(__file__).resolve().parent.parent/"p3000_prx_boot"
    out.mkdir(exist_ok=True)
    result = out/"boots.json"
    result.unlink(missing_ok=True)
    report = validate(Path(sys.argv[1]))
    result.write_text(json.dumps(report,indent=2)+"\n")
    for name, row in report.items():
        print(name,row["added"],row["first_seen_ms"],row["observed_ms"])
