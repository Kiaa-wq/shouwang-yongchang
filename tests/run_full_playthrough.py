"""Run the title, training menu, all 46 story pages, eight battles, and ending in Dora SSR."""
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time
from run_story_battles import PROJECT, instrument

def stage(project, captures):
    game=project/'Game'
    game.mkdir()
    instrument(game)
    scene=game/'main.lua'
    battle=scene.read_text(encoding='utf-8')
    anchor='    if root.visible then render(dt) end;return false'
    assert battle.count(anchor)==1
    scene.write_text(battle.replace(anchor,'''    if root.visible then render(dt) end
    if active and story.t>=1 then
        local test=require("Game.playthrough-driver")
        if story.id=="patrol" then
            for _,foe in ipairs(foes) do
                if foe.hp>0 and story.loadout.patrolEarned<45 then foe.hp=1;damage(foe,p,1) end
            end
            story.nextWave=story.t
            if story.loadout.patrolEarned==45 then key("x") end
        end
        if story.id=="B" then assert(p.w==4 and p.maxhp==12,"market loadout missing") end
        local name="battle-"..story.id
        if not test.busy and not test.captured[name] then test.capture(name) end
    end
    return false'''),encoding='utf-8')
    def copy_with(name, anchor, extra):
        source=(PROJECT/'Game'/name).read_text(encoding='utf-8')
        assert source.count(anchor)==1,(name,anchor)
        (game/name).write_text(source.replace(anchor,extra),encoding='utf-8')

    copy_with('title.lua','title:schedule(layout)', '''
local test=require("Game.playthrough-driver")
test.title=test.title+1
print("FLOW TITLE "..test.title)
local age,fired=0,false
title:schedule(function(dt)
    age=age+dt
    if age>.35 and not fired then
        fired=true
        if test.title==1 then camp:emit("Tapped")
        elseif test.title==2 then
            story:emit("Tapped");newGame:emit("Tapped");slotButtons[1]:emit("Tapped")
            if not selected then slotButtons[1]:emit("Tapped") end
        else print("FLOW PASS") end
    end
    return layout(dt)
end)''')
    copy_with('training.lua','root:schedule(function(dt)','''
local age,stage=0,0
root:schedule(function(dt)
    age=age+dt
    if age>.18*(stage+1) then
        stage=stage+1
        if stage<=4 then
            key(({"2","3","4","5"})[stage])
            assert(p.w==({3,4,1,6})[stage])
            print("FLOW TRAINING "..stage)
        elseif stage==6 then key("escape")
        elseif stage==7 then key("right")
        elseif stage==8 then key("return");return true end
    end''')
    copy_with('story-reader.lua','    root:schedule(function(dt)','''
    local test=require("Game.playthrough-driver")
    local timer,lastLogged=0,-1
    root:schedule(function(dt)
        dt=math.min(.25,dt*8)
        timer=timer+dt
        if lastLogged~=page then
            lastLogged=page;print("FLOW PAGE "..page)
        end
        if test.busy then return false end
        local captureAge=(page==42 or page==45) and 2.5 or 1.3
        if age>=captureAge and not test.captured[page] then
            test.capture(page)
        elseif timer>=.50 and age>=captureAge+.10 then
            timer=0
            if chat() and chatLine==0 then root:emit("KeyUp",page%2==0 and "1" or "2")
            elseif choosing() then root:emit("KeyUp",#options.choices==1 and "1" or "2")
            elseif page==40 and gate<1 then root:emit("KeyDown","Down")
            else root:emit("KeyDown","Space");root:emit("KeyUp","Space") end
            if ended then return true end
        end''')
    copy_with('story-flow.lua','        elapsed=elapsed+dt','''        elapsed=elapsed+dt
        if elapsed>.60 then
            print("FLOW ENDING")
            root:emit("KeyUp","Return")
            return true
        end''')
    copy_with('story-town.lua','        local scale=math.min',"""        if require("Game.tide-transition").busy() then return false end
        if state==0 then
            root:emit("KeyUp","Return");assert(state==0)
            if act==1 and answer==0 then
                if not bag.tutorialReturned then
                    assert(bag.coins==30 and bag.packSlots==1 and townGoal():find("Tab"))
                    root:emit("KeyDown","tab");root:emit("KeyDown","2")
                    root:emit("KeyDown","2");root:emit("KeyDown","tab")
                    assert(bag.packSlots==2 and bag.coins==0 and townGoal():find("0/45"))
                    hero.x=questX;input("f");assert(state==0)
                    hero.x=gateGuard.x;input("f");assert(state==8)
                    reveal(count);input("1")
                    return false
                end
                assert(bag.patrolEarned==45 and townGoal():find("铁匠铺"))
                local function buy(x,index)
                    hero.x=x;root:emit("KeyUp","f");assert(state==5);root:emit("KeyUp","Return")
                    root:emit("KeyUp","1");assert(state==7)
                    root:emit("KeyUp",tostring(index));root:emit("KeyUp","Return")
                    root:emit("KeyUp","Escape");assert(state==0)
                end
                local start=bag.coins
                buy(stalls[1].x,1);assert(not bag.owned[4] and bag.coins==start)
                buy(stalls[3].x,1);buy(stalls[3].x,1);assert(bag.iron==2 and bag.coins==start-12)
                buy(stalls[3].x,2);buy(stalls[3].x,3);assert(bag.wood==1 and bag.thread==1)
                buy(stalls[1].x,1);assert(bag.equipped==4 and bag.iron==0)
                buy(stalls[2].x,1);assert(#bag.food==1 and bag.coins==start-24)
                assert(townGoal()=="去右侧港口，与乡兵交谈")
            elseif act==2 then assert(bag.owned[4] and #bag.food==0) end
            hero.x=questX;root:emit("KeyUp","f")
        elseif shown<count then root:emit("KeyUp","Return")
        elseif state==1 and answer==0 then
            root:emit("KeyUp","2");assert(state==3);root:emit("KeyUp","Return");assert(state==3)
            root:emit("KeyUp","Return");assert(state==0)
            answer=1
        elseif state==1 then root:emit("KeyUp","1")
        elseif state==2 then print("FLOW TOWN "..act);root:emit("KeyUp","Return");return true end
        local scale=math.min""")
    flow=game/'story-flow.lua'
    source=flow.read_text(encoding='utf-8')
    anchor='if onDone then onDone() else ending() end'
    assert source.count(anchor)==1
    flow.write_text(source.replace(anchor,'''
            assert(table.concat(session.choices,",")=="2,1,2","wall plans were not carried to the ending")
            for i=65,72 do assert(session.outcomes[string.char(i)].id==string.char(i)) end
            if onDone then onDone() else ending() end
        '''), encoding='utf-8')
    directory=json.dumps(captures.as_posix(),ensure_ascii=False)
    (game/'playthrough-driver.lua').write_text('local folder='+directory+'\n'+'''
local T={title=0,captured={},busy=false}
function T.capture(page)
    T.busy=true
    if not Dora.Director:captureGameAsync(folder.."/"..page..".png",function(ok)
        assert(ok);T.captured[page]=true;T.busy=false
    end) then T.busy=false end
end
return T''',encoding='utf-8')
    slots=(PROJECT/"Game/save-slots.lua").read_text("utf-8")
    (game/"save-slots.lua").write_text(slots.replace("Dora.Content.writablePath",json.dumps(project.as_posix(),ensure_ascii=False)),"utf-8")
    paths=json.dumps(PROJECT.as_posix(),ensure_ascii=False)
    (project/'init.lua').write_text('local C=require("Content")\nC:insertSearchPath(1,'+paths+')\nC:insertSearchPath(1,require("Path"):getScriptPath(...))\nassert(Dora.Director:beginGameCapture())\nrequire("Game.title")',encoding='utf-8')

