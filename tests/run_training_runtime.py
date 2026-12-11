"""Launch a disposable Dora SSR project and exercise training or campaign gameplay."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


PROJECT = Path(__file__).resolve().parents[1]
SMOKE_CODE = """
local elapsed, index, failed = 0, 1, false
local sawRelease, sawContact = false, false
local held = 0
heldAxis = function() return held end
local function startRun(weapon)
    selectTarget(1)
    choose(weapon)
    held = 1
    key("d");release("d");key("d")
    assert(p.runDir == 1, "double-tap did not start a sprint")
end
local function jumpWith(weapon,dir)
    selectTarget(1)
    choose(weapon)
    p.dir=dir
    key("k");release("k")
    assert(not p.grounded and p.vy>0)
end
local function aerialRelease(weapon)
    assert(p.w==weapon and not p.grounded and p.state=="light" and not gear[weapon].visible,
        "the airborne shot should use the equipped atlas without duplicating the prop")
    local shot=shots[1]
    assert(shot and not shot.awaitingPose and shot.dir==p.dir and shot.v*p.dir>0)
    for _, effect in ipairs(fx) do
        if effect.released then
            assert((effect.x-p.x)*shot.dir>10 and (effect.x-p.x)*shot.dir<115)
            assert(effect.y>160,"release lost its airborne height")
            return
        end
    end
    error("missing airborne release origin")
end
local function rangedTouchdown(weapon)
    assert(p.w==weapon and p.grounded and p.land>0 and not gear[weapon].visible,
        "touchdown must keep the weapon and landing pose")
    for _, effect in ipairs(fx) do
        if effect.feedback and effect.style.touchdown then
            assert(effect.y==90)
            return
        end
    end
    error("ranged touchdown dust did not start")
