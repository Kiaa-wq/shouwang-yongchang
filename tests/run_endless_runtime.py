"""Exercise the endless combat, wave director and campaign isolation in a disposable Dora project."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

PROJECT = Path(__file__).resolve().parents[1]

TITLE = '''
D.thread(function()
    D.sleep(2.3)
    local audit=require("Game.endless-audit")
    audit.checkSaves()
    assert(mode=="home" and story.visible and endless.visible and camp.visible and not newGame.visible)
    if audit.entries==0 then audit.capture("首页-三个入口") end
    title:emit("KeyDown","return")
    title:emit("KeyDown","return")
    assert(mode=="story" and newGame.visible and loadGame.visible and not endless.visible)
    title:emit("KeyUp","return")
    if audit.entries==0 then audit.capture("首页-剧情选择") end
    newGame:emit("Tapped")
    assert(mode=="new" and slotButtons[3].visible)
    slotButtons[2]:emit("Tapped");assert(overwrite==2 and not selected)
    assert(saves.read(2).page==3)
    back:emit("Tapped");loadGame:emit("Tapped")
    assert(mode=="load" and not endless.visible)
    slotButtons[3]:emit("Tapped");assert(not selected and not saves.read(3))
    if audit.entries==0 then audit.capture("首页-剧情存档") end
    title:emit("KeyDown","escape");assert(mode=="story" and focus.current()==loadGame)
    title:emit("KeyDown","escape");assert(mode=="home" and focus.current()==story)
    if audit.trained then
        assert(not saves.read(1) and saves.read(2).page==3 and not saves.read(3))
        story:emit("Tapped");newGame:emit("Tapped");slotButtons[1]:emit("Tapped")
    elseif audit.finished then camp:emit("Tapped") else endless:emit("Tapped") end
end)
'''

LOBBY = '''
D.thread(function()
    D.sleep(2.3)
    if saved then store.data=assert(require("Game.endless-profile").open(store.dir).data) end
    local turn=require("Game.endless-page-turn")
    local function waitForPage()
        assert(turn.busy())
        repeat D.sleep(0) until not turn.busy()
    end
    talentNode:emit("Tapped");waitForPage();assert(training.visible and not main.visible)
    root:emit("KeyDown","escape");waitForPage();assert(main.visible and not training.visible)
    if not saved then
        for _=1,#weapons do
            weaponNode:emit("Tapped")
            assert(weaponsDrawn[weapons[weaponIndex]].visible)
        end
        assert(weaponIndex==1)
    end
    for _,sz in ipairs({D.Size(960,540),D.Size(800,600)}) do
        D.App.winSize=sz;D.sleep(.3);layout()
        assert(math.abs(root.scaleX-math.min(D.View.size.width/1672,D.View.size.height/941))<.001)
        require("Game.endless-audit").capture("大厅")
        journalNode:emit("Tapped");waitForPage();assert(journal.panel.visible)
        root:emit("KeyDown","d");root:emit("KeyDown","return");waitForPage()
        root:emit("KeyDown","escape");waitForPage();assert(not journal.panel.visible)
    end
    print("ENDLESS: lobby, journal navigation, 16:9 and 4:3 layout PASS")
    root:emit("KeyDown","return")
end)
'''

BATTLE = '''
if run then
    local audit=require("Game.endless-audit")
    local function visit(i)
        local town=assert(run.town)
        local target=({1120,835,1340,1710,2150,120})[i]
        local direction=town.x<target and "d" or "a"
        key(direction)
        for n=1,110 do
            local remaining=math.abs(town.x-target)
            if remaining<1 then break end
            town:tick(math.min(.1,remaining/290))
        end
        root:emit("KeyUp",direction);assert(town.near==i)
        key("f");root:emit("KeyUp","f");assert(town.page==i)
    end
    audit.entries=audit.entries+1
    if audit.entries==1 then
        assert(run.wave==1 and run.kills==0 and #foes==0 and p.hp==100)
    elseif audit.entries==2 then
        assert(run.wave==6 and run.runId==audit.id and run.completed==5 and run.kills==17)
        assert(arena==3 and p.w==6 and p.hp==41 and p.maxhp==120)
        assert(run.survival.wallet.balance==audit.savedCoins and audit.savedCoins>0)
        assert(run.survival.shield==12 and run.survival.counts[4]==1 and run.growth.evolved[1])
        assert(run.growth.xp==9 and #foes==1 and foes[1].hp==37 and #run.survivalView.drops==1)
        print("ENDLESS: living save to lobby and resume, enemy HP, map, build, inventory and shield PASS")
    else
        local cp=audit.townSnapshot
        assert(run.screen=="town" and run.runId==audit.id and run.town.x==cp.townX)
        assert(run.wave==5 and run.survival.wallet.balance==cp.wallet.balance and p.hp==cp.player.hp)
        assert(math.abs(run.survival.shield-cp.survival.shield)<1e-6 and math.abs(run.stats.elapsed-cp.stats.elapsed)<1e-6,
            ("town resume: shield %.12f / %.12f, elapsed %.12f / %.12f"):format(run.survival.shield,cp.survival.shield,run.stats.elapsed,cp.stats.elapsed))
        visit(6);key("return");release("return")
        assert(run.wave==6 and not run.screen)
        print("ENDLESS: town save, return through lobby, same run, position, rewards and wave 6 PASS")
    end
    assert(require("Game.campaign").stage==audit.originalStage)
    local function step()
        update(1/90)
        render(1/90)
    end
    if audit.entries==1 then
        -- ECONOMY_CHECK
        -- SURVIVAL_CHECK
        do
            local P=require("Game.endless-profile")
            local dir=require("Path")(P.current().dir,"profile-probe")
            local ledger=P.open(dir)
            local id=ledger:begin()
            for w,kind in ipairs({"normal","normal","special","elite","boss"}) do
                assert(ledger:wave(id,w,kind,{wave=w,kills=w,level=2}))
                assert(not ledger:wave(id,w,kind,{}))
            end
            local recovered=P.open(dir)
            assert(not recovered.data.active and recovered.data.history[1].reason=="中断")
            local bank=recovered.data.crystals
            assert(bank==125 and recovered.data.unlocks.bulwark and recovered:buy("defense"))
            assert(recovered.data.crystals==bank-30 and not recovered:finish(id,"重复"))
            local second=recovered:begin()
            assert(second>id and recovered:finish(second,"主动返回"))
            local file=recovered:file(recovered.data.revision%2)
            assert(D.Content:save(file,"{"))
            local fallback=P.open(dir)
            assert(fallback.data.defense==1 and fallback.data.crystals==bank-30 and not fallback.data.active)
            print("ENDLESS: currency, talents, milestones, duplicate claims, interrupted run and damaged slot recovery PASS")
        end
        local function pick()
            while run.screen=="upgrade" or run.screen=="martial" do
                if run.screen=="martial" then
                    key("return");release("return")
                else
                    local cards=run.cards
                    assert(#cards==3 and cards[1].id~=cards[2].id and cards[2].id~=cards[3].id and cards[1].id~=cards[3].id)
                    local wait=run.wait;update(.5);assert(run.wait==wait)
                    key("return");release("return")
                    key("return");release("return")
                    render(.16)
                end
            end
        end
        run.growth:gain(47)
        assert(run.growth.pending==2 and run.growth.xp==1)
        update(1/90)
        local originalHand=run.cards
        key("escape");assert(run.screen=="paused" and run:saveLiving())
        local ledger=require("Game.endless-profile").open(run.store.dir)
        local cp=ledger.data.active.checkpoint
        assert(cp.screen=="upgrade" and cp.growth.pending==2)
        key("escape");assert(run.cards==originalHand)
        require("Game.endless-checkpoint").restore(run,cp,field.enterMap,field.spawnEnemy)
        for i,c in ipairs(originalHand) do assert(run.cards[i].id==c.id) end
        pick();assert(#run.growth.history==2)
        reset(2,true)
        local recipes=require("Game.endless-weapons")
        for _,wid in ipairs({3,4,6}) do
            p.w=wid
            run.growth.levels[recipes.rules[wid].id]=2
            assert(recipes.reward(run.growth)==wid)
            run.growth.evolved[wid]=true
            local first=field.spawnEnemy("saber",p.x+40)
            local second=field.spawnEnemy("saber",p.x+75)
            local far=field.spawnEnemy("saber",p.x+650)
            damage(first,p,1)
            assert(first.hp<first.maxhp and second.hp<second.maxhp and far.hp==far.maxhp and #fx>0)
            render(1/90);field.withdraw()
        end
        p.w=1;run.growth.evolved[1]=true;key("j")
        local twin=false
        for _=1,100 do step();if #shots==2 then twin=shots[2].extraArrow and shots[2].y~=shots[1].y;break end end
        assert(twin,"evolved bow must release two separate arrows")
        print("ENDLESS: growth overflow, three cards, four weapon evolutions and bounded secondary hits PASS")
        reset(2,true)
        for i,w in ipairs({3,4,1,6}) do key(tostring(i));assert(p.w==w) end
        key("escape");local wait=run.wait
        for _=1,50 do step() end
        assert(run.wait==wait and run.screen=="paused")
        key("return");assert(not run.screen)
        local nextWave=1
        for frame=1,22000 do
            local enemy=foes[1]
            if enemy and p.state=="idle" then
                p.dir=enemy.x>=p.x and 1 or -1
                key("j")
            end
            step()
            pick()
            if run.completed==nextWave then
                assert(run.kills==({1,3})[nextWave])
                print("ENDLESS: cleared "..nextWave.." kills="..run.kills.." hp="..p.hp)
                nextWave=nextWave+1
            end
            if run.completed==2 then break end
            assert(not run.screen,"test fighter fell before wave three")
        end
        assert(run.completed==2,"waves stalled")
        -- WAVES_CHECK
        assert(run.survival.total>0)
        for _=1,18000 do step();pick();if run.screen=="lost" then break end end
        assert(p.hp==0 and run.screen=="lost" and run.wave==12)
        assert(run.result.cause~="—" and run.result.damage["火铳"]>0 and run.result.seconds>0)
        assert(run.result.bosses==2 and run.result.earned>0 and #run.result.build>0 and run.detail.visible)
        assert(run.survival.wallet.balance==0 and run.result.coins>0)
        assert(run.survival.total==0 and #run.survivalView.drops==0)
        key("return")
        assert(run.wave==1 and run.completed==0 and run.kills==0 and p.hp==100 and run.survival.wallet.balance==0)
        assert(#foes==0 and #shots==0 and #fallenRaiders==0 and not run.screen)
        print("ENDLESS: defeat, restart and cleanup passed")
        -- STRESS_CHECK
    end
    D.thread(function()
        D.sleep(2.3)
        -- LIVE_FRAME_CHECK
        -- CARD_UI_CHECK
        -- STREET_CHECK
        if audit.entries==1 then
            reset(2,true)
            run:startWave(6);field.enterMap(run.plan.map)
            for i,kind in ipairs({"normal","normal","special","elite","boss"}) do
                assert(run.store:wave(run.runId,i,kind,{}))
            end
            run.completed=5;run.kills=17;run.index=2;run.wait=3;run.growth.xp=9
            run.survival:setLevel("health",2);p.hp=41;p.w=6;run.growth.evolved[1]=true
            run.survival.shield=12;run.survival:give(4)
            field.spawnEnemy("bow",p.x+250).hp=37;run.survivalView:drop(1,p.x+140)
            require("Game.endless-economy").kill(run.survival,{kind="bow",waveSpawn=6,hp=0},2,6)
            audit.savedCoins=run.survival.wallet.balance
            audit.id=run.runId
            run:show("paused")
            local write=run.store.save
            run.store.save=function() return false end
            run.menuButtons[2]:emit("Tapped");assert(not run.leaving and run.screen=="paused")
            run.store.save=write
            assert(run:saveLiving())
            local loaded=require("Game.endless-profile").open(run.store.dir)
            assert(loaded.data.active.id==audit.id and loaded.data.active.checkpoint.player.hp==41)
            -- Load the disk-decoded object through the normal lobby on re-entry.
            run:show(nil)
        end
        if audit.entries==2 then
            require("Game.endless-checkpoint").restore(run,audit.townSnapshot,field.enterMap,field.spawnEnemy)
            key("escape")
            local write=run.store.save
            run.store.save=function() return false end
            key("return");root:emit("KeyUp","return")
            assert(not run.leaving and run.town.page=="pause")
            run.store.save=write;key("return")
            return
        end
        key("escape");key("d")
        if audit.entries==3 then key("d");audit.finished=true end
        key("return")
    end)
end
'''

AUDIT = '''
local campaign=require("Game.campaign")
local audit={entries=0,originalStage=campaign.stage}
local before={}
local names={"yongchang-slot-1.json","yongchang-slot-2.json","yongchang-slot-3.json","yongchang-campaign-clear.txt"}
local function contents(name)
    local path=require("Path")(Dora.Content.writablePath,name)
    return Dora.Content:exist(path) and Dora.Content:load(path) or false
end
for _,name in ipairs(names) do before[name]=contents(name) end
function audit.checkSaves()
    for _,name in ipairs(names) do assert(contents(name)==before[name],name) end
    assert(campaign.stage==audit.originalStage)
end
return audit
'''

CAPTURE = '''
function audit.capture(name)
    local dir=CAPTURE_DIR
    if not dir then return end
    local turn=package.loaded["Game.endless-page-turn"]
    while turn and turn.busy() do Dora.sleep(0) end
    assert(Dora.Director:beginGameCapture())
    Dora.sleep(.10)
    local done,ok=false,false
    assert(Dora.Director:captureGameAsync(dir.."/"..name..".png",function(result) done=true;ok=result end))
    while not done do Dora.sleep(.02) end
    Dora.Director:endGameCapture();assert(ok)
end
'''

LIVE_FRAMES = '''
if audit.entries==1 then
    run:startWave(101);field.enterMap(run.plan.map);run.survival.shield=1e7
    for i=1,4 do field.spawnEnemy(i==2 and "gun" or "bow",p.x+180+i*40) end
    for i=1,24 do run.survivalView:drop(i%4+1,p.x+80+i*8) end
    audit.capture("高波战斗")
    run.growth:gain(run.growth:need());D.sleep(.20)
    assert(run.screen=="upgrade");audit.capture("强化选择");key("return");release("return")
    local intervals={}
    local last=D.App.runningTime
    for frame=1,600 do
        if frame%42==0 and p.state=="idle" then key("j") end
        D.sleep(0)
        local now=D.App.runningTime;intervals[frame]=(now-last)*1000;last=now
    end
    table.sort(intervals)
    print(("ENDLESS: LIVE wave=101 samples=600 frame_p50_ms=%.2f frame_p95_ms=%.2f frame_p99_ms=%.2f")
        :format(intervals[300],intervals[570],intervals[594]))
    reset(2,true)
end
'''

def run():
    engine = Path(os.environ.get("DORA_TEST_ENGINE", PROJECT / "Dora SSR/Dora.exe"))
    with tempfile.TemporaryDirectory(prefix="yongchang-endless-") as temp:
        stage = Path(temp)
        game = stage / "Game"
        game.mkdir()
        capture_dir = os.environ.get("DORA_ENDLESS_CAPTURE")
        (stage / "profile-probe").mkdir()
        for name, anchor, probe in [
            ("title", "title:schedule(layout)", TITLE),
            ("endless-lobby", "root:schedule(layout)", LOBBY),
            ("main", "root:schedule(function(dt)", BATTLE),
            ("training", "return hud", '''
Dora.thread(function()
    Dora.sleep(2.3)
    local audit=require("Game.endless-audit")
    audit.checkSaves();audit.trained=true
    hud.toggle();hud.key("right");hud.key("return")
end)
'''),
            ("story-reader", "    return root", '''
    assert(page==1 and line==1 and options.slot==1)
    assert(require("Game.save-slots").read(1).page==1)
    require("Game.endless-audit").checkSaves()
    print("ENDLESS: training, story, save isolation PASS")
    print("ENDLESS: PASS")
'''),
        ]:
            text = (PROJECT / "Game" / (name + ".lua")).read_text("utf-8")
            assert text.count(anchor) == 1, name
            if name == "main":
                if os.environ.get("DORA_STREET_TEST") == "1":
                    axis = "local function heldAxis()"
                    assert text.count(axis) == 1
                    text = text.replace(axis, axis + "\n    if field.testAxis then return field.testAxis end")
                    text = text.replace(anchor, anchor + "\n    if field.testStill then return false end")
                    probe = probe.replace("-- STREET_CHECK", (PROJECT / "tests/endless_street.lua").read_text("utf-8"))
                if os.environ.get("DORA_CARD_UI") == "1":
                    probe = probe.replace("-- CARD_UI_CHECK", (PROJECT / "tests/endless_card_ui.lua").read_text("utf-8"))
                # The martial fixture registers temporary combat effects and writes a draft save.
                # Give it its own game process and profile, separate from the lobby-resume suite.
                martial_suites = {"1": "endless_martial.lua", "combat": "endless_martial_combat.lua",
                                  "spear": "endless_spear_route.lua"}
                file = martial_suites.get(os.environ.get("DORA_MARTIAL_TEST"))
                if file:
                    suite = (PROJECT / "tests" / file).read_text("utf-8")
                    if file != "endless_martial.lua":
                        text = text.replace(anchor, anchor + "\n    if field.testStill then return false end")
                    probe = ('if run then D.thread(function() D.sleep(.8); '
                             'local audit=require("Game.endless-audit");audit.entries=1\n'
                             + suite + '\nprint("ENDLESS: PASS") end) end')
                checks = (PROJECT / "tests/endless_survival.lua").read_text("utf-8")
                probe = probe.replace("-- ECONOMY_CHECK", (PROJECT / "tests/endless_economy.lua").read_text("utf-8"))
                probe = probe.replace("-- SURVIVAL_CHECK", checks)
                probe = probe.replace("-- WAVES_CHECK", (PROJECT / "tests/endless_waves.lua").read_text("utf-8"))
                if os.environ.get("DORA_ENDLESS_STRESS") == "1":
                    probes = ("endless_balance.lua", "endless_stress.lua")
                    probe = probe.replace("-- STRESS_CHECK", "\n".join((PROJECT / "tests" / f).read_text("utf-8") for f in probes))
                    probe = probe.replace("-- LIVE_FRAME_CHECK", LIVE_FRAMES)
            (game / (name + ".lua")).write_text(text.replace(anchor, probe + "\n" + anchor), "utf-8")
        capture = CAPTURE.replace("CAPTURE_DIR", json.dumps(capture_dir, ensure_ascii=False) if capture_dir else "nil")
        (game / "endless-audit.lua").write_text(AUDIT.replace("return audit", capture + "\nreturn audit"), "utf-8")
        profile = (PROJECT / "Game/endless-profile.lua").read_text("utf-8")
        (game / "endless-profile.lua").write_text(profile.replace("Dora.Content.writablePath", json.dumps(stage.as_posix())), "utf-8")
        saves = (PROJECT / "Game/save-slots.lua").read_text("utf-8")
        assert saves.count("Dora.Content.writablePath") == 1
        (game / "save-slots.lua").write_text(
            saves.replace("Dora.Content.writablePath", json.dumps(stage.as_posix())), "utf-8")
        (stage / "yongchang-slot-2.json").write_text('{"slot":2,"phase":"story","page":3}', "utf-8")
        original = json.dumps(PROJECT.as_posix(), ensure_ascii=False)
        (stage / "init.lua").write_text(
            'local c=require("Content")\nc:insertSearchPath(1,' + original + ')\n'
            'c:insertSearchPath(1,require("Path"):getScriptPath(...))\nrequire("Game.title")', "utf-8")
        log = stage / "runtime.log"
        with log.open("wb") as stream:
            process = subprocess.Popen([str(engine), "--asset", str(stage)], cwd=engine.parent,
                                       stdout=stream, stderr=subprocess.STDOUT)
            try:
                deadline = time.monotonic() + (210 if os.environ.get("DORA_ENDLESS_STRESS") == "1" else 120)
                while time.monotonic() < deadline:
                    data = log.read_text("utf-8", errors="replace")
                    if "[error]" in data or process.poll() is not None:
                        break
                    if "ENDLESS: PASS" in data:
                        print("\n".join(line for line in data.splitlines() if "ENDLESS:" in line or "SURVIVAL:" in line))
                        return
                    time.sleep(.2)
                raise RuntimeError(data[-3500:])
            finally:
                if process.poll() is None:
                    process.terminate()
                process.wait(timeout=5)

if __name__ == "__main__":
    run()