def run():
    engine=Path(os.environ.get('DORA_EXE',Path(os.environ['LOCALAPPDATA'])/'Programs/Dora SSR/Dora.exe'))
    with tempfile.TemporaryDirectory(prefix='yongchang-playthrough-') as temp:
        project=Path(temp)
        captures=project/'screens'
        captures.mkdir()
        stage(project,captures)
        logfile=project/'runtime.log'
        with logfile.open('wb') as stream:
            proc=subprocess.Popen([str(engine),'--asset',str(project)],cwd=engine.parent,stdout=stream,stderr=subprocess.STDOUT)
            try:
                deadline=time.monotonic()+240
                while time.monotonic()<deadline:
                    time.sleep(.25)
                    log=logfile.read_text(encoding='utf-8',errors='replace')
                    if '[error]' in log or proc.poll() is not None or 'FLOW PASS' in log:break
                pages=[int(n) for n in re.findall(r'FLOW PAGE (\d+)',log)]
                battles=re.findall(r'BATTLE: RESULT ([A-H])',log)
                assert re.findall(r'FLOW TOWN (\d+)',log)==[str(i) for i in range(1,11)],log[-3500:]
                assert pages==list(range(1,40))+list(range(42,47)) and battles==list('ABCDEFGH') and 'FLOW PASS' in log,(pages,battles,log[-3500:])
                assert all((captures/f'{n}.png').is_file() for n in range(1,47))
                assert all((captures/f'battle-{id}.png').is_file() for id in 'ABCDEFGH')
                if dest:=os.environ.get('YONGCHANG_REVIEW_CAPTURES'):
                    from shutil import copytree
                    copytree(captures,dest,dirs_exist_ok=True)
                print('PASS: training slots 1–5, all 46 pages captured, A–H results, H retry, ending and title return')
            finally:
                if proc.poll() is None:
                    proc.terminate()
                    proc.wait(timeout=5)
if __name__=='__main__':run()