end
local checks = {
    {.10, function()
        selectTarget(1)
        assert(#targets==6 and #foes==0,"training target roster")
        for index=3,#targets do
            selectTarget(index)
            local e=foes[1]
            assert(e.raider and e.sprite and e.kind==targets[index].kind)
            damage(e,p,1)
            assert(e.maxhp==100 and e.hp==83 and e.state=="hurt")
        end
        selectTarget(2)
        choose(6)
        assert(p.w == 6 and p.state == "idle")
        key("j")
    end},
    {.80, function()
        assert(sawRelease, "no release callback from the illustrated muzzle")
        assert(sawContact, "no wood effect after the projectile reached the target")
        assert(foes[1].lastDamage == weapons[6].power and foes[1].hp == foes[1].maxhp, "dummy strike outcome")
        print("YONGCHANG_SMOKE: SHOT + WOOD")
    end},
    {2.15, function()
        selectTarget(1)
        choose(6)
        assert(p.state == "idle")
        sawRelease, sawContact = false, false
        key("j")
    end},
    {2.85, function()
        assert(sawRelease and not sawContact, "a miss must emit the release only")
        print("YONGCHANG_SMOKE: MISS")
    end},
    {4.06, function()
        selectTarget(2)
        choose(3)
        assert(p.w == 3 and p.state == "idle")
        sawRelease, sawContact = false, false
        key("j")
    end},
    {4.93, function()
        assert(not sawRelease and sawContact and foes[1].lastDamage, "spear feedback missing")
        print("YONGCHANG_SMOKE: SPEAR + WOOD")
    end},
    {5.10, function()
        for _, weapon in ipairs({0, 1, 3, 4, 6}) do
            assert(canChooseWeapon(), "equipment switch is unavailable")
            choose(weapon)
            assert(p.w == weapon)
            render()
        end
        print("YONGCHANG_SMOKE: FIVE IDLE LOOKS")
    end},
    {5.26, function()
        selectTarget(2)
        key("h")
        assert(p.state == "hurt" and p.hp < p.maxhp)
        render()
    end},
    {5.90, function()
        assert(p.state == "idle", "failed to return from a nonlethal hit")
        key("y")
        assert(p.state == "down")
        render()
    end},
    {7.30, function()
        assert(p.state == "down" and phase == "lost" and p.fallTime >= 1.12)
        print("YONGCHANG_SMOKE: HURT RECOVERY + KNOCKDOWN")
    end},
    {7.44, function()
        startRun(3)
        key("j")
    end},
    {7.58, function()
        assert(p.move and p.move.lunge, "the first running J must lunge")
        key("j")
    end},
    {8.04, function()
        assert(p.move and not p.move.lunge and p.combo==1, "buffer did not start the normal attack")
    end},
    {8.54, function()
        assert(not (p.move and p.move.lunge), "follow-up reverted to a lunge")
        print("YONGCHANG_SMOKE: LUNGE TO NORMAL ATTACK")
        startRun(4)
        key("j")
    end},
    {8.67, function()
        assert(p.state=="light" and p.move and p.weaponAction=="attack" and p.combo==1, "running dao input should start the normal combo")
    end},
    {9.64, function()
        assert(p.state == "idle" and p.runDir == 1 and p.vx > 0, "sword sprint did not resume")
        startRun(3)
        key("k")
        key("j")
    end},
    {9.78, function()
        assert(p.move and p.move.air and p.resumeRun, "running jump did not remember the sprint")
    end},
    {11.40, function()
        assert(p.grounded and p.land == 0 and p.state == "idle" and p.runDir == 1, "air attack did not resume after landing")
        print("YONGCHANG_SMOKE: ILLUSTRATED SWORD RUN + AIRBORNE SPEAR ATTACK")
        held=0
        selectTarget(1)
        choose(3)
        key("j")
    end},
    {12.25, function()
        assert(p.state == "idle" and not p.runDir, "a grounded stationary strike armed a sprint")
        print("YONGCHANG_SMOKE: STANDING STRIKE DOES NOT RUN")
    end},
    {12.35, function()
        selectTarget(2)
        held = 0
        local opponent = foes[1]
        change(p, "guard")
        key("l")
        damage(p, opponent, 1)
        assert(p.counterUntil and p.guardCD > 0 and p.hp == p.maxhp)
        assert(fx[1] and fx[1].feedback and fx[1].style.core == 0xf0ffff,
            "the parry did not select the cold impact style")
        render()
        print("YONGCHANG_SMOKE: PARRY + COUNTER WINDOW")
    end},
    {12.55, function()
        selectTarget(2)
        p.poise = 99
        damage(p, foes[1], 1)
        assert(p.state == "hurt" and p.crashT and p.poise == 0)
        assert(fx[1] and fx[1].feedback and fx[1].style.core == 0xffefc0,
            "poise crash did not select the break style")
        render()
        print("YONGCHANG_SMOKE: POISE CRASH + STAGGER")
    end},
    {12.73, function()
        selectTarget(1)
        for _, weapon in ipairs({0, 1, 3, 4, 6}) do
            choose(weapon)
            for _, running in ipairs({false, true}) do
                p.runDir = running and 1 or nil
                for i = 0, 7 do
                    p.frameMoving = true
                    p.framePhase = (i + .25) / 8
                    p.dir = i % 2 == 0 and 1 or -1
                    render()
                end
            end
        end
        print("YONGCHANG_SMOKE: FIVE WALK AND RUN CYCLES")
    end},
    {12.84, function()
        selectTarget(2)
        choose(1)
        held = 0
        sawRelease, sawContact = false, false
        key("j")
    end},
    {14.04, function()
        assert(sawRelease and sawContact and foes[1].lastDamage == weapons[1].power, "bow hit")
        print("YONGCHANG_SMOKE: BOW SHOT CYCLE")
        selectTarget(1)
        choose(3)
        render()
        assert(math.abs(gear[3].anchor.x - .38) < .0001, "spear grip must land at the shaft midpoint")
        assert(math.abs(gear[3].anchor.y - .77) < .0001 and gripReach[3] == 101)
        assert(math.abs((1 - gear[3].anchor.x) * gear[3].width * gear[3].scaleX - gripReach[3]) < .001,
            "moving the grip must not alter tip reach")
        print("YONGCHANG_SMOKE: SPEAR GRIP + TIP REACH")
        choose(0)
        key("k")
    end},
    {15.66, function()
        assert(not p.grounded and p.alt > 0, "jump did not leave the floor")
        render()
    end},
    {16.40, function()
        assert(p.grounded and p.state == "idle", "jump did not land")
        key("shift")
    end},
    {16.57, function()
        assert(p.state == "dodge", "dodge did not start")
        render()
    end},
    {17.01, function()
        assert(p.state == "idle", "dodge did not recover")
        change(p, "guard")
        p.guardBlend = 1
        render()
        change(p, "idle")
        p.guardBlend = .5
        render()
        print("YONGCHANG_SMOKE: JUMP LANDING, DODGE AND GUARD RECOVERY")
    end},
    {17.15, function()
        selectTarget(1)
        choose(3)
        local moves = {motion.light[3][1], motion.light[3][2], motion.light[3][3],
            motion.spear.rising, motion.spear.press, motion.spear.lunge, motion.aerial[3],
            motion.spear.sweep, motion.light[3][1], motion.spear.counter}
        local up, down = {}, {}
        for k,v in pairs(motion.light[3][2]) do up[k]=v end
        for k,v in pairs(motion.light[3][3]) do down[k]=v end
        up.entry=motion.light[3][1].follow
        down.entry=motion.light[3][2].follow
        moves[11],moves[12],moves[13]=false,up,down
        for _, move in ipairs(moves) do
            change(p, move and "light" or "guard")
            p.move=move or nil
            for i=0,11 do
                p.dir=i%2==0 and 1 or -1
                p.t=move and move.time*i/11 or 0
                p.guardBlend=move and 0 or i/11
                render()
            end
        end
        print("YONGCHANG_SMOKE: SPEAR ATTACK AND GUARD ATLASES")
    end},
    {17.29, function()
        selectTarget(2)
        choose(4)
        p.x=foes[1].x-54
        key("i");release("i")
        render()
    end},
    {17.48, function()
        assert(p.state=="idle" and not queued, "I should leave the dao idle")
        assert(not gear[4].visible, "the drawn dao must appear only once")
        print("YONGCHANG_SMOKE: DAO I UNBOUND")
    end},
    {20.66, function()
        selectTarget(2)
        choose(4)
        key("y")
        assert(p.state=="down" and not p.dropped)
    end},
    {22.03, function()
        assert(p.dropped and phase=="lost" and gear[4].visible,
            string.format("blade drop phase=%s time=%.3f detached=%s visible=%s",phase,p.fallTime,
                tostring(p.dropped~=nil),tostring(gear[4].visible)))
        assert(gear[4].x>p.dropped.x+50 and gear[4].y>=90,"the discarded blade did not settle on the ground")
        print("YONGCHANG_SMOKE: EQUIPPED KNOCKDOWN AND WEAPON DROP")
    end},
    {22.16, function()
        for _, weapon in ipairs({1,3,4,6}) do
            for _, direction in ipairs({1,-1}) do
                selectTarget(2)
                choose(weapon)
                p.dir=direction
                render()
                local gripX,gripY=gear[weapon].x,gear[weapon].y
                foes[1].x=p.x-direction*25
                damage(p,foes[1],p.maxhp)
                assert(p.state=="down" and p.impactSide==1 and direction*p.hitSpeed>0,
                    "rear impact must cause a forward knockdown in both directions")
                p.fallTime=.12
                render()
                assert(not p.dropped,"the weapon released before the hero opened his grip")
                p.fallTime=.24
                render()
                assert(p.dropped and p.dropped.x==gripX and p.dropped.y==gripY,
                    "the dropped weapon must start at the displayed grip")
                p.fallTime=1.05
                render()
                local prop=gear[weapon]
                local vertical=prop.height*prop.scaleY*math.cos(math.rad(prop.angle))
                local low=prop.y+math.min(-prop.anchor.y*vertical,(1-prop.anchor.y)*vertical)
                assert(prop.visible==(weapon~=1) and direction*(prop.x-gripX)>40 and math.abs(low-90.5)<.05,
                    "the dropped weapon must travel forward and settle at floor height")
            end
        end
        selectTarget(2)
        choose(3)
        render()
        foes[1].x=p.x-25
        damage(p,foes[1],p.maxhp)
    end},
    {23.70, function()
        assert(p.impactSide==1 and p.dropped and phase=="lost" and gear[3].visible,
            "a rear knockdown must complete under the normal simulation clock")
        print("YONGCHANG_SMOKE: REAR KNOCKDOWN AND FIVE DROPPED WEAPONS IN BOTH DIRECTIONS")
    end},
    {23.82, function() jumpWith(1,1) end},
    {23.92, function()
        assert(p.state=="idle" and not p.grounded and not gear[1].visible)
        key("j");release("j")
    end},
    {24.27, function() aerialRelease(1) end},
    {24.73, function() rangedTouchdown(1) end},
    {26.49, function()
        assert(p.grounded and p.state=="idle" and p.land==0)
        jumpWith(6,1);key("j");release("j")
    end},
    {26.84, function() aerialRelease(6) end},
    {27.41, function() rangedTouchdown(6) end},
    {28.46, function()
        assert(p.grounded and p.state=="idle" and p.land==0)
        print("YONGCHANG_SMOKE: BOW AND HANDGONNE AIRBORNE SHOTS, MUZZLES, TOUCHDOWNS AND RECOVERY")
    end},
}
for i,weapon in ipairs({3,4,1,6}) do
    local start=28.52+(i-1)*.62
    local idle,first
    table.insert(checks,{start,function()
        selectTarget(2);choose(weapon)
        idle=drawHero(p,clock)
        key("h");release("h")
        assert(p.hp<p.maxhp and p.state=="hurt" and not p.dropped)
        local cel
        first,cel=drawHero(p,clock)
        assert(first~=idle and first.visible and cel==0)
    end})
    table.insert(checks,{start+.28,function()
        local current,cel=drawHero(p,clock)
        local frameScale=(weapon==1 or weapon==6) and 2 or 1
        assert(p.w==weapon and current==first and current.visible and math.floor(cel/frameScale)>=2 and math.floor(cel/frameScale)<=6)
    end})
    table.insert(checks,{start+.58,function()
        assert(p.state=="idle" and drawHero(p,clock)==idle and not first.visible)
        print("YONGCHANG_SMOKE: EQUIPPED HIT AND RECOVERY "..weapon)
    end})
end
table.insert(checks,{31.68,function()
    selectTarget(1);choose(3);key("j")
end})
table.insert(checks,{31.80,function()
    assert(p.state=="light")
    key("j");key("k");release("k");key("j")
    assert(p.jumpPending and not queued)
end})
table.insert(checks,{32.40,function()
    assert(not p.grounded and not p.jumpPending and p.alt>0, "buffered jump lost to repeated J")
    selectTarget(1);choose(6);key("j")
end})
table.insert(checks,{32.62,function()
    local _,cel=drawHero(p,clock)
    assert(p.sounded and shots[1] and (cel==6 or cel==7),"ground shot and painted release cel disagree")
    print("YONGCHANG_SMOKE: BUFFERED JUMP + HANDGONNE RELEASE CEL")
    print("YONGCHANG_SMOKE: PASS")
end})
local function smoke(dt)
    if failed then return end
    elapsed = elapsed + dt
    for _, effect in ipairs(fx) do
        if effect.feedback then
            if effect.released then sawRelease = true else sawContact = true end
        end
    end
    local item = checks[index]
    if not item or elapsed < item[1] then return end
    local ok, errorMessage = pcall(item[2])
    if not ok then
        failed = true
        print("YONGCHANG_SMOKE: FAIL " .. tostring(errorMessage))
    end
    index = index + 1
end
"""


TRAINING_CAPTURE = {"sprint": (7.40, 12.27), "spear-painted": (3.98, 5.04), "ranged-air": (23.72, 28.62)}
CAMPAIGN_CAPTURE = {"gate-arrival": (2.13, 5.38)}
CAPTURE_WINDOWS = TRAINING_CAPTURE | CAMPAIGN_CAPTURE
CAMPAIGN_SMOKE = """
local elapsed, index, failed = 0, 1, false
local held = 0
heldAxis = function() return held end
local checks = {
    {.08, function()
        assert(campaign.mode=="brief" and arena==1)
        key("k");release("k")
        assert(campaign.mode=="play")
        p.x=rackX
        key("2")
        assert(p.w==4)
        key("i")
    end},
    {.25, function()
        assert(p.state=="idle" and not queued, "I should leave the dao idle")
    end},
    {1.16, function()
        assert(p.state=="idle")
        p.x=rackX
        key("1")
        assert(p.w==3)
        held=1
        key("d");release("d");key("d");key("j")
    end},
    {1.31, function()
        assert(p.move==motion.spear.lunge,"the campaign running J must lunge")
    end},
    {1.98, function()
        assert(p.state=="idle" and p.runDir==1)
        print("YONGCHANG_SMOKE: CAMPAIGN RACK, UNARMED FALLBACK AND LUNGE TO RUN")
    end},
    {2.13, function()
        held=0;release("d")
        reset(2,true)
        assert(#foes==2 and foes[1].raider)
        campaign.tick(8,p)
        assert(campaign.saved==1 and campaign.mode=="play")
        campaign.tick(8,p)
        assert(campaign.saved==2 and campaign.mode=="result" and #foes==2 and foes[1].raider)
        key("return");release("return")
        assert(arena==3 and campaign.mode=="brief" and #foes==2 and foes[1].raider)
        key("k");release("k")
        assert(campaign.mode=="play" and campaign.arrival>0)
    end},
    {5.19, function()
        assert(#foes==2 and foes[1].raider and not campaign.arrival and campaign.doorReady)
        local fit=math.min(D.View.size.width/960,D.View.size.height/540)
        assert(math.abs(root.scaleX-fit)<.01 and hud.layer.scaleX==1)
        p.x=campaign.doorX
    end},
    {5.40, function()
        assert(campaign.mode=="result" and #foes==2 and foes[1].raider)
        print("YONGCHANG_SMOKE: EVACUATION AND GATE PROGRESSION")
    end},
    {5.55, function()
        reset(1,true)
        p.x=rackX;key("3");release("3")
        assert(p.w==1,"take the bow from the campaign rack")
        p.x=295
        key("k");release("k");key("j");release("j")
    end},
    {5.90, function()
        local shot=shots[1]
        assert(not p.grounded and p.state=="light" and not gear[1].visible)
        assert(shot and not shot.awaitingPose and shot.v>0 and shot.y>160,"campaign bow must release from the airborne grip")
    end},
    {6.71, function()
        assert(p.grounded and p.land==0 and p.state=="idle",string.format("landing: %s / %.3f / %s",tostring(p.grounded),p.land,p.state))
        print("YONGCHANG_SMOKE: CAMPAIGN AIRBORNE BOW AND LANDING")
    end},
    {6.75, function()
        for stage=2,3 do
            reset(stage)
            render()
            key("escape");release("escape")
            assert(hud.open() and campaign.mode=="brief")
            key("down");release("down")
            key("return");release("return")
            assert(arena==stage and not hud.open() and campaign.mode=="play",
                "only the current level restart should be selectable")
        end
        assert(#foes==2 and foes[1].raider and not campaign.arrival)
        print("YONGCHANG_SMOKE: KEYBOARD RESTARTS FOR CAMPAIGN STAGES TWO AND THREE")
        print("YONGCHANG_SMOKE: PASS")
    end},
}
local function smoke(dt)
    if failed then return end
    elapsed=elapsed+dt
    local item=checks[index]
    if not item or elapsed<item[1] then return end
    local ok,errorMessage=pcall(item[2])
    if not ok then failed=true;print("YONGCHANG_SMOKE: FAIL "..tostring(errorMessage)) end
    index=index+1
end
"""

CAPTURE_CODE = """
local nextCapture, captureCount, pending, captureDone = captureAfter, 0, false, false
local function record(t)
    if captureDone or pending or t < nextCapture then return end
    if t >= captureEnd then
        captureDone = true
        print("YONGCHANG_CAPTURE: DONE " .. captureCount)
        return
    end
    local filename = string.format("%s/%06d-%05d.png", captureFolder, captureCount, math.floor(t * 1000))
    pending = D.Director:captureGameAsync(filename, function(success)
        pending = false
        if success then
            captureCount = captureCount + 1
        else
            print("YONGCHANG_CAPTURE: FAIL " .. filename)
            captureDone = true
        end
    end)
    if pending then nextCapture = t + .09 end
end
"""


def stage_scenario(destination, record, sequence, campaign):
    game = destination / "Game"
    game.mkdir()
    scene = "main.lua" if campaign else "training.lua"
    script = (PROJECT / "Game" / scene).read_text(encoding="utf-8")
    scheduler = "root:schedule(function(dt)"
    frame = "    if root.visible then render(dt) end" if campaign else "    render()"
    render_tick = frame + (";return false\nend)" if campaign else "\n    return false\nend)")
    if script.count(scheduler) != 1 or script.count(render_tick) != 1:
        raise RuntimeError(f"The frame callback in {scene} changed. Update the smoke test hook.")
    hooks = CAMPAIGN_SMOKE if campaign else SMOKE_CODE
    record_tick = ""
    capture_setup = ""
    slow_tick = ""
    if record:
        captures = destination / "frames"
        captures.mkdir()
        folder = json.dumps(captures.as_posix(), ensure_ascii=False)
        start, end = CAPTURE_WINDOWS[sequence]
        hooks += f"\nlocal captureFolder = {folder}\nlocal captureAfter, captureEnd = {start}, {end}\n" + CAPTURE_CODE
        record_tick = "    record(elapsed)\n"
        capture_setup = 'assert(Dora.Director:beginGameCapture(), "unable to begin capture")\n'
        # PNG capture is asynchronous and accepts one outstanding request.
        # Run this portion of the simulation slower to sample more game poses.
        slow_tick = "\n    if elapsed >= captureAfter and elapsed < captureEnd then dt = dt * .32 end"
    script = script.replace(scheduler, hooks + "\n" + scheduler + slow_tick)
    script = script.replace(render_tick, frame + "\n    smoke(math.min(dt,.1))\n" + record_tick + "    return false\nend)")
    if campaign:
        script = script.replace("local campaignBattle\n", "createBattle()\nlocal campaignBattle\n")
    (game / "runtime-smoke.lua").write_text(script, encoding="utf-8")
    original = json.dumps(PROJECT.as_posix(), ensure_ascii=False)
    (destination / "init.lua").write_text(
        'local Content = require("Content")\n'
        f"Content:insertSearchPath(1, {original})\n"
        'Content:insertSearchPath(1, require("Path"):getScriptPath(...))\n'
        + capture_setup +
        'require("Game.runtime-smoke")\n',
        encoding="utf-8",
    )


def export_slow_motion(folder, target, sequence):
    from PIL import Image

    paths = sorted(folder.glob("*.png"))
    times = [int(path.stem.split("-")[1]) for path in paths]
    start, end = CAPTURE_WINDOWS[sequence]
    span = end - start
    if len(paths) < span * 8 or times[-1] - times[0] < span * 900:
        raise RuntimeError(f"Not enough coverage in the {len(paths)} captured game frames")
    frames = []
    for path in paths:
        with Image.open(path) as capture:
            capture.thumbnail((800, 450), Image.Resampling.LANCZOS)
            frames.append(capture.convert("RGB").quantize(colors=128))
    durations = [(b - a) * 10 for a, b in zip(times, times[1:])]
    durations.append(900)
    frames[0].save(target, save_all=True, append_images=frames[1:], duration=durations, loop=0)
    print(f"Saved {len(frames)} runtime frames at 0.1× to {target}")


def run(engine, recording, sequence, campaign):
    with tempfile.TemporaryDirectory(prefix="yongchang-runtime-") as temp:
        staged = Path(temp)
        stage_scenario(staged, recording is not None, sequence, campaign)
        log = staged / "runtime.log"
        output = ""
        with log.open("wb") as stream:
            process = subprocess.Popen(
                [str(engine), "--asset", str(staged)], cwd=engine.parent,
                stdout=stream, stderr=subprocess.STDOUT,
            )
            try:
                deadline = time.monotonic() + (55 if recording is not None else 50)
                while time.monotonic() < deadline:
                    output = log.read_text(encoding="utf-8", errors="replace")
                    if any(fault in output for fault in ("[error]", "DrawNode.drawPolygon requires",
                                                        "DrawNode.drawPolygon could not triangulate")):
                        break
                    if "YONGCHANG_SMOKE: PASS" in output and (
                        recording is None or "YONGCHANG_CAPTURE: DONE" in output
                    ):
                        for line in output.splitlines():
                            if "YONGCHANG_SMOKE:" in line:
                                print(line)
                        if recording is not None:
                            export_slow_motion(staged / "frames", recording, sequence)
                        return
                    if "YONGCHANG_SMOKE: FAIL" in output or "YONGCHANG_CAPTURE: FAIL" in output or process.poll() is not None:
                        break
                    time.sleep(.2)
            finally:
                if process.poll() is None:
                    process.terminate()
                    process.wait(timeout=5)
        raise RuntimeError("Dora SSR smoke test did not pass\n" + "\n".join(output.splitlines()[-60:]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    installed = Path(os.environ.get("LOCALAPPDATA", ".")) / "Programs" / "Dora SSR" / "Dora.exe"
    parser.add_argument("--engine", type=Path, default=Path(os.environ.get("DORA_EXE", installed)))
    parser.add_argument("--record", type=Path, help="Write a gameplay sequence as a slow-motion GIF")
    parser.add_argument("--sequence", choices=tuple(CAPTURE_WINDOWS), default="sprint",
                        help="Choose the gameplay sequence to record")
    parser.add_argument("--campaign", action="store_true", help="Run the campaign checks")
    options = parser.parse_args()
    if not options.engine.is_file():
        parser.error("Dora.exe is missing. Pass --engine or set DORA_EXE.")
    if options.record:
        available = CAMPAIGN_CAPTURE if options.campaign else TRAINING_CAPTURE
        if options.sequence not in available:
            parser.error("Choose a sequence for this mode: " + ", ".join(available))
    run(options.engine.resolve(), options.record, options.sequence, options.campaign)


if __name__ == "__main__":
    main()
