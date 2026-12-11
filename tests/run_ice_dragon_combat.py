"""Exercise the production training room in a disposable Dora project and optionally export live GIFs."""
import argparse
import json
from pathlib import Path
import subprocess
import tempfile
import time

PROJECT = Path(__file__).resolve().parents[1]

CAMPAIGN_CHECK = '''
root.visible=true
for _,distance in ipairs({150,500}) do
    reset(1,true)
    if campaign.mode=="brief" then key("return");release("return") end
    key("1");release("1")
    assert(p.w==3,"campaign spear equip")
    p.x,p.dir=foes[1].x-distance,1
    key("u");release("u")
    local event,counts=nil,0
    for i=1,110 do
        update(1/90)
        if i==1 then assert(p.move==motion.spear.lunge,"campaign U input") end
        if p.iceDragonHit and event~=p.iceDragonHit then
            event=p.iceDragonHit;counts=counts+1
            assert(math.abs(event.x-foes[1].x)<24 and freeze>0 and shakeT>0,"campaign world contact")
        end
        render(1/90)
    end
    assert(counts==(distance==150 and 1 or 0),"campaign event count")
    print("ICE_DRAGON: CAMPAIGN distance="..distance.." impacts="..counts)
end
reset(2,true)
if campaign.mode=="brief" then key("return");release("return") end
choose(3);key("u");release("u");update(1/90)
assert(p.move==motion.spear.lunge,"campaign final strike setup")
local enemy=foes[1]
for i=2,#foes do foes[i].hp=0 end
enemy.hp,enemy.state=1,"idle"
p.contactX,p.contactHeight=enemy.x,52
damage(enemy,p,2)
assert(finisher.node and p.iceDragonHit.cinematic==finisher,"final kill event")
local function checkBurst(expected)
    render(1/90)
    local count=0
    root:eachChild(function(node)
        if node.tag=="ice-dragon-impact-hit" and node.visible then
            count=count+1
            assert(finisher.node and node.order>finisher.node.order,"burst hidden behind finisher")
        end
        return false
    end)
    assert((count>0)==expected,"stale or missing final-kill flash")
end
checkBurst(true)
for i=1,340 do
    update(1/90)
    checkBurst(i/90<require("Game.ice-dragon-style").impact.duration)
end
assert(not finisher.node,"finisher cut-in cleanup")
print("ICE_DRAGON: FINAL KILL flash visible above cut-in, expired on cinematic clock")
print("ICE_DRAGON: PASS")
return {}
'''


def export(folder, output):
    from PIL import Image, ImageDraw, ImageFont

    output.mkdir(parents=True, exist_ok=True)
    clips = []
    for mode in (1, 2, 3):
        frames = []
        for path in sorted(folder.glob(f"{mode}-*.png")):
            with Image.open(path) as source:
                frames.append(source.convert("RGB").resize((800, 450), Image.Resampling.LANCZOS))
        assert len(frames) == 30, "Capture omitted game frames"
        clips.append(frames)
    durations = [80] * 29 + [320]
    hits, misses, normals = clips
    hits[0].save(output / "实机命中慢放.gif", save_all=True, append_images=hits[1:], duration=durations, loop=0)
    font = ImageFont.truetype("C:/Windows/Fonts/msyh.ttc", 17)
    for label, others, filename in (("挥空", misses, "实机命中与挥空.gif"), ("J 普通攻击", normals, "实机U与J.gif")):
        comparison = []
        for hit, other in zip(hits, others):
            pair = Image.new("RGB", (800, 596), "#182333")
            # Identical crops preserve both weapons' display scale.
            for y, caption, frame in ((0, "U 冰龙贯杀 · 命中", hit), (298, label, other)):
                pair.paste(frame.crop((0, 103, 800, 378)), (0, y + 23))
                ImageDraw.Draw(pair).text((10, y - 1), caption, font=font, fill="#d2eeff")
            comparison.append(pair)
        comparison[0].save(output / filename, save_all=True, append_images=comparison[1:], duration=durations, loop=0)
    print(f"Captured {len(hits)} hit + {len(misses)} miss + {len(normals)} J frames to {output}")


def run(engine, output, campaign):
    with tempfile.TemporaryDirectory(prefix="yongchang-ice-dragon-") as name:
        staging = Path(name)
        capture = staging / "captures"
        capture.mkdir()
        game = staging / "Game"
        game.mkdir()
        original = (PROJECT / "Game" / ("main.lua" if campaign else "training.lua")).read_text("utf-8")
        prefix, separator, _ = original.rpartition("root:schedule(function(dt)")
        assert separator and "local function render(" in prefix
        hooks = CAMPAIGN_CHECK if campaign else Path(__file__).with_name("ice_dragon_combat.lua").read_text("utf-8")
        if campaign:
            hooks += "\nend\nreturn createBattle()\n"
        folder = json.dumps(capture.as_posix(), ensure_ascii=False) if output else "nil"
        (game / "runtime-smoke.lua").write_text(prefix + "\nlocal captureFolder=" + folder + "\n" + hooks, "utf-8")
        (staging / "init.lua").write_text(
            'local c=require("Content")\n'
            + 'c:insertSearchPath(1,' + json.dumps(PROJECT.as_posix(), ensure_ascii=False) + ')\n'
            + 'c:insertSearchPath(1,require("Path"):getScriptPath(...))\n'
            + ('assert(Dora.Director:beginGameCapture())\n' if output else "")
            + 'require("Game.runtime-smoke")\n', "utf-8")
        log = staging / "runtime.log"
        info = subprocess.STARTUPINFO()
        info.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        info.wShowWindow = 0
        with log.open("wb") as stream:
            process = subprocess.Popen([str(engine), "--asset", str(staging)], cwd=engine.parent,
                                       stdout=stream, stderr=subprocess.STDOUT, startupinfo=info)
            try:
                deadline = time.monotonic() + 110
                while time.monotonic() < deadline:
                    report = log.read_text("utf-8", errors="replace")
                    if "ICE_DRAGON: PASS" in report:
                        for line in report.splitlines():
                            if "ICE_DRAGON:" in line:
                                print(line)
                        if output:
                            export(capture, output)
                        return
                    if "[error]" in report.lower() or "ICE_DRAGON: FAIL" in report or process.poll() is not None:
                        break
                    time.sleep(.25)
                raise RuntimeError(report[-5000:])
            finally:
                if process.poll() is None:
                    process.terminate()
                process.wait(timeout=5)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, default=PROJECT / "Dora SSR/Dora.exe")
    parser.add_argument("--output", type=Path, help="Directory for optional live hit and miss captures")
    parser.add_argument("--campaign", action="store_true", help="Run the campaign input and damage checks instead")
    args = parser.parse_args()
    if args.output and args.campaign:
        parser.error("--output captures the training room only")
    run(args.engine.resolve(), args.output, args.campaign)
