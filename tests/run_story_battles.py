"""Exercise production battle movement, combat, timers, retry and result callbacks in Dora SSR."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time

PROJECT = Path(__file__).resolve().parents[1]
DRIVER = r"""
story.bot=story.bot or {held={},failures={},last=-1}
function story.bot.frame()
    local b=story.bot
    local id=story.id
    if not active or not id then return end
    if story.t==0 and id=="G" then assert(#foes==0,"search must start without enemies")
    elseif story.t==0 then assert(foes[1] and (id=="A" and foes[1].hp==1 or foes[1].raider),"missing encounter in "..id) end
    if story.t==0 and story.attempts==1 then b.id=nil;b.failures[id]=nil end
    if b.id~=id then b.id=id;b.last=-1;b.held={};print("BATTLE: ENTER "..id) end
    if phase=="lost" then
        b.failures[id]=(b.failures[id] or 0)+1
        print(("BATTLE: RETRY %s %.2fs hp=%d x=%.0f step=%d"):format(id,story.t,p.hp,p.x,story.step))
        assert(b.failures[id]<=3,"retry budget exhausted "..id)
        key("r");b.last=-1;return
    end
    if campaign.mode=="result" then
        print("BATTLE: RESULT "..id.." "..story.result)
        key("return");return
    end
    local target=({A=story.step==1 and 77 or 405,B=1330,D=60,E=story.step==1 and 1050 or 230})[id]
    if id=="A" and story.step==3 then key("return");return end
    if id=="C" then
        if not story.route then key(story.done[1] and "2" or "1") end
        target=story.route==1 and 1000 or (story.t%12<6 and -400 or 1550)
    elseif id=="G" then
        target=-400+math.min(story.t,35)*47
        if story.calls<3 and story.t>=story.calls*8 then key("f");release("f") end
    elseif id=="F" then target=500
    elseif id=="H" then
        assert(story.leader.maxhp==200)
        target=story.leader.x-32
    end
    local axis=target and (target>p.x+6 and 1 or target<p.x-6 and -1 or 0) or 0
    local function hold(k,on)
        if on and not b.held[k] then key(k)
        elseif not on and b.held[k] then release(k) end
        b.held[k]=on
    end
    hold("a",axis==-1);hold("d",axis==1)

    if id=="A" and story.step==1 and math.abs(p.x-77)<18 then key("1") end
    if id=="A" and story.step==2 and math.abs(p.x-405)<18 and story.t-b.last>.65 then key("j");b.last=story.t end
    if id=="C" and story.route==1 or id=="E" and story.step==1 then key("f") end

    if id=="H" and axis==0 and story.t-b.last>.68 then key("j");b.last=story.t end
end
"""
def instrument(game):
    src=(PROJECT/'Game/main.lua').read_text(encoding='utf-8')
    anchor='root:schedule(function(dt)'
    assert src.count(anchor)==1
    src=src.replace(anchor,DRIVER+'\n'+anchor)
    src=src.replace('D.Keyboard:isKeyPressed(', 'story.keyHeld(')
    src=src.replace('local function heldAxis()', 'function story.keyHeld(k) return story.bot and story.bot.held[k:lower()] end\nlocal function heldAxis()')
    src=src.replace('local remaining=math.min(dt,.1)','local remaining=.4').replace('local step=math.min(remaining,1/90);update(step);','local step=math.min(remaining,1/90);story.bot.frame();if not root.visible then break end;update(step);')
    (game/'main.lua').write_text(src,encoding='utf-8')

def run(wall_layouts=False):
    engine=Path(os.getenv('DORA_EXE',Path(os.environ['LOCALAPPDATA'])/'Programs/Dora SSR/Dora.exe'))
    with tempfile.TemporaryDirectory(prefix='yongchang-battle-') as tmp:
        dest=Path(tmp);game=dest/'Game';game.mkdir();instrument(game)
        wall_scenario="""
local game=require("Game.main")
local i=0
local function nextBattle(result)
    if result then assert(result.id=="H");print("BATTLE: CALLBACK H layout "..i.." "..result.result) end
    if i==8 then print("BATTLE: PASS");return end
    local n=i;i=i+1
    game.start("H",nextBattle,{choices={1+n//4,1+(n//2)%2,1+n%2}})
end
nextBattle()
"""
        (dest/'init.lua').write_text('local C=require("Content")\nC:insertSearchPath(1,'+json.dumps(PROJECT.as_posix(),ensure_ascii=False)+')\nC:insertSearchPath(1,require("Path"):getScriptPath(...))\n'+(wall_scenario if wall_layouts else """
local game=require("Game.main")
local i=0
local function nextBattle(result)
    if result then assert(result.id==string.char(64+i));print("BATTLE: CALLBACK "..result.id) end
    i=i+1
    if i<=8 then game.start(string.char(64+i),nextBattle,{choices={1,1,1}})
    else print("BATTLE: PASS") end
end
nextBattle()
"""),encoding='utf-8')
        log=dest/'runtime.log'
        with log.open('wb') as out:
            proc=subprocess.Popen([str(engine),'--asset',str(dest)],cwd=engine.parent,stdout=out,stderr=subprocess.STDOUT)
            try:
                deadline=time.monotonic()+100
                while time.monotonic()<deadline:
                    data=log.read_text(encoding='utf-8',errors='replace')
                    if 'BATTLE: PASS' in data:
                        print('\n'.join(l for l in data.splitlines() if 'BATTLE:' in l));return
                    if '[error]' in data or proc.poll() is not None: break
                    time.sleep(.25)
                raise RuntimeError(data[-4000:])
            finally:
                if proc.poll() is None: proc.terminate();proc.wait(timeout=5)
if __name__=='__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--wall-layouts',action='store_true')
    run(parser.parse_args().wall_layouts)
