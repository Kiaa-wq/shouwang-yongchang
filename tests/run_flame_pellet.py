"""Test the handgonne's ground J in Dora. Optional argument: directory for actual runtime screenshots."""
import json
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
engine = ROOT / "Dora SSR/Dora.exe"
args = sys.argv[1:]
bow = "--bow" in args
if bow:
    args.remove("--bow")
suite = "wind_arrow_combat.lua" if bow else "flame_pellet_combat.lua"
label = "BOW:" if bow else "FIRE:"
out = Path(args[0]).resolve() if args else None
if out:
    out.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory(prefix="dora-fire-j-") as temp:
    stage = Path(temp)
    (stage/"Game").mkdir()
    original = (ROOT/"Game/training.lua").read_text("utf-8")
    prefix, marker, _ = original.rpartition("root:schedule(function(dt)")
    assert marker
    folder = json.dumps(out.as_posix(),ensure_ascii=False) if out else "nil"
    hooks = Path(__file__).with_name(suite).read_text("utf-8")
    (stage/"Game/check.lua").write_text(prefix+"\nlocal folder="+folder+"\n"+hooks,"utf-8")
    (stage/"init.lua").write_text(
        'local c=require("Content")\n' +
        'c:insertSearchPath(1,'+json.dumps(ROOT.as_posix(),ensure_ascii=False)+')\n'+
        'c:insertSearchPath(1,require("Path"):getScriptPath(...))\n'+
        'assert(load(c:load("Game/main.lua")))\n'+
        ('assert(Dora.Director:beginGameCapture())\n' if out else '')+
        'require("Game.check")\n',"utf-8")
    log=stage/"test.log"
    with log.open("wb") as stream:
        proc=subprocess.Popen([str(engine),"--asset",str(stage)],cwd=engine.parent,stdout=stream,stderr=subprocess.STDOUT)
        try:
            deadline=time.monotonic()+45
            while time.monotonic()<deadline:
                msg=log.read_text("utf-8",errors="replace")
                if label+" PASS" in msg:
                    print("\n".join(s for s in msg.splitlines() if label in s))
                    break
                if "[error]" in msg.lower() or proc.poll() is not None:
                    raise RuntimeError(msg[-4000:])
                time.sleep(.15)
            else:
                raise RuntimeError(msg[-4000:])
        finally:
            if proc.poll() is None: proc.terminate()
            proc.wait(timeout=5)
