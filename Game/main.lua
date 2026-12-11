local function createBattle(run)
local playerPoise=require("Game.player-poise")
local balance=require("Game.combat-balance")
local sprint=require("Game.sprint")
local daoEdge=require("Game.dao-edge")
local guardRule=require("Game.guard")
local motion=require("Game.motion")
local heroArt=require("Game.hero-art")
local weaponDrop=require("Game.weapon-drop")
local feedback=require("Game.combat-feedback")
local D = Dora
local V, C = D.Vec2, D.Color
local root = D.Node()
root:addTo(D.Director.entry)
local campaign=require("Game.campaign")
local story=require("Game.story-encounters")
if run then
    campaign={names=campaign.names,doorX=campaign.doorX,mode="play"}
    story={roads={},campBrazierX=story.campBrazierX}
end
local active,onComplete=false,nil
local backgrounds = {}
local saltPanTravel=0
local arenas = {}
for i,name in ipairs(campaign.names) do arenas[i]={name=name,art="stage-"..i,bounds={-915,1875}} end
arenas[1].bounds={35,925}
local exitX=881
local weapons = {
    [0]={name="空手",light="直拳",reach=48,wind=.26,finish=.64},
    {name="弓",light="快射",skill="后翻追射",reach=360,wind=.42,finish=.55,airWind=.32,airFinish=.61,shot=535,power=2},
    false, -- Retired equipment ID.
    {name="长枪", light="平刺", skill="突进刺", reach=149,wind=.26,finish=.64},
    {name="双手砍刀",light="挥砍", skill="冲锋重斩",reach=28,wind=.15,finish=.48},
    false, -- Retired equipment ID 5.
    {name="火铳",light="铳击",skill="后翻追射",reach=710,wind=.22,finish=.78,airWind=.34,airFinish=.61,shot=900,power=5}
}
for i,s in ipairs(arenas) do
    local street=D.Node();street:addTo(root);backgrounds[i]=street
    for side=(i==1 and 0 or -1),(i==1 and 0 or 1) do
        local bg=assert(D.Sprite("Game/assets/images/scenes/"..s.art..".png"));bg:addTo(street)
        local scale=540/bg.height
        local width=bg.width*scale
        if i==1 then saltPanTravel=math.max(0,width-960) end
        local center=i==3 and (campaign.doorX-.279*width+width/2) or 480
        bg.position=V(center+width*side,270)
        bg.scaleX=side==0 and scale or -scale
        bg.scaleY=scale
    end
end
local field={layer=D.Node(),martial=run and require("Game.endless-martial-combat")}
field.layer:addTo(root)
field.reeds=D.Node();field.reeds:addTo(root);field.reeds.visible=false
for i=0,16 do
    local reed=assert(D.Sprite("Game/assets/images/story-field/reed-clump.png"))
    reed.anchor=V(.5,0)
    reed.scaleY=(40+i*17%47)/reed.height
    reed.scaleX=reed.scaleY*(i%3==0 and -1 or 1)
    reed.position=V(-890+i*162+19*math.sin(i),93+i%3*4)
    reed:addTo(field.reeds)
end
field.passTorches=D.Node()
field.passTorches:addTo(root)
field.passTorches.visible=false
for _,x in ipairs({35,230,570,910,1230}) do
    local torch=assert(D.Sprite("Game/assets/images/story-field/meitou-torch.png"))
    torch.anchor=V(.5,0);torch.position=V(x,90)
    torch.scaleX,torch.scaleY=76/torch.height,76/torch.height
    torch:addTo(field.passTorches)
end
field.shipPoles=D.Node()
field.shipPoles:addTo(root)
for _,v in ipairs({{"stern-pennant",-870,134},{"deck-mast",1820,240}}) do
    local pole=assert(D.Sprite("Game/assets/images/story-field/"..v[1]..".png"))
    pole.anchor=V(.5,0)
    pole.position=V(v[2],90)
    pole.scaleX,pole.scaleY=v[3]/pole.height,v[3]/pole.height
    pole:addTo(field.shipPoles)
end
field.shipPoles.visible=false
field.forkReeds=D.Node()
field.forkReeds:addTo(root)
field.forkReeds.visible=false
do
    local flag=assert(D.Sprite("Game/assets/images/story-field/levee-flag.png"))
    flag.anchor=V(.5,0)
    flag.position=V(1720,90)
    flag.scaleX,flag.scaleY=118/flag.height,118/flag.height
    flag:addTo(field.forkReeds)
end
for i=-6,9 do
    local reed=assert(D.Sprite("Game/assets/images/story-field/reed-clump.png"))
    reed.anchor=V(.5,0)
    reed.position=V(140+i*180+35,90)
    reed.scaleX=(i%2==0 and 76 or -76)/reed.width
    reed.scaleY=(35+i*7%16)/reed.height
    reed:addTo(field.forkReeds)
end
field.brazier=assert(D.Sprite("Game/assets/images/story-field/camp-brazier.png"))
field.brazier:addTo(root)
field.brazier.anchor=V(.5,0)
field.brazier.scaleX,field.brazier.scaleY=62/field.brazier.height,62/field.brazier.height
field.brazier.position=V(story.campBrazierX,90)
field.brazier.visible=false
field.flame=assert(D.Sprite("Game/assets/images/story-field/camp-flame.png"))
field.flame:addTo(root)
field.flame.anchor=V(.5,.16)
field.flame.position=V(story.campBrazierX,143)
field.flame.visible=false
local rackX=77
local rack=require("Game.weapon-rack")(root,rackX)
local scratches=require("Game.ground-scratches")(root)
local daoInk=require("Game.dao-ink")

local trails=D.DrawNode();trails:addTo(root)
local ink=D.DrawNode();ink:addTo(root)
local opponent=require("Game.story-opponent")
local dummyStand=D.Sprite(opponent.stand);dummyStand:addTo(root);dummyStand.anchor=V(.5,0)
local dummyBody=D.Sprite(opponent.body);dummyBody:addTo(root);dummyBody.anchor=V(.5,0)
local dummyHead=D.Sprite(opponent.head);dummyHead:addTo(root);dummyHead.anchor=V(.5,0)
local dummyScale=opponent.height/(dummyStand.height+dummyBody.height+dummyHead.height-2)
for _,piece in ipairs({dummyStand,dummyBody,dummyHead}) do piece.scaleX=dummyScale;piece.scaleY=dummyScale end
local quiver=assert(D.Sprite("Game/assets/images/equipment/quiver.png"))
quiver:addTo(root);quiver.anchor=V(.5,.1)
local spearSprite=assert(D.Sprite("Game/assets/images/equipment/fort-spear.png"));
local gear={}
local droppedModels=weaponDrop.load(root)

for i,name in pairs({"bow","dao","fort-spear",daoEdge.asset,[6]="handgonne"}) do
    if i==3 then spearSprite:addTo(root);gear[i]=spearSprite else
        local sprite=assert(D.Sprite("Game/assets/images/equipment/"..name..".png"))
        sprite:addTo(root);gear[i]=sprite
    end
end

local grips={199/384,.13,.38,.10,.32,.32}
local gripReach={30,54,101,72,33,38}
local stringInk=D.DrawNode();stringInk:addTo(root)
local carriedArrow=assert(D.Sprite("Game/assets/images/equipment/arrow.png"));carriedArrow:addTo(root);carriedArrow.anchor=V(.03,.5)
local gripHeights={.5,.50,.77,daoEdge.gripY,.52,.52}
local function line(x,y,xx,yy,r,c) ink:drawSegment(V(x,y),V(xx,yy),r,C(c)) end
local function dot(x,y,r,c) ink:drawDot(V(x,y),r,C(c)) end
local function box(x,y,w,h,c)
    if w>0 and h>0 then
        ink:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},C(c))
    end
end
local function caption(x,y,size,left,control,font)
    local n=assert(D.Label(font or "Game/assets/fonts/LXGWWenKai-Regular.ttf",size))
    n:addTo(root); n.position=V(x,y)
    if left then n.anchor=V(0,.5) end
    return n
end
field.intro=require("Game.boss-intro")
field.drawIntro=field.intro.renderer(root)
field.roadSigns={}
for i,road in ipairs(story.roads) do
    local sign=caption(road[1],156,16)
    sign.visible=false;field.roadSigns[i]=sign
end
field.callText=caption(0,0,18,false,true,"Game/assets/fonts/sarasa-mono-sc-regular.ttf")
field.callText.text="王德！你在哪儿？"
field.callText.visible=false
local hud=require("Game.hud")(root,nil,nil,true)
field.bossHp=require("Game.boss-vitality")(hud.layer,run~=nil)
local inventory=require("Game.inventory")(hud.layer)
local campBag=require("Game.market-goods").ensure({})
inventory.refresh(campBag)

hud.chain=require("Game.hit-chain")(hud)
local shadeTitle=caption(0,369,36)
local shadeNote=caption(0,327,21,false,true)
local shadeMap=caption(0,442,15);shadeMap.anchor=V(1,.5)
for _,l in ipairs({shadeTitle,shadeNote,shadeMap}) do l.color3=D.Color3(0x32221b) end
local health=caption(0,444,15);health.anchor=V(1,.5)
local practicePanel=require("Game.practice-panel")(hud.layer)
local kit=caption(0,34,20,true,true,"Game/assets/fonts/sarasa-mono-sc-regular.ttf")
local banner=caption(480,369,36)
local note=caption(480,327,21,false,true)
local entryText=caption(480,292,24,false,true)
local entryStroke=caption(481,292,24,false,true)
for _,label in ipairs({entryText,entryStroke}) do
    label.text="按回车入场";label.color3=D.Color3(0xaa180e)
end
local releaseSound={[1]="bow-shoot-real",[6]="gun-shot-real"}
local sound=require("Game.audio-settings").effect
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local p,foes,fx,arena,clock,phase,kills,nextKit,freeze,queued
-- 受击慢动作：短时间放慢，再逐步恢复。
local slowT=0
local function triggerSlow(d) slowT=math.max(slowT,d) end
-- 顿帧：按 60fps 帧数配置（指南 P0-1：轻 2~3、中 3~5、重 5~8；远程 0~2），
-- 统一用浮点除法 1/60 换算，避免整数除法静默失效
local HITSTOP=1/60
local function stopFrames(n) freeze=math.max(freeze,n*HITSTOP) end
-- 屏震（打击感文档 P0-3）：trauma 模型，命中越重抖得越狠；只震世界层，不震 HUD
local shakeT=0
local function addShake(v) shakeT=math.min(1,shakeT+v) end
local function fighter(x,dir,hp,id)
    return {x=x,dir=dir,hp=hp,maxhp=hp,state="idle",t=0,step=0,w=1,id=id,wait=.8}
end
field.street=require("Game.endless-street")
local platform={left=-3000,right=-2900,height=58}
local shotArt={[1]={"arrow",43},[6]={"pellet",4.5}}
local shots={}
local bowJ=require("Game.wind-arrow")(root)
local flameJ=require("Game.flame-pellet")(root)
local raiders=require("Game.raider-runtime")
local finisher=require("Game.finisher")
local fallenRaiders={}
local enemyShot
local function reset(i,retry,silent)
    local music=require("Game.scene-music")
    field.pendingStoryMusic=active and music.encounter(story.id) or nil
    field.waitForRouteGuard=active and story.id=="D"
    if field.waitForRouteGuard then music.play("ordinary")
    elseif not active and not silent then music.play(({"ordinary","battle","boss"})[i]) end
    field.intro.cancel(field.entrance);field.entrance=nil
    finisher.stop()
    finisher.played=false
    hud.chain.reset()
    scratches.reset()
    bowJ.reset()
    flameJ.reset()
    for _,shot in ipairs(shots) do shot.sprite:removeFromParent() end
    shots={}
    raiders.clear(fallenRaiders)
    fallenRaiders={}
    raiders.clear(foes)
    enemyShot=raiders.shooter(root,shots,weapons,shotArt,sound)
    arena=i;clock=0;phase="fight";kills=0;fx={};nextKit=nil;freeze=0;queued=nil
    slowT,shakeT=0,0
    p=fighter(410,1,balance.health,0);p.w=i==1 and 0 or (campaign.weapon or 3);p.alt=0;p.vy=0;p.grounded=true;p.jumpHeld=false;p.land=0
    if active and story.loadout then
        p.maxhp=p.maxhp+story.mealBonus
        p.hp=p.maxhp
        if story.loadout.equipped then p.w=story.loadout.equipped end
    end
    if not run then campaign.begin(i,retry) end
    p.x=active and story.id=="G" and -830 or active and story.id=="E" and -865 or active and story.id=="D" and 480 or i==1 and 208 or 320
    field.camera=i==1 and 0 or p.x-480
    foes={}
    if active then story.reset() end
    if run then
        local checkpoint=run:reset(p)
        if checkpoint then
            require("Game.endless-checkpoint").restore(run,checkpoint,field.enterMap,field.spawnEnemy)
            field.camera=clamp(p.x-480,run.plan.map.camera[1],run.plan.map.camera[2])
            run.store.data.active.checkpoint=nil
        else field.enterMap(run.plan.map) end
        i=arena
    elseif i==1 then
        if active then p.w=3 end
        foes[1]=fighter(505,-1,1,1)
    elseif active and story.id=="D" then
        for _,side in ipairs({"left","right"}) do
            local dir=side=="left" and -1 or 1
            for j,kind in ipairs({"saber","bow","saber","bow"}) do
                local enemy=raiders.spawn(root,kind,480+dir*(160+j*240))
                enemy.guardSide=side
                foes[#foes+1]=enemy
            end
        end
    else
        local groups={patrol={"saber"},B={"saber"},C={},D={"saber","bow"},E={},F={},G={},H={"boss","bow"}}
        local group=active and groups[story.id] or (i==2 and groups.D or groups.H)
        for index,kind in ipairs(group) do
            local x=active and story.id=="H" and 655+(index-1)*170 or 700+(index-1)*240
            foes[index]=raiders.spawn(root,kind,x)
            if active and story.id=="H" and kind=="boss" then
                story.leader=foes[index]
                field.entrance=field.intro.start("chimu",story.leader)
            end
        end
    end
    p.relaxed=#foes>0 and 0 or 1;p.combatLean=1-p.relaxed
    for j,n in ipairs(backgrounds) do n.visible=not active and j==i end
    field.layer.visible=active
end
local function change(a,state)
    if a==p then sprint.startAttackStep(p,state) end
    -- Use the last displayed grip when an attack ends or is interrupted.
    a.gripFrom=nil
    if a.lastGrip and (state=="hurt" or state=="down" or (state=="idle" and a.move)) then
        a.gripFrom={table.unpack(a.lastGrip)}
    end
    a.punchKind=nil
    a.afterFlipShot=nil
    a.state=state;a.t=0;a.hit={};a.tailHit=nil;a.secondShot=false;a.releaseShown=false;a.move=nil;a.sounded=false;a.drawSound=false
    a.contactX,a.contactHeight,a.strikeSlope=nil,nil,nil
    a.iceDragonHit=nil
    if state=="hurt" or state=="down" then a.combo=0;sprint.interrupt(a) end
end
-- 长枪的方向招式在按下 J 时确定，收招期间也可以预输入。
local function heldAxis()
    local right=(D.Keyboard:isKeyPressed("D") or D.Keyboard:isKeyPressed("Right")) and 1 or 0
    local left=(D.Keyboard:isKeyPressed("A") or D.Keyboard:isKeyPressed("Left")) and 1 or 0
    return right-left
end
local function attackIntent(fromRun,axis)
    if p.w==4 and p.grounded and p.counterUntil and clock<p.counterUntil then
        return "daoCounter"
    end
    if p.w==0 and not p.grounded then return "airPunch" end
    if p.w==0 and not fromRun and axis~=0 then return "stride" end
    if p.w~=3 then return "light" end
    -- 空中的 J 统一出凌空斜刺。
    if not p.grounded then return "light" end
    if p.counterUntil and clock<p.counterUntil then return "counter" end
    return "light"
end
local function spearComboQueued()
    return p.w==3 and p.state=="light" and p.move and not p.move.air
        and p.grounded and queued=="light" and not nextKit
end
local stamina=require("Game.stamina")
local function initiate(action)
    if phase~="fight" or p.state~="idle" then return end
    if action~="dodge" and not heroArt.attackAvailable(p.w) then return end
    if (action=="special" or action=="lunge") and not stamina.spend(p) then return end
    p.weaponAction=(not p.grounded and "air") or (action=="lunge" and "lunge") or "attack"
    local w=weapons[p.w]
    p.shotWind=p.weaponAction=="air" and w.airWind or w.wind
    p.shotDuration=action=="special" and w.shot and .88 or (p.weaponAction=="air" and w.shot and w.airFinish) or w.finish
    sprint.beginAttack(p,action,p.queuedRunAttack)
    if active and story.id=="A" then story.tried(p.w,action=="dodge" and "Shift" or (action=="special" or action=="lunge") and "U" or not p.grounded and "AirJ" or "J") end
    if action=="dodge" then p.echoBeat=nil;p.chainUntil=0;change(p,"dodge");return end
    if p.w==0 then
        if action=="light" or action=="upper" or action=="lower" or action=="stride" or action=="runPunch" or action=="airPunch" then
            change(p,"light")
            p.punchKind=not p.grounded and "air" or action=="runPunch" and "run" or action
            if p.punchKind=="light" then
                p.punchKind=p.rearNext and "rear" or "light"
                p.rearNext=not p.rearNext
            end
        end
        return
    end
    if action=="diagonal" and p.w~=2 and p.w~=4 then return end
    if action=="daoCounter" and p.w==4 then
        change(p,"special")
        p.combo=0;p.chainUntil=0;p.counterUntil=nil;p.move=motion.daoCounter
        return
    end
    local art=motion.spear[action]
    if p.w~=3 and art then return end
    if art then
        change(p,"special")
        p.combo=0;p.chainUntil=0;p.turned=false;p.counterUntil=nil;p.move=art
        return
    end
    local light=action=="light"
    local state=(light or action=="diagonal") and "light" or action
    change(p,state)
    if weapons[p.w].shot then return end
    if not p.grounded and (light or (p.w==3 and action=="special")) then
        p.move=motion.aerial[p.w];p.combo=0;p.chainUntil=0;return
    end
    if action=="diagonal" then
        if p.w==4 then p.weaponAction="diagonal" end
        p.combo=2;p.chainWeapon=p.w;p.move=motion.light[p.w][2];p.chainUntil=clock+p.move.time+.48
    elseif light then
        local chain=motion.light[p.w]
        local continuing=p.chainWeapon==p.w and clock<(p.chainUntil or 0)
        p.combo=continuing and (p.combo%#chain+1) or 1
        p.move=chain[p.combo]
        p.chainWeapon=p.w;p.chainUntil=clock+p.move.time+(p.w==3 and .30 or .48)
    else
        p.combo=0;p.chainUntil=0;p.move=motion.skills[p.w]
    end
end
local function choose(w)
    if active and story.id~="A" and story.loadout and
        (not w or (w~=story.loadout.melee and w~=story.loadout.ranged)) then return end
    if phase~="fight" and phase~="ready" then return end
    if p.state=="idle" or p.state=="brace" then
        change(p,"idle");p.w=w;nextKit=nil
    else nextKit=w end
end
-- The market deck is a one-way floor. Only its exposed boards offer a layer change.
function field.deckAction()
    local t=field.terrain
    if field.street.roofLedge(t,p) then return "drop" end
    local d=t and t.map.deck
    if not d or not p.grounded or p.hp<=0 or p.x<d.x or p.x>d.x+d.w then return end
    if math.abs(p.alt-d.y)<.02 then return "drop" end
    if p.alt<d.y and not field.street.block(t,p.x,p.x,d.y,0) then return "rise" end
end
local function launch()
    p.jumpForward=heldAxis()~=0 or math.abs(p.vx or 0)>20
    p.airTime=0
    if active and story.id=="A" then story.tried(p.w,"K") end
    sprint.launch(p)
    p.vy=540
    if field.deckAction()=="rise" then
        -- Keep the ordinary jump arc elsewhere; clear the boards before descending.
        local lift=field.terrain.map.deck.y-p.alt+15
        p.vy=math.max(p.vy,math.sqrt(2*1000*lift))
    end
    p.takeoff=p.vy;p.land=0;p.grounded=false
end
local function release(k)
    if not root.visible then return end
    if run then run.foodHeld[k:lower()]=nil end
    if run and (k:lower()=="return" or k:lower()=="enter") then run.confirmHeld=false end
    if k:lower()=="f" then story.callHeld=false end
    sprint.release(p,k:lower())
    if k:lower()=="space" then p.jumpHeld=false end
    if k:lower()=="s" then p.dropHeld=false end
end
local slots={["1"]=3,["2"]=4,["3"]=1,["4"]=6}
local trainingHit
local function allowed(k)
    if k=="i" then return false end
    return k~="r" or phase=="lost"
end
hud.travel=function(i)
    if i==arena then require("Game.tide-transition").play(function() hud.toggle();reset(i,true) end) end
end
local function finishEncounter()
    if require("Game.tide-transition").busy() or not onComplete then return end
    local callback=onComplete
    onComplete=nil
    require("Game.tide-transition").play(function()
    root.visible=false;root.keyboardEnabled=false;active=false;onComplete=nil
    if story.id~="patrol" and story.loadout and not story.loadout.rewarded[story.id] then
        story.loadout.rewarded[story.id]=true;story.loadout.coins=story.loadout.coins+15
    end
    if story.townSession then story.townSession.townVitals={hp=math.max(1,p.hp),maxhp=p.maxhp,poise=p.poise or 0} end
    callback({id=story.id,result=story.result,saved=story.saved,time=story.t,xp=story.xp,merit=story.merit})
    end)
end
field.loss=require("Game.battle-defeat").menu(hud.layer,function()
    local id,callback,session=story.id,onComplete,story.townSession
    local wasActive=active
    root.visible=false;root.keyboardEnabled=false;active=false;onComplete=nil
    if wasActive and id=="patrol" and callback then callback();return end
    require("Game.battle-defeat").town(session,function()
        if wasActive then require("Game.main").start(id,callback,session)
        else root.visible=true;root.keyboardEnabled=true;reset(arena,true) end
    end)
end,function() reset(arena,true) end)
local function key(k)
    if finisher.node then return end
    if not root.visible then return end
    k=k:lower()
    if run and run:key(k) then return end
    if phase=="lost" and not hud.open() then field.loss.key(k);return end
    if field.entrance and k~="escape" and k~="esc" and not hud.open() then return end
    if not run and not hud.open() and not story.paused and campaign.mode=="play" and phase=="fight" and inventory.key(k,(active and story.loadout or campBag),function(food)
        p.hp=math.min(p.maxhp,p.hp+food.hp)
        story.attackBonus=(story.attackBonus or 0)+food.atk
    end) then return end
    if k=="escape" or k=="esc" then hud.toggle();return end
    if hud.open() then hud.key(k);return end
    if active and story.id=="patrol" and k=="x" then finishEncounter();return end

    local confirm=k=="return" or k=="enter" or k=="j"
    if campaign.mode=="brief" then if k=="return" or k=="enter" then campaign.enter() end;return end
    if campaign.mode=="result" then
        if confirm and active then
            finishEncounter()
        elseif confirm then reset(arena==3 and 1 or arena+1) end
        return
    end
    if campaign.mode~="play" then return end
    local pickingRoute=active and story.id=="C" and not story.route
    if active and story.key(k,p) and story.id=="G" then
        local side=story.calls%2==1 and 1 or -1
        local x=p.x+side*290
        local bounds=arenas[arena].bounds
        if x<bounds[1]+30 or x>bounds[2]-30 then x=p.x-side*290 end
        local kind=story.calls%3==0 and "bow" or "saber"
        foes[#foes+1]=raiders.spawn(root,kind,x)
        return
    end
    if pickingRoute and story.route==2 then
        story.wave=0
        return
    end
    if pickingRoute and (story.route==1 or story.route==3) then
        raiders.clear(foes);foes={}
        bowJ.reset()
        flameJ.reset()
        for _,shot in ipairs(shots) do shot.sprite:removeFromParent() end
        shots={};enemyShot=raiders.shooter(root,shots,weapons,shotArt,sound)
        p.x=arenas[arena].bounds[1]+40;p.dir=1
        field.camera=-960
        story.wave=0
        return
    end
    if active and story.id~="A" and story.loadout and (k=="1" or k=="2") then
            local w=story.loadout[k=="1" and "melee" or "ranged"]
            if w then choose(w);story.loadout.equipped=w end
        return
    end
    if (k=="j" or k=="u" or k=="i") and not heroArt.attackAvailable(p.w) then return end
    sprint.press(p,k)
    if run and slots[k] then choose(slots[k]);return end
    if arena==1 and p.grounded and p.state=="idle" then
        if slots[k] then
            choose(slots[k]);campaign.weapon=p.w
            if active and story.step==1 then story.step=2 end
            p.combo=0;p.chainUntil=0;p.chainWeapon=nil;p.echoBeat=nil
            return
        elseif not active and p.w~=0 and (k=="return" or k=="enter") and math.abs(p.x-exitX)<65 then
            campaign.weapon=p.w;reset(2);return
        end
    end
    if k=="s" and field.terrain and (field.terrain.map.deck or field.terrain.map.roofCamera or field.terrain.map.dropPlatforms) then
        if not p.dropHeld and field.deckAction()=="drop" and (p.state=="idle" or p.state=="guard") then
            -- Start just below the one-way contact tolerance. Gravity handles the full descent.
            p.alt=p.alt-(field.terrain.map.deck and .1 or 1)
            p.grounded,p.vy,p.airTime,p.land=false,-60,0,0
            p.jumpForward=false
        end
        p.dropHeld=true
        return
    end
    if k=="j" then
        if p.jumpPending then p.airFollow=true;return end
        local axis=heldAxis()
        p.queuedRunAttack=sprint.attackFromRun(p,axis)
        queued=attackIntent(p.queuedRunAttack,axis)
    elseif k=="u" and p.w==3 then queued="lunge"
    elseif k=="u" and (p.w==4 or weapons[p.w].shot) then
        if weapons[p.w].shot and p.state=="idle" and queued=="light" then
            queued="shotThenPush"
        else queued="special" end
    elseif k=="space" and not p.jumpHeld then
        p.jumpHeld=true
        if p.grounded then
            if p.state=="idle" or p.state=="guard" then queued=nil;launch()
            elseif p.state=="light" or p.state=="special" or p.state=="dodge" then queued=nil;p.jumpPending=true end
        end
    elseif k=="shift" or k=="left shift" or k=="right shift" or k=="lshift" or k=="rshift" or k=="leftshift" or k=="rightshift" then queued="dodge" end
end
local function particles(x,y,color)
    for i=1,10 do
        local theta=i*2.4
        fx[#fx+1]={x=x,y=y,vx=math.cos(theta)*(55+i*8),vy=math.sin(theta)*95+40,life=.27,c=color}
    end
end
local impactInk=D.DrawNode();impactInk:addTo(root);impactInk.order=30
local function impact(v,a,kind)
    local blocked=kind=="block" or kind=="parry"
    local facing=a.x<v.x and -1 or 1
    local x=a.contactX or v.x+facing*(blocked and 15 or 6)
    local y=90+(a.contactHeight or (55+(v.alt or 0)))
    feedback.contact(fx,kind,x,y,-facing,a.w,a.strikeSlope)
    local count=blocked and 7 or 5
    for i=1,count do
        local angle=blocked and (-1.3+2.6*(i-1)/(count-1)) or (i*2.4)
        local speed=65+(i%3)*27
        local vx=facing*speed*math.cos(angle)
        local vy=speed*math.sin(angle)
        fx[#fx+1]={impact=true,x=x+vx*.046,y=y+vy*.046,vx=vx,vy=vy,
            life=.14+.025*(i%3),c=blocked and (i%2==0 and 0xffffffdd or 0xffffba51)
                or (i%2==0 and 0xffffa173 or 0xffba5441)}
    end
end
-- Damped oscillators keep displacement continuous if a second strike lands mid-swing.
local function swingAt(state,t,rate,drag)
    if not state then return 0,0 end
    local c,s=math.cos(rate*t),math.sin(rate*t)
    local b=(state.speed+drag*state.angle)/rate
    local angle=state.angle*c+b*s
    local decay=math.exp(-drag*t)
    return angle*decay,(rate*(b*c-state.angle*s)-drag*angle)*decay
end
local function impulse(state,t,rate,drag,kick)
    local angle,speed=swingAt(state,t,rate,drag)
    return {angle=angle,speed=clamp(speed+kick,-800,800)}
end
local weaponImpulse={[1]=.65,[3]=.94,[4]=1.22,[6]=1.35}
local impactCue=require("Game.impact-cue")
local function damage(v,a,n)
    if run and run.screen then return end
    if field.terrain and not a.projectile and (a==p and a.move or a.raider) and
        field.street.block(field.terrain,a.x,v.x,(a.terrainHeight or a.alt or 0)+48,0) then return end
    local bonus=balance.playerBonus(p,a,active and story.loadout or campBag,active and story.attackBonus or 0)
    if v.raider then
        local hpBefore=v.hp
        local playerAttack=a==p or (a.projectile and not a.enemyShot)
        if run and playerAttack then
            bonus=bonus+run.survival.stats.attack+require("Game.endless-forge").attackBonus(run.survival.forge,a.w,v.boss)
        end
        if run and playerAttack then
            local rule=require("Game.endless-weapons").rules[a.w]
            bonus=bonus+run.growth.bossAttack+(rule and 3*run.growth:rank(rule.id) or 0)
            if a.extraArrow then bonus=bonus-.5*run.survival:baseAttack(1) end
        end
        if run and playerAttack and run.growth:rank("critical")>0 and run.random()<.05*run.growth:rank("critical") then
            bonus=bonus+run.survival:baseAttack(a.w)*.5
        end
        if run and playerAttack then
            bonus=bonus+balance.againstRaider(a.w,v.boss,n,bonus)*run.survival.stats.wealthAttack
        end
        if run and a.martialSource then
            local base=balance.againstRaider(a.w,v.boss,n,0)
            bonus=(base+bonus)*field.martial.coefficient(a.martialSource)-base
        end
        local result=raiders.hit(v,a,n,bonus)
        if result then
            if run and playerAttack then
                local direct=hpBefore-v.hp
                local event=a.martialEvent or a==p and a.hit and a.hit.martial
                if event and direct>0 then
                    v.lastAttackId,v.lastAttackWeapon,v.lastAttackSource=event.id,event.w,a.martialSource or "primary"
                    if a.martialSource then
                        local totals=run.stats.martialDamage or {}
                        totals[a.martialSource]=(totals[a.martialSource] or 0)+direct
                        run.stats.martialDamage=totals
                    end
                end
                require("Game.endless-record").hit(run.stats,a.w,direct)
                if not a.martialSource and direct>0 and v.hp>0 and run.growth:proc("frost",v,clock) then
                    v.chilledUntil=clock+1.2
                    feedback.contact(fx,"parry",v.x,143,a.dir or 1,a.w)
                end
                if not a.martialSource and direct>0 and v.hp>0 and run.growth:proc("fire",v,clock) then
                    local rules=run.growth.byId
                    local fire=run.growth:rank("fire")*rules.fire.damage+run.growth:rank("inferno")*rules.inferno.damage
                    v.hp=math.max(0,v.hp-fire)
                    run.stats.fire=run.stats.fire+hpBefore-direct-v.hp
                    if v.hp==0 then v.state="down";v.t=0 end
                    feedback.contact(fx,"wood",v.x,145,a.dir or 1,a.w)
                end
                if hpBefore>0 and v.hp<=0 then v.bountyWeapon=a.w end
                run.survival:onHit(hpBefore-v.hp)
                if v.hp<hpBefore and run.growth.evolved[a.w] and not a.extraArrow and not a.martialSource then
                    require("Game.endless-weapons").follow(a.w,a,v,foes,function(other,power)
                        local before=other.hp
                        local source={w=a.w,dir=a.dir,x=v.x,projectile=true}
                        raiders.hit(other,source,1,power*(1+run.survival.stats.wealthAttack)-balance.againstRaider(a.w,other.boss,1,0))
                        if other.hp<before then
                            if other.hp<=0 then other.bountyWeapon=a.w end
                            feedback.contact(fx,a.w==6 and "execute" or "parry",other.x,140,a.dir or 1,a.w)
                            run.survival:onHit(before-other.hp)
                            require("Game.endless-record").hit(run.stats,a.w,before-other.hp)
                        end
                    end)
                end
            end
            if hpBefore>0 and v.hp<=0 and active and story.loadout then
                local reward=story.id=="patrol" and 5 or math.random(1,5)
                story.bounty=story.bounty+reward
                story.loadout.coins=story.loadout.coins+reward
                if story.id=="patrol" and story.loadout.patrolEarned~=nil then
                    story.loadout.patrolEarned=math.min(45,story.loadout.patrolEarned+reward)
                    require("Game.save-slots").write(story.townSession,"town",story.townSession.page)
                end
            end
            if hpBefore>0 and v.hp<=0 and (a==p or (a.projectile and not a.enemyShot)) then stamina.gain(p,10) end
            if a==p or (a.projectile and not a.enemyShot) then hud.chain.hit(hpBefore-v.hp) end
            local ordinary=(a==p and p.state=="light" and p.weaponAction=="attack"
                and (not p.move or p.combo>0) and (not p.punchKind or p.punchKind=="light" or p.punchKind=="rear" or p.punchKind=="stride"))
            if ordinary and result==true and v.state=="hurt" and (v.pushLeft or 0)~=0 and p.grounded then
                p.hitFollow=v.pushLeft*.65
            end
            if not run and hpBefore>0 and v.hp==0 and not finisher.played and not (active and story.suppressesFinisher()) then
                local last=true
                for _,other in ipairs(foes) do
                    if other~=v and other.hp>0 then last=false;break end
                end
                if last then finisher.played=true;finisher.start(root,p,v,a.w) end
            end
            if a==p and a.move and a.move.iceDragon and hpBefore>v.hp then
                local dragon=a.move.iceDragon
                if not a.iceDragonHit or a.iceDragonHit.time~=clock then
                    addShake(dragon.shake)
                    stopFrames(dragon.stopFrames)
                end
                dragon.contact(a,a.contactX or v.x,90+(a.contactHeight or (v.alt or 0)+55),clock)
                if finisher.node then a.iceDragonHit.cinematic=finisher end
            end
            if a.martialSource then
                feedback.contact(fx,"hit",a.contactX or v.x,90+(a.contactHeight or (v.leapHeight or 0)+55),a.dir,a.w)
            else
                impact(v,a,result=="break" and "break" or "hit")
                local cue,frames=impactCue(a,result)
                sound(cue);stopFrames(frames)
            end
        end
        return result
    end
    if v==foes[1] then
        n=n+bonus
        if v.hp<=0 then return end
        local hpBefore=v.hp
        if arena~=1 then v.hp=math.max(0,v.hp-n) end
        if hpBefore>0 and v.hp==0 and (a==p or (a.projectile and not a.enemyShot)) then stamina.gain(p,10) end
        if active and story.id=="A" and story.step==2 then story.step=3 end
        if a==p or (a.projectile and not a.enemyShot) then hud.chain.hit(arena==1 and n or hpBefore-v.hp) end
        v.lastDamage=n
        if v.windup and a.move and a.w==3 and a.move.rising then
            v.windup=nil;v.interrupted=clock+.8
        end
        local elapsed=v.t
        v.t=0;v.state="wobble"
        local heavy=(a.move and a.move.air and (a.w==2 or a.w==4)) or n>1 or a.w==3 or a.w==4
        local dir=v.x>=a.x and 1 or -1
        local height=a.contactHeight or 60
        v.strikeY=height
        local kick=dir*(weaponImpulse[a.w] or 1)*(125+42*n)*(.72+.005*clamp(height,0,90))
        v.bodySwing=impulse(v.bodySwing,elapsed,18,5,kick)
        v.headSwing=impulse(v.headSwing,elapsed,22,6,-kick*1.12)
        v.lift=a.strikeSlope or 0
        local contactX=a.contactX or v.x-dir*8
        if a==p and a.move and a.move.iceDragon then
            a.move.iceDragon.contact(a,contactX,90+height,clock)
        end
        feedback.contact(fx,"wood",contactX,90+height,dir,a.w,v.lift)
        kills=kills+1
        for i=1,(a.w==0 and 3 or heavy and 13 or 8) do
            fx[#fx+1]={impact=true,x=contactX,y=90+height,vx=dir*(25+i*8)*math.cos(i*.94),
                vy=50+math.sin(i*2.4)*75+v.lift*55,life=.14+i*.009,c=i%2==0 and 0xffcc995e or 0xfff4d39a}
        end
        local hitSfx=({[0]="fist-hit-real",[1]="bow-hit-real",[3]="spear-hit-real",[4]="dao-hit-real",[6]="gun-hit-real"})[a.w]
        if hitSfx then sound(hitSfx) else
            sound(a.w==4 and "dao-impact" or "target-tap")
            -- 音效分层：瞬态 + 主体（指南 P0-2）
            sound(a.w==4 and "chop" or "thud")
        end
        -- 顿帧帧数分级（指南 P0-1）：空中重击 7、重武器 6、重击 5、轻刀 3、其余 4
        stopFrames((a.move and a.move.air and heavy and 7) or (a.w==4 and 6) or (heavy and 5) or (a.w==2 and 3) or 4)
        a.recoil=heavy and 6 or 3
        addShake(heavy and .52 or .34)
        -- 受击冲击：命中瞬间放大再回弹（指南 P0-4 命中的确认信号）
        v.hitPunch=1
        return
    end
    if v.state=="down" or (v==p and v.state=="dodge" and v.t<.27) then return end
    local raw=balance.againstPlayer(a,n)
    if run then raw=raw*(a.endlessAttack or 1) end
    if run and v==p then
        if run.survival:takeDamage(raw)>0 then run.stats.lastHit=a.porter and "搬山力士" or a.boss and "赤目首领" or a.w==1 and "弓手" or a.w==6 and "铳手" or "刀兵" end
    else v.hp=math.max(0,v.hp-raw) end
    v.showImpact=true
    sound("contact");stopFrames(3)
    impact(v,a,"player")
    if playerPoise.hit(v,n) then
        if v.state=="hurt" then change(v,"idle") end
        return true
    end
    if active and a.role=="pirate" then v.x=clamp(v.x+a.dir*64,-915,1875) end
    -- 音效分层：瞬态 + 主体（指南 P0-2）
    sound("thud")
    local push=v.x==a.x and a.dir or (v.x>a.x and 1 or -1)
    v.impactSide=push*v.dir
    v.charge=nil;v.chainUntil=0;v.jumpPending=nil;v.airFollow=nil;queued=nil
    local impulse=push*(v.hp==0 and 105 or 70)
    if run and v==p then impulse=impulse*run.survival.stats.push end
    v.hitSpeed=(v.lastPushAt==clock and (v.hitSpeed or 0) or 0)+impulse
    v.lastPushAt=clock
    if v.state=="hurt" and v.hp>0 then return true end
    v.fallTime=0
    change(v,v.hp==0 and "down" or "hurt")
    return true

end
trainingHit=function(k)
    damage(p,foes[1],k=="y" and p.maxhp or 1)
end
local function ease(t)
    t=clamp(t,0,1)
    return t*t*(3-2*t)
end
local function timings(a)
    if a~=p then return .58,.94,70 end
    if a.move then return a.move.start*a.move.time,a.move.time,0 end
    if a.state=="light" and a.weaponAction=="air" and weapons[a.w].shot then return a.shotWind,a.shotDuration,weapons[a.w].reach end
    local w=weapons[a.w]
    if a.state=="brace" then return .12,1.15,w.reach+12 end
    if weapons[a.w].shot and a.state=="special" then return .16,.88,48 end
    local special=a.state=="special"
    return w.wind+(special and .12 or 0),w.finish+(special and .24 or 0),w.reach+(special and 15 or 0)
end
local playerReach=require("Game.player-reach")
local daoCelEdge=require("Game.dao-cel-edge")
local function poseEndpoints(a,q,tail,phase)
    if a==p and a.w==4 and a.move then
        local x,y,tx,ty=daoCelEdge(a,phase or a.t/a.move.time)
        if x then return x,y,tx,ty end
    end
    if a==p and a.w==3 and a.move then
        local x,y,slope=heroArt.spearEnd(a,phase or a.t/a.move.time)
        local back=math.min(40,math.max(8,x-8))
        return x-back,y+back*slope,x,y
    end
    local length=gripReach[a.w]
    local x=13*(a.flight or 0)+q.shift*(1-(a.move and a.move.spin and q.depth*.88 or 0))+q.yaw*q.hand+(a.move and a.move.spin and 5*q.depth or 0)
    local y=q.height+q.depth*8+(a.alt or 0)
    local along=tail and -grips[a.w]/(1-grips[a.w]) or 1
    return x,y,x+(q.bladeYaw or q.yaw)*math.cos(q.angle)*length*along,
        y+(math.sin(q.angle)*length+q.tipDepth*10)*along
end
local function endpoints(a,q,tail,phase)
    local x,y,tx,ty=poseEndpoints(a,q,tail,phase)
    if run and a==p and a.hit and a.hit.martial then
        return field.martial.extend(a.hit.martial,x,y,tx,ty)
    end
    return x,y,tx,ty
end
-- Sweep the outer blade through its sampled poses, behind the fighter.
local function bladeTrail(a,m,t)
    local rising=m.rising
    local press=m.press
    local heavy=a.w==4
    local span=(press and .105 or rising and .16 or heavy and .19 or .086)/m.time
    local cutoff=m.tailEnd or (press and m.contact+.035 or m.spin and .82 or m.contact+.09)
    local first,last=math.max(m.tailStart or m.start,t-span),math.min(t,cutoff)
    if last<=first then return end
    local fade=clamp((cutoff+span-t)/span,0,1)
    local count=heavy and 22 or 14
    local outer,inner
    for i=0,count do
        local u=i/count
        local q=motion.sample(m,first+(last-first)*u)
        local hx,hy,tx,ty=endpoints(a,q,m.sweepTrail)
        local width=(press and .13 or rising and .26 or heavy and .40 or .19)*math.sin(math.pi*u*.84)
        local x=a.x+a.dir*(tx-(a.recoil or 0))
        local y=90+ty
        local edge=V(x,y)
        local inside=V(x-a.dir*(tx-hx)*width,y-(ty-hy)*width)
        if outer then
            local alpha=math.floor((heavy and 147 or 112)*fade*u^.8)
            local color=C(alpha*0x1000000+(press and 0xd4bb89 or rising and 0x91d4e0 or heavy and 0x9b8ce8 or 0x81d7cf))
            if i>1 then trails:drawPolygon({outer,inner,inside},color) end
            trails:drawPolygon({outer,inside,edge},color)
            trails:drawSegment(outer,edge,(heavy and 1.2 or .7)*(.3+.7*u),
                C(math.floor(205*fade*u)*0x1000000+(heavy and 0xe3d7ff or 0xe3fff5)))
        end
        outer,inner=edge,inside
    end
end
local function thrustWind(a,m,t,q)
    local progress=(t-m.start)/(m.contact+.12-m.start)
    if progress<=0 or progress>=1 then return end
    local power=math.sin(math.pi*progress)
    local hx,hy,tx,ty=endpoints(a,q)
    local dx,dy=(tx-hx)*a.dir,ty-hy
    local length=math.sqrt(dx*dx+dy*dy)
    dx,dy=dx/length,dy/length
    local x,y=a.x+a.dir*(tx-(a.recoil or 0)),90+ty
    local heavy=a.w==3 or a.state=="special"
    local tail=(heavy and 65 or 45)*power
    local spread=(heavy and 10 or 6)*power
    local function point(back,side)
        return V(x-dx*back-dy*side,y-dy*back+dx*side)
    end
    for _,side in ipairs({-1,1}) do
        local tip=point(-3*power,0)
        local rim=point(tail*.42,side*spread*.72)
        trails:drawPolygon({tip,rim,point(tail,side*spread*.38)},C(math.floor(155*power)*0x1000000+0xc4ebec))
        trails:drawSegment(tip,rim,.75,C(math.floor(230*power)*0x1000000+0xf3ffff))
        trails:drawSegment(point(tail*.53,side*spread*1.12),point(tail*.90,side*spread*1.25),.65,C(math.floor(145*power)*0x1000000+0xd4f1ef))
    end
end
local function touches(a,v,q,tail,offset)
    local x,y,xx,yy=endpoints(a,q,tail)
    local target=(v.x-a.x)*a.dir
    if offset then y=y+offset;yy=yy+offset end
    local event=a.hit and a.hit.martial
    if a==p and playerReach[a.w] and math.abs(target)>playerReach[a.w]*(event and event.scale or 1) then return false end
    if event and field.terrain then
        local u=clamp((target-x)/(xx==x and .001 or xx-x),0,1)
        local contactY=y+(yy-y)*u
        local hand=(a.alt or 0)+52+(offset or 0)
        if field.street.trace(field.terrain,a.x,hand,v.x,contactY)
            or field.street.earthHit(field.terrain.map,a.x,hand,v.x,contactY) then return false end
    end
    -- Include contact between the fighter and the near end of the drawn weapon.
    if not offset and a==p and (a.w==3 or a.w==4) and not (a.w==4 and a.move.air) and target>=0 and target<=math.max(13,x+13) then
        local base=v.leapHeight or v.alt or 0
        local hand=(a.alt or 0)+52
        if math.max(hand,y)>=base+15 and math.min(hand,y)<=base+94 then return true end
    end
    local dx=xx-x
    local t0,t1=0,1
    if math.abs(dx)<.001 then
        if math.abs(target-x)>13 then return false end
    else
        local tA,tB=(target-13-x)/dx,(target+13-x)/dx
        t0=math.max(0,math.min(tA,tB));t1=math.min(1,math.max(tA,tB))
        if t0>t1 then return false end
    end
    local y0,y1=y+(yy-y)*t0,y+(yy-y)*t1
    local lift=v.leapHeight or v.alt or 0
    return math.max(y0,y1)>=15+lift and math.min(y0,y1)<=94+lift
end
-- 长枪各招伤害：三招统一 1；枪尾上甩单段 1；突进刺 / 反击刺 2。
local function spearPower(m)
    if not m then return 1 end
    if m.counter or m.lunge then return 2 end
    return 1
end
local iceDragonContact=require("Game.ice-dragon-contact")
local spearFxFrames=require("Game.spear-fx-frames")
local daoFxHit=require("Game.dao-fx-hit")
local function resolve(a,targets)
    local event=field.martial and a==p and field.martial.event(run,a)
    local wind,finish,reach=timings(a)
    local w=weapons[a.w]
    if w.shot and a.state=="special" then
        if a.t>=.16 and not a.sounded then
            a.sounded=true
            for _,v in ipairs(targets) do
                local dx=(v.x-a.x)*a.dir
                if dx>=0 and dx<=48 and math.abs((a.alt or 0)-(v.alt or 0))<55 then
                    damage(v,a,1)
                end
            end
        end
        if a.t>=finish then
            change(a,"idle")
            if a==p then
                initiate("light")
                a.afterFlipShot=true
            end
        end
        return
    end
    if w.shot then
        if a.w==1 and not a.drawSound and a.t>=wind-.30 and a.t<wind then
            sound("bow-tension");a.drawSound=true
        end
        if a.t>=wind and not a.sounded then
            a.sounded=true
            local heavy=a.state=="special"
            local art=shotArt[a.w]
            local arrowName=a.w==1 and "chen-arrow" or art[1]
            local visual=assert(D.Sprite("Game/assets/images/equipment/"..arrowName..".png"))
            visual:addTo(root);visual.anchor=V(a.w==1 and 1 or .95,.5)
            visual.scaleX=art[2]/visual.width;visual.scaleY=visual.scaleX*a.dir
            shots[#shots+1]={sprite=visual,windArrow=a==p and bowJ.active(a),normalShot=a.weaponAction=="attack" and a.state=="light",awaitingPose=true,origin=a.x,v=a.dir*w.shot*(heavy and 1.22 or 1),vy=0,
                gravity=0,w=a.w,power=w.power+(heavy and 2 or 0),dir=a.dir}
            if event then
                local main=shots[#shots];main.martialEvent=event
                field.martial.fan(root,shots,main,event,"Game/assets/images/equipment/"..arrowName..".png")
            end
            sound(releaseSound[a.w])
            if run and a==p and a.w==1 and run.growth.evolved[1] and #shots<24 then
                local second=assert(D.Sprite("Game/assets/images/equipment/chen-arrow.png"))
                second:addTo(root);second.anchor=visual.anchor
                second.scaleX,second.scaleY=visual.scaleX,visual.scaleY
                second.color3=D.Color3(0xa4dbff)
                shots[#shots+1]={sprite=second,extraArrow=true,awaitingPose=true,v=a.dir*w.shot*.9,vy=8,
                    gravity=0,w=1,power=w.power,dir=a.dir,origin=a.x}
            end
        end
        if a.t>=finish then change(a,"idle") end
        return
    end
    if a.move then
        local m=a.move
        local progress=a.t/m.time
        if progress>=m.start and not a.sounded then
            local cue=a.w==3 and "spear-thrust-real" or a.w==4 and (m.air and "dao-air-real" or "dao-slash-real") or "dao-sweep"
            sound(cue);a.sounded=true
        end
        local tipEnd=(m.air and .83) or (m.spin and .82) or (m.contact+.09)
        local tail=m.sweepTrail and progress>=m.tailStart and progress<=m.tailEnd
        if tail or (not m.sweepTrail and progress>=m.start+.035 and progress<=tipEnd) then
            local q=motion.sample(m,progress)
            if tail and not a.tailHit then a.tailHit={} end
            local hits=tail and a.tailHit or a.hit
            if event and a.w==3 then field.martial.beginShadows(run,event) end
            if event and event.extra=="blade_arc.1" and not event.fired and (not m.air or daoCelEdge(a,progress)) then
                local x,y=endpoints(a,q,tail)
                field.martial.wave(root,shots,a,event,x,y)
            end
            if field.terrain and a==p then
                local x,y,xx,yy=endpoints(a,q,tail)
                local id=field.street.trace(field.terrain,a.x+a.dir*x,y,a.x+a.dir*xx,yy)
                if id and not hits["cargo"..id] then
                    hits["cargo"..id]=true
                    field.street.hit(field.terrain,id,a.state=="special" and 2 or 1)
                end
            end
            for _,v in ipairs(targets) do
                local inRange=not m.sweepTrail or (v.x-a.x)*a.dir>=0
                if a.w==4 and m.air then inRange=daoCelEdge(a,progress)~=nil end
                local spinContact=a~=p and a.w==4 and m==motion.skills[4] and math.abs(v.x-a.x)<=68 and math.abs((v.alt or 0)-(a.alt or 0))<70
                if v.hp>0 and not hits[v] and inRange and (spinContact or touches(a,v,q,tail)) then
                    local x,y,xx,yy=endpoints(a,q,tail)
                    local u=clamp(((v.x-a.x)*a.dir-x)/(xx==x and .001 or xx-x),0,1)
                    a.contactX=a.x+a.dir*(x+(xx-x)*u)
                    a.contactHeight=y+(yy-y)*u
                    local prev=motion.sample(m,math.max(0,progress-.025))
                    local _,_,_,oldY=endpoints(a,prev,tail,math.max(0,progress-.125))
                    a.strikeSlope=tail and 1 or clamp((yy-oldY)/8,-1,1)
                    local power
                    if a.w==3 and a==p then power=spearPower(m)
                    else power=(a.w==4 and 4 or a.w==2 and 2 or 1)+(a.state=="special" and 1 or 0) end
                    hits[v]=progress;damage(v,a,power)
                end
                if event and event.offsets and inRange then
                    for i,offset in ipairs(event.offsets) do
                        if v.hp<=0 or (event.perTarget[v] or 0)>=event.limit then break end
                        local lane=event.hits[i]
                        if lane.count<field.martial.shadowTargets and not lane[v] and touches(a,v,q,tail,offset) then
                            lane[v]=true;lane.count=lane.count+1
                            event.perTarget[v]=(event.perTarget[v] or 0)+1
                            damage(v,{w=3,x=a.x,dir=a.dir,projectile=true,playerShot=true,
                                martialSource=event.extra,martialEvent=event,contactX=v.x},spearPower(m))
                        end
                    end
                end
            end
        end
        if a==p and m.iceDragon then
            iceDragonContact(a,targets,damage,spearPower(m),heroArt.lungeScale)
        end
    elseif a.t>=wind and (a.state=="brace" or (a.punchKind=="air" and not a.grounded and a.t<=finish) or a.t<=wind+.13) then
        if a.w==0 and not a.sounded then sound("fist-swing-real");a.sounded=true end
        for _,v in ipairs(targets) do
            local dx=(v.x-a.x)*a.dir
            local spin=a==p and a.w==2 and a.state=="special"
            local fistRange=reach
            if a.punchKind=="run" then fistRange=55 end
            local heightOK=true
            if a.punchKind=="air" then
                fistRange=80
                local contactHeight=(a.alt or 0)+68-math.max(0,dx)*math.tan(math.rad(30))-(v.leapHeight or v.alt or 0)
                heightOK=contactHeight>=-3 and contactHeight<=106
            end
            if heightOK and not a.hit[v] and v.hp>0 and math.abs(dx)<=fistRange and (dx>=-5 or spin) then
                a.hit[v]=true
                damage(v,a,(a.state=="special" or a.state=="brace") and 2 or 1)
            end
        end
    end
    local swordLink=a.w==2 and a.state=="light" and a.move and not a.move.air
        and queued=="light" and not nextKit
    local wrapSpear=a==p and spearComboQueued() and a.combo==#motion.light[3]
    if a==p and (spearComboQueued() or swordLink) and (wrapSpear or a.combo<#motion.light[a.w])
        and a.t>=sprint.recoveryTime(a,finish) then
        local outgoing=motion.sample(a.move,a.t/finish)
        change(a,"idle");queued=nil;initiate("light")
        local nextMove={}
        for k,v in pairs(a.move) do nextMove[k]=v end
        nextMove.stepEntry=a.frontStep or 0;nextMove.entry=outgoing;a.move=nextMove
        return
    end
    if a.t>=finish then
        if a.move and a.move.halfTurn then a.dir=-a.dir end
        change(a,"idle");a.wait=.44 end
end
local function tide() return 135+115*math.sin(clock*.92) end
local function strideLength(a)
    -- 步幅：走 72px（约 0.9 身高）、跑 96px（约 1.2 身高），使步频落在规范区间附近
    -- 步幅：走 72px、跑 96px；放松态不再额外加大步幅（原 +18*relaxed 会让髋角摆幅超出 GAIT-01 上限）
    return 72+24*(a.runBlend or 0)
end
local function update(dt)
    if run and run.screen then
        if (run.screen=="reward" or run.screen=="town") and run.growth.pending>0 and not run.leaving then
            run.growthReturn={screen=run.screen,x=run.town and run.town.x,page=run.town and run.town.page}
            run:afterGrowth()
        end
        return
    end
    if finisher.node then
        finisher.frame(dt)
        for _,enemy in ipairs(foes) do
            if enemy.hp==0 then enemy.t=math.min(.8,math.max(0,(finisher.time-.4)*.5)) end
        end
        if finisher.time>=2.85 and p.grounded and p.hp>0 and p.state~="idle" then change(p,"idle") end
        return
    end
    if inventory.open() or hud.open() or active and story.paused then return end
    if campaign.mode~="play" then return end
    if phase=="lost" then return end
    if run then
        run.survival:tick(dt)
        run.stats.elapsed=run.stats.elapsed+dt
        if p.endlessChill then
            p.endlessChill=p.endlessChill-dt
            if p.endlessChill<=0 then p.endlessChill=nil end
        end
        run.survivalView:collect(run.survival,dt)
    end
    if field.entrance then field.entrance=field.intro.advance(field.entrance,dt,sound);return end
    -- 击杀慢动作：对角色时间缩放到 0.32 倍，剩余时间用一次函数回到 1.0（指南 2.11）
    local slowK=1
    if slowT>0 then slowT=slowT-dt;slowK=.32+(1-.32)*clamp(1-slowT/.18,0,1)^2;dt=dt*slowK end
    clock=clock+dt
    for i=#fx,1,-1 do
        local f=fx[i];f.life=f.life-dt
        if not f.feedback then f.x=f.x+f.vx*dt;f.y=f.y+f.vy*dt;f.vy=f.vy-380*dt end
        if f.life<=0 then table.remove(fx,i) end
    end
    shakeT=math.max(0,shakeT-dt*2.4)
        if freeze>0 then freeze=freeze-dt;return end
    guardRule.clock=clock
    guardRule.tick(p,dt)
    -- 我方架势自然回复（不对称规则：我靠自然回，不靠停手，Q13）
    playerPoise.tick(p,dt)
    for _,enemy in ipairs(foes) do guardRule.tick(enemy,dt) end
    for _,fallen in ipairs(fallenRaiders) do
        fallen.t=math.min(.8,fallen.t+dt)
        if field.terrain then field.street.settleFallen(field.terrain,fallen,dt) end
    end
    for i=#foes,1,-1 do
        local foe=foes[i]
        if foe.hp<=0 then
            if run and foe.raider then
                run:defeated(foe)
            end
            if foe.raider then fallenRaiders[#fallenRaiders+1]=foe end
            if (run or active and story.id=="patrol") and foe.raider then
                if #fallenRaiders>6 then table.remove(fallenRaiders,1).sprite:removeFromParent() end
            end
            table.remove(foes,i)
        else
            foe.t=foe.t+dt
            foe.hitPunch=math.max(0,(foe.hitPunch or 0)-dt*16)
        end
    end
    p.recoil=(p.recoil or 0)*math.exp(-dt*22)
    stamina.tick(p,dt)
    local attackSpeed=run and (p.state=="light" or p.state=="special") and .04*run.growth:rank("haste") or 0
    p.t=p.t+dt*(1+attackSpeed)
    if phase~="fight" then queued=nil;return end
    if active then
        local previousRoute=story.id=="C" and story.route
        story.tick(dt,p)
        if previousRoute and not story.route then
            raiders.clear(foes);foes={}
            raiders.clear(fallenRaiders);fallenRaiders={}
            bowJ.reset()
            flameJ.reset()
            for _,shot in ipairs(shots) do shot.sprite:removeFromParent() end
            shots={};enemyShot=raiders.shooter(root,shots,weapons,shotArt,sound)
            p.x=480;field.camera=0
        elseif previousRoute==3 and story.time>=story.wave*5 and #foes<12 then
            story.wave=story.wave+1
            local count=math.min(story.wave,5,12-#foes)
            for j=1,count do
                local x=math.min(arenas[arena].bounds[2],field.camera+965)+(j-1)*24
                foes[#foes+1]=raiders.spawn(root,"saber",x)
            end
        elseif previousRoute==2 and story.time>=story.wave*9 then
            story.wave=story.wave+1
            for j=1,story.wave+1 do
                local left=(j+story.wave)%2==0
                local offset=40+math.floor((j-1)/2)*48
                local x=left and field.camera-offset or field.camera+960+offset
                foes[#foes+1]=raiders.spawn(root,j%4==0 and "bow" or "saber",x)
            end
        elseif previousRoute==1 and story.wave<4 and p.x>=-900+story.wave*670 then
            story.wave=story.wave+1
            for j=1,story.wave do
                local x=math.min(story.campBrazierX-40,p.x+390+j*58)
                foes[#foes+1]=raiders.spawn(root,j%3==0 and "bow" or "saber",x)
            end
        end
        if story.id=="B" and story.wave<3 and p.x>=480+230*story.wave then
            story.wave=story.wave+1
            for j=1,story.wave+1 do
                local x=p.x+520+(j-1)*64
                foes[#foes+1]=raiders.spawn(root,j>=3 and "bow" or "saber",x)
            end
        end
        if story.id=="E" then
            if story.step==1 and story.wave<5 and p.x>=-870+story.wave*515 then
                story.wave=story.wave+1
                for j,kind in ipairs({"saber","bow","saber"}) do
                    foes[#foes+1]=raiders.spawn(root,kind,math.min(1840,p.x+330+j*55))
                end
            elseif story.step==2 and story.t>=story.nextWave then
                story.nextWave=story.t+1.8
                foes[#foes+1]=raiders.spawn(root,"saber",math.max(-915,field.camera-35))
            end
        end
        if story.id=="F" and story.t>=story.nextWave then
            local tier=math.floor(story.t/25)
            story.wave=story.wave+1
            story.nextWave=story.t+8-tier
            for j=1,1+tier do
                local kinds={"saber","bow","gun"}
                local kind=kinds[(story.wave+j-1)%#kinds+1]
                foes[#foes+1]=raiders.spawn(root,kind,1030+j*55)
            end
        end
        if story.id=="H" and story.leader and story.leader.hp>0 and story.t>=story.nextWave then
            story.wave=story.wave+1
            story.nextWave=story.t+5
            local kind=({"saber","bow","gun"})[(story.wave-1)%3+1]
            foes[#foes+1]=raiders.spawn(root,kind,915)
        end
        if story.id=="patrol" and story.t>=story.nextWave then
            local tier=math.floor(story.t/30)
            story.nextWave=story.t+math.max(2,8-.65*tier)
            story.wave=story.wave+1
            for j=1,math.min(1+tier,6,14-#foes) do
                local side=(story.wave+j)%2==0 and 1 or -1
                local bounds=arenas[arena].bounds
                local x=p.x+side*(440+j*36)
                if x<bounds[1] or x>bounds[2] then x=p.x-side*(440+j*36) end
                local kind=tier>0 and j%3==0 and "bow" or "saber"
                foes[#foes+1]=raiders.spawn(root,kind,x)
            end
        end
        if story.status=="lost" then phase="lost";return end
        if story.status=="result" then
            finishEncounter()
            return
        end
    elseif run then
        if p.hp>0 then run:advance(dt,p.x,#foes,field.spawnEnemy,field.withdraw) end
        if run.screen then return end
    else campaign.tick(dt,p) end
    if arena==3 and campaign.mode=="result" then
        D.Content:save(require("Path")(D.Content.writablePath,"yongchang-campaign-clear.txt"),"1")
    end
    if campaign.mode~="play" then return end
    local b=active and (story.id=="H" or story.id=="C" and not story.route) and {35,925} or arenas[arena].bounds
    local dummy=foes[1]
    local pursuit=field.terrain and field.street.pursuitTarget(field.terrain,p)
    for _,enemy in ipairs(foes) do
        enemy.preShotX=enemy.x
        if enemy.guardSide and enemy.guardSide==story.route and math.abs(enemy.x-p.x)<540 then
            enemy.alerted=true
            field.waitForRouteGuard=false
        end
        local target=p
        if active and story.id=="F" and enemy.hp>0 then
            if enemy.x<=158 then story.status="lost";phase="lost";return end
            if not enemy.ranged and math.abs(p.x-enemy.x)>88 then target={x=b[1]-800,alt=0,hp=1} end
        end
        local previousX=enemy.x
        if enemy.raider and (not enemy.guardSide or enemy.alerted and enemy.guardSide==story.route) then
            local exit=field.terrain and field.street.exitToCourt(field.terrain.map,enemy,pursuit)
            raiders.update(enemy,target,dt,damage,enemyShot,b,weapons[1].reach,exit,field.terrain)
        end
        if run and enemy.endlessSpeed and enemy.state=="walk" then
            local chill=enemy.chilledUntil and enemy.chilledUntil>clock and (1-run.growth.byId.frost.slow*run.growth:rank("frost")) or 1
            enemy.x=clamp(previousX+(enemy.x-previousX)*enemy.endlessSpeed*chill,b[1],b[2])
        end
        if run and enemy.endlessBoss and enemy.hp>0 and p.hp>0 then
            field.difficulty.tick(enemy,p,dt,run.wave,run.plan.map,#foes,field.spawnEnemy,damage)
        end
        if field.terrain then field.street.enemy(field.terrain,enemy,previousX,pursuit,dt) end
    end
    for i=#shots,1,-1 do
        local b=shots[i]
        if not b.awaitingPose then
        local old=b.origin or b.x;b.origin=nil
        local oldY=b.y
        b.flight=(b.flight or 0)+dt
        b.x=b.x+b.v*dt;b.y=b.y+b.vy*dt;b.vy=b.vy-b.gravity*dt
        local reachedLimit=b.limitX and (b.x-b.limitX)*b.dir>=0
        if reachedLimit then b.x=b.limitX end
        if b.range then b.range=b.range-math.abs(b.v)*dt end
        local target=b.enemy and p or nil
        if not b.enemy then
        for _,targetDummy in ipairs(foes) do
            local base=90+(targetDummy.leapHeight or targetDummy.alt or 0)
            local y=b.y
            if b.martialSource then
                local from=old-(targetDummy.preShotX or targetDummy.x)
                local to=b.x-targetDummy.x
                local t=from==to and 1 or clamp(from/(from-to),0,1)
                y=oldY+(b.y-oldY)*t
            end
            if targetDummy.hp>0 and y>=base+4 and y<=base+94 and (old-(targetDummy.preShotX or targetDummy.x))*(b.x-targetDummy.x)<=0
                and (not target or math.abs(targetDummy.x-old)<math.abs(target.x-old)) then
                target=targetDummy
            end
        end
        end
        local base=90+(target and (target.leapHeight or target.alt) or 0)
        local hitsActor=target and (old-(target.preShotX or target.x))*(b.x-target.x)<=0 and (b.martialSource or b.y>=base+4 and b.y<=base+94)
        local crate,edge
        if field.terrain then crate,edge=field.street.trace(field.terrain,old,oldY-90,b.x,b.y-90) end
        local earth=field.terrain and field.street.earthHit(field.terrain.map,old,oldY-90,b.x,b.y-90)
        if earth and (not crate or math.abs(earth-old)<=math.abs(edge-old)) and (not hitsActor or math.abs(earth-old)<=math.abs(target.x-old)) then
            b.sprite:removeFromParent();table.remove(shots,i)
        elseif crate and (not hitsActor or math.abs(edge-old)<=math.abs(target.x-old)) then
            field.street.hit(field.terrain,crate,1)
            b.sprite:removeFromParent();table.remove(shots,i)
        elseif hitsActor then
            damage(target,{playerShot=not b.enemy,projectile=true,enemyShot=b.enemy,endlessAttack=b.endlessAttack,extraArrow=b.extraArrow,normalShot=b.normalShot,martialEvent=b.martialEvent,martialSource=b.martialSource,w=b.w,x=old,dir=b.dir,contactX=target.x,contactHeight=b.y-90},b.power)
            local impactShake=bowJ.hit(b,target.x,b.y,clock) or flameJ.impact(b,target.x,b.y,clock)
            if impactShake then addShake(impactShake) end
            b.sprite:removeFromParent();table.remove(shots,i)
        elseif reachedLimit or (b.range and b.range<=0) or b.y<90 or b.x<arenas[arena].bounds[1]-100 or b.x>arenas[arena].bounds[2]+100 then b.sprite:removeFromParent();table.remove(shots,i) end
        end
    end
    local previousX=p.x
    local axis=heldAxis()
    p.land=math.max(0,p.land-dt)
    local attack=p.state=="light" or p.state=="special"
    local _,finish=timings(p)
    local recovery=sprint.recoveryTime(p,finish,queued)
    local canLink=attack and p.t>=recovery
    if p.jumpPending and p.grounded and (p.state=="idle" or canLink or (p.state=="dodge" and p.t>=.24)) then
        if p.move and p.move.halfTurn then p.dir=-p.dir end
        change(p,"idle")
        p.jumpPending=nil
        queued=nil
        launch()
        if p.airFollow then queued=attackIntent(false,heldAxis());p.airFollow=nil end
        attack=false
    end
    -- Link grounded straight punches from recovery directly into the next chambered pose.
    if p.w==0 and p.grounded and queued=="light" and not nextKit
        and (p.punchKind=="light" or p.punchKind=="rear") and p.t>=.40 then
        change(p,"idle")
        queued=nil
        initiate("light")
        p.t=.12
        attack=true
    end
    local cancelResume=(queued and queued~="light" and queued~="lunge")
    local resume=sprint.resumeAfterAttack(p,axis,cancelResume,nextKit,finish)
    local moveOut=canLink and p.grounded and axis~=0 and not queued and not p.jumpPending
    if moveOut or (resume and attack) or (queued and not spearComboQueued() and (canLink or (p.state=="dodge" and p.t>=.24))) then
        if p.move and p.move.halfTurn then p.dir=-p.dir end
        change(p,"idle")
    end
    local mobile=p.state=="idle"
    local airMelee=not p.grounded and (p.w==3 or p.w==4) and p.move and p.move.air
    local running=sprint.update(p,axis,false,queued,dt)
    local travelSpeed=running and ((p.w==0 or p.dropped) and 196 or 233.7) or p.grounded and (p.w==4 and 80 or 112) or 155
    if run then travelSpeed=travelSpeed*run.survival.stats.travel end
    local stridePunch=p.state=="light" and p.punchKind=="stride" and p.grounded
    local targetSpeed=stridePunch and axis*105 or (mobile or airMelee) and axis*travelSpeed or 0
    if active and story.id=="D" and p.grounded and (p.x-140)%180<70 then
        targetSpeed=targetSpeed*.72
    end
    local accel=p.grounded and (axis==0 and 1600 or 1740) or 580
    p.vx=(p.vx or 0)+clamp(targetSpeed-(p.vx or 0),-accel*dt,accel*dt)
    local enemyPresent=dummy and (arena~=1 or math.abs(dummy.x-p.x)<155)
    local meleeReady=enemyPresent and (not weapons[p.w].shot or mobile)
    p.combatLean=p.combatLean+((meleeReady and 1 or 0)-p.combatLean)*(1-math.exp(-18*dt))
    local relaxed=p.state=="idle" and p.grounded and not enemyPresent
    p.relaxed=p.relaxed+((relaxed and 1 or 0)-p.relaxed)*(1-math.exp(-16*dt))
    local walking=p.grounded and mobile
    local gaitTarget=walking and math.min(1,math.abs(p.vx)/travelSpeed) or 0
    p.gait=(p.gait or 0)+(gaitTarget-(p.gait or 0))*(1-math.exp(-24*dt))
    if p.state=="idle" then
        if nextKit then p.w=nextKit;nextKit=nil end
        if math.abs(p.vx)>1 then p.dir=p.vx>0 and 1 or -1 end
        local nextX=clamp(p.x+p.vx*dt,b[1],b[2])
        if walking then
            local distance=math.abs(nextX-p.x)
            p.step=p.step+distance/strideLength(p)
            heroArt.advance(p,distance,running)
        end
        p.x=p.endlessChill and p.x+.75*(nextX-p.x) or nextX
        if queued=="shotThenPush" then
            initiate("light");queued=p.state=="light" and "special" or nil
        elseif queued then initiate(queued);queued=nil end
    elseif p.state=="dodge" then
        p.x=p.x+p.dir*(p.t<.24 and sprint.dodgeSpeed or 0)*dt
        if p.t>.40 then change(p,"idle") end
    elseif p.state=="hurt" or p.state=="down" then
        local nextX=p.x+p.hitSpeed*dt
        p.x=clamp(nextX,b[1],b[2])
        p.hitSpeed=p.x==nextX and p.hitSpeed*math.exp(-10*dt) or 0
        if p.state=="hurt" and p.t>=(p.crashT and .9 or .44) then p.crashT=nil;change(p,"idle") end
        if p.state=="down" and p.grounded then
            p.fallTime=p.fallTime+dt
            if p.fallTime>=1.12 then
                if active then story.down();if story.status=="result" then finishEncounter();return else phase="lost" end
                else
                    phase="lost"
                    if run then run:show("lost") end
                end
            end
        end
    else
        sprint.advanceAttackStep(p,dt)
        daoInk.advance(p,dt,b,motion,clamp)
        if (airMelee and p.t<p.move.time*p.move.start) or stridePunch then p.x=p.x+p.vx*dt end
        -- 突进刺：冲刺段带位移，接触前后收住（P0-4）
        if p.move and p.move.lunge then
            local t=p.t/p.move.time
            local drive=clamp((t-.10)/.28,0,1)*clamp((.66-t)/.20,0,1)
            -- Preserve travel per animation phase when adjusting this skill's duration.
            local step=(200+700*drive)*drive*dt*(.70/p.move.time)
            p.x=clamp(p.x+p.dir*step,b[1],b[2])
        end
        if p.punchKind=="run" then
            p.x=p.x+p.dir*(p.t<.42 and 240 or 115)*dt

        end
        if weapons[p.w].shot and p.state=="special" and p.t>.22 and p.t<.70 then p.x=p.x-p.dir*170*dt end
        resolve(p,foes)
    end
    if p.hitFollow then
        if not p.grounded or (p.state~="light" and p.state~="idle") then
            p.hitFollow=nil
        else
            local step=p.hitFollow*(1-math.exp(-13*dt))
            p.x=p.x+step
            p.hitFollow=p.hitFollow-step
            if math.abs(p.hitFollow)<.03 then p.hitFollow=nil end
        end
    end
    p.x=clamp(p.x,b[1],b[2])
    local oldHeight=p.alt
    local wasAir=not p.grounded
    p.airTime=wasAir and ((p.airTime or 0)+dt) or 0
    local gravity=1000
    if wasAir then
        local diving=p.punchKind=="air" and p.t>=.16
            or p.move and p.move.air and p.t>=p.move.time*p.move.start
        if diving then
            local speed=p.w==3 and 490 or p.w==4 and 450 or 420
            p.x=clamp(p.x+p.dir*speed*dt,b[1],b[2])
            p.vy=-speed*math.tan(math.rad(30))
            gravity=0
        elseif p.w==1 and p.state=="light" and p.weaponAction=="air" and p.t<=p.shotWind then
            p.x=clamp(p.x+p.dir*145*dt,b[1],b[2])
        end
    end
    p.vy=p.vy-gravity*dt
    p.alt=p.alt+p.vy*dt
    local floor=0
    if field.terrain then
        local crate,edge=field.street.block(field.terrain,previousX,p.x,oldHeight,7)
        if crate then p.x=edge+(p.x>=previousX and -.01 or .01);p.vx=0 end
        local deck=field.terrain.map.deck
        if deck and p.vy>0 and oldHeight<deck.y and p.alt>=deck.y
            and field.street.block(field.terrain,p.x,p.x,deck.y,0) then
            p.alt,p.vy=deck.y-.1,0
        end
        local stride=not wasAir and math.abs(p.x-previousX) or 0
        floor=field.street.floor(field.terrain,p.x,oldHeight,stride,previousX)
        if field.terrain.map.road and not wasAir and p.vy<=0 and math.abs(oldHeight-floor)<=stride+.02 then p.alt=floor end
    end
    if p.x>=platform.left and p.x<=platform.right and oldHeight>=platform.height-.001 then floor=platform.height end
    p.grounded=p.vy<=0 and p.alt<=floor
    if p.grounded then
        p.airRun=nil
        if wasAir then
            p.land=clamp(-p.vy/3000,.06,.16);p.landDuration=p.land
            if weapons[p.w].shot then feedback.land(fx,p.x,90+floor,p.dir,-p.vy) end
            sound("land-real")
            if p.w==4 and p.move and p.move.air then
                p.t=math.max(p.t,p.move.time*math.max(.65,p.move.contact))
            elseif p.move and p.move.air and p.w==2 then
                for i=1,10 do fx[#fx+1]={x=p.x,y=93+floor,vx=(i%2==0 and 1 or -1)*(36+i*8),vy=10+4*i,life=.22,c=0xffceb892} end
            end
        end
        p.alt=floor;p.vy=0
    end
    local forward=not p.grounded and clamp((p.x-previousX)*p.dir/(155*dt),0,1) or 0
    if not (p.move and p.move.air) then forward=0 end
    if p.vy<0 then forward=forward*clamp((p.alt-floor)/36,0,1) end
    p.flight=(p.flight or 0)+(forward-(p.flight or 0))*(1-math.exp(-12*dt))
    p.moving=axis~=0 and p.state=="idle"

end
local function drawDodgeEchoes(a)
    if a.state=="dodge" and a.t<.25 then
        local t=a.t/.25
        for i=1,2 do
            local pulse=math.sin(math.pi*t)^1.3
            local x=a.x-a.dir*(8+8*t+i*3)
            local y=90+(a.alt or 0)+19+i*9
            local length=(i==1 and 39 or 27)*pulse
            local mid=V(x-a.dir*length*.58,y+2*pulse)
            local color=C(math.floor(122*pulse)*0x1000000+0xc5e3df)
            trails:drawSegment(V(x,y),mid,.8*pulse,color)
            trails:drawSegment(mid,V(x-a.dir*length,y+pulse),.45*pulse,color)
        end
    end
end
local bodyLine=line
local guardPoses={
    [3]={19,17,.22}, [4]={29,32,1.94}, [1]={34,34,-.43},
    [6]={21,25,.68},
}
local function updateWeaponPose(a,bakedWeapon,walkFrame,daoContactX,illustratedMuzzle)
    local s=a.state
    local face=a.dir
    local swing=(s=="light" or s=="special" or s=="brace")
    local wind,finish=timings(a)
    local load=swing and math.sin(clamp(a.t/wind,0,1)*math.pi/2) or 0
    local drive=swing and clamp((a.t-wind+.085)/.10,0,1) or 0
    local recover=swing and clamp((finish-a.t)/.21,0,1) or 1
    local extension=(-9*load+31*drive)*recover
    local dodgePose=s=="dodge" and clamp(math.min(a.t/.055,(.40-a.t)/.14),0,1) or 0
    dodgePose=dodgePose*dodgePose*(3-2*dodgePose)
    local crouch=24*dodgePose+(s=="brace" and 12 or 0)
    local gait=a.gait or 0
    local walk=gait*math.sin(a.step*2*math.pi)
    local armSwing=gait*(1+.33*(a.runBlend or 0))*math.cos(a.step*2*math.pi-.25)
    -- 摆臂：手与武器随对侧腿前后摆动，走约 ±6px、跑约 ±18px（GAIT-12）
    local armSwingPx=(6+12*(a.runBlend or 0))*armSwing
    local function freeArm(phase)
        local forward=math.max(0,phase)
        return 5*gait+11*phase+4*forward,3*forward
    end
    local rearSwing,rearLift=freeArm(-armSwing)
    local down=s=="down"
    local kneel=down and ease((a.fallTime-.045)/.31) or 0
    local fall=down and ease((a.fallTime-.44)/.46) or 0
    local settle=down and math.sin(math.pi*clamp((a.fallTime-.90)/.18,0,1)) or 0
    local impact=(s=="hurt" or down) and (.38+.62*ease(a.t/.065))*(1-ease((a.t-.095)/.345)) or 0
    local side=a.impactSide or -1
    local breath=math.sin(clock*3.1)*(1-fall)
    local casual=(a.relaxed or 0)*(1-(a.runBlend or 0))
    local ready=(a.combatLean or 0)*(s=="idle" and 1 or 0)
    local hipBase=45-ready*3+casual*7-crouch
    local hip=hipBase+gait*(1-math.cos(a.step*4*math.pi))*(1.35+2*(a.runBlend or 0))+breath*(1.2-.65*gait)
    hip=hip+casual*gait*.8*math.sin(a.step*4*math.pi-.6)
    -- 跑动时重心下沉约 4px，支撑腿自然弯曲缓冲（GAIT-05：跑步支撑相膝屈 40~50°）
    hip=hip-(a.runBlend or 0)*4
    hip=hip-8*impact-24*kneel
    local lean=extension*.50+17*dodgePose+side*16*impact+5*kneel-10*fall
    local q=a.move and motion.sample(a.move,a.t/a.move.time)
    if q then hip=motion.hipHeight(q.drop);lean=(q.torsoLean or q.lean)*1.25 end
    local landingPose=0
    if q and a.move.heavyDive then
        local progress=a.t/a.move.time
        landingPose=ease((progress-.23)/.36)*(1-ease((progress-.66)/.34))
        hip=hip-9*landingPose
    end
    local flight=a.flight or 0
    lean=lean+13*flight
    local compression=(a.land or 0)>0 and math.sin(math.pi*(1-a.land/(a.landDuration or .16))) or 0
    hip=hip-38*(a.landDuration or 0)*compression
    local yaw=q and q.yaw or 1
    local front=q and a.move.spin and q.depth or 0
    local shift=(q and q.shift or 0)-(a.recoil or 0)
    if q and a.move.spin then shift=shift*(1-front*.88) end
    if s=="idle" and a.grounded then lean=lean+gait*4 end
    local guard=a.guardBlend or 0
    hip=hip-guard*5
    lean=lean+guard*2
    shift=shift-guard*2-guard*guardRule.impact(a)*3
    local collapse=-1.40*fall+.035*settle

    local function pos(x,y,z)
        return a.x+face*(shift+(z or 0)*front+x*yaw*math.cos(collapse)-y*math.sin(collapse)),90+(a.alt or 0)+7*fall+x*math.sin(collapse)+y*math.cos(collapse)
    end
    local function rod(x,y,xx,yy,r,c)
        local ax,ay=pos(x,y);local bx,by=pos(xx,yy)
        line(ax,ay,bx,by,r,c)
    end
    local shadowY=field.terrain and 90+field.street.floor(field.terrain,a.x,a.alt or a.leapHeight or 0) or (a.x>=platform.left and a.x<=platform.right and (a.alt or 0)>=platform.height) and 90+platform.height or 90
    heroArt.groundShadow(bodyLine,a,shadowY,walkFrame)
    local hipSway=walk*1.4
    if q then
        local t=a.t/a.move.time
        local step=clamp(t/(a.move.start+.05),0,1)
        local back=clamp((t-.78)/.22,0,1)
        local stride=a.move.spin and 8 or (a.w==2 and 12 or 10)
        local entry=a.move.stepEntry or 0
        a.frontStep=(entry+(stride-entry)*step)*(1-back)
    end
    -- 放松姿态只折掉七成前倾，跑动时仍保留明显的小幅前倾
    local shoulder=(lean+5+ready*4)*(1-casual*.75)
    if not q and a.grounded and (s=="idle" or s=="guard" or s=="brace" or swing) then
        shoulder=shoulder*(a.combatLean or 0)
    end
    if (a.w==1) and swing then
        local steady=ease(a.t/.16)*(1-ease((a.t-finish+.15)/.15))
        shoulder=shoulder*(1-steady)
    end
    shoulder=shoulder+casual*(1.2+1.1*gait+1.6*walk-.95*armSwing)
    -- 跑动前倾：不受战斗姿态开关（combatLean）影响，无敌人奔跑同样保留小幅前倾（ACT-MOVE-05）
    shoulder=shoulder+9*(a.runBlend or 0)
    shoulder=shoulder+(19-shoulder)*landingPose
    local fold=q and q.fold or 0
    local waist=lean*.20
    if a.showImpact then
        local chestX,chestY=pos((waist+shoulder)*.5,hip+19-fold*.5)
        particles(chestX,chestY,0xffffd698)
        a.showImpact=nil
    end
    local px,py=pos(hipSway*casual,hip)
    local neckX,neckY=pos(shoulder,hip+28-fold)
    local dx,dy=neckX-px,neckY-py
    local torsoTurn=math.atan(dx,dy)
    -- Keep the weapon reference dimensions used by the hit geometry.
    local torsoWidth=210*.175*face
    local torsoHeight=clamp(math.sqrt(dx*dx+dy*dy),24,32)/.44
    local function coatPoint(u,v)
        local x=(u-.48)*torsoWidth
        local y=(v-.18)*torsoHeight
        return px+x*math.cos(torsoTurn)+y*math.sin(torsoTurn),py-x*math.sin(torsoTurn)+y*math.cos(torsoTurn)
    end
    local bagX,bagY=coatPoint(.35,.23)
    local rimX,rimY=coatPoint(.21,.69)
    quiver.visible=a.w==1
    if quiver.visible then
        local dx,dy=rimX-bagX,rimY-bagY
        quiver.position=V(bagX,bagY)
        quiver.angle=math.deg(math.atan(dx,dy))
        quiver.scaleX=face*16/quiver.width
        quiver.scaleY=math.sqrt(dx*dx+dy*dy)/(.65*quiver.height)
    end
    if a.w==0 then
        for _, weapon in pairs(gear) do weapon.visible=false end
        scratches.contact(nil);a.scrapeX=nil
        a.lastGrip=nil
        return
    end
    local blade=a.w==2 or a.w==4
    local handX=(blade and 27 or 34)+extension
    local handY=hip+(blade and 25 or 19)
    handX=handX-guard*16;handY=handY+guard*10
    local angle=blade and (.92+load*.95-drive*2.65*recover) or (.19-load*.10-drive*.09)
    if blade and not q then
        local rest=motion.sample(motion.light[a.w][1],0)
        handX=rest.hand-guard*10;handY=rest.height+hip-45+guard*2;angle=rest.angle+guard*.24
    end
    if q then
        handX=q.hand;handY=q.height+q.depth*8;angle=q.angle
        local m=a.move
        local t=a.t/m.time
        local event=a.hit and a.hit.martial
        if event and t>=m.start and t<=(m.tailEnd or m.contact+.12) and (not m.air or a.w~=4 or daoCelEdge(a,t)) then
            field.martial.ink(trails,a,event,field,endpoints(a,q,m.sweepTrail))
        end
        if a==p and a.w==4 and daoCelEdge(a,t) then
            if not m.air and not m.spin and not (a.combo==2 and a.state=="light") then
                local hx,hy,tx,ty=endpoints(a,q)
                if t>=m.start and t<=m.contact+.15 then
                    trails:drawSegment(V(a.x+a.dir*(hx*.35+tx*.65),90+hy*.35+ty*.65),
                        V(a.x+a.dir*tx,90+ty),1.1,C(0xb9eed5a3))
                end
            end
        elseif a==p and a.w==3 then
            heroArt.spearFlash(a,t,trails)
        elseif a.w~=4 and (blade or m.rising or m.press or (m.sweepTrail and t>=m.tailStart)) then
            bladeTrail(a,m,t)
        elseif a.w~=4 and (m.sweepTrail or m.name:find("刺",1,true)) then
            thrustWind(a,m,t,q)
        end
    end
    handX=handX+13*flight
    if a.w==3 and not q then handX=22+13*flight;handY=hip+10;angle=.27 end
    if s=="brace" then handX=18;angle=.05 end
    if s=="dodge" then angle=angle+((blade and 1.8 or .60)-angle)*dodgePose end
    handX=handX-11*impact
    handY=handY+7*impact
    local bash=a.w==6 and s=="special"
    local reload=swing and a.sounded and not bash and clamp((a.t-wind)/(finish-wind),0,1) or 0
    local fetch=math.sin(math.pi*reload)^1.4
    local bowTime=a.w==1 and s=="light" and a.t or 0
    local raise=ease(bowTime/.36)*(1-ease((bowTime-.70)/.18))
    if weapons[a.w].shot then
        handX=(a.w==1 and 22 or 20)+13*flight;handY=hip+(a.w==1 and 18 or 21);angle=.025
        if a.w==1 then handX=14+25*raise+13*flight;handY=hip+4+18*raise;angle=-.66*(1-raise) end
        if a.w==6 then angle=angle+fetch*1.22;handX=handX-14*fetch;handY=handY-10*fetch end
        if bash then
            local brace=ease(a.t/.11)*(1-ease((a.t-.26)/.12))
            local lift=ease((a.t-.23)/.13)*(1-ease((a.t-.42)/.25))
            handX=24-9*brace+3*lift;handY=hip+20+4*brace+13*lift
            angle=.025+.20*brace+.83*lift
        end
    end
    -- Carry the prop closer to the hip between encounters.
    local swordReach=a.w==4 and q and math.sin(math.pi*clamp(a.t/a.move.time,0,1)) or 0
    if a.w==4 then handX=handX-5*(1-swordReach) end
    local carry=casual*(1-guard)
    local carryAngle=({-.93,0,1.55,.55,-.35,-.40})[a.w]
    handX=handX+(15+2*walk-handX)*carry
    handY=handY+(hip+5-walk-handY)*carry
    local sway=a.w==3 and .015 or .045
    angle=angle+(carryAngle-sway*walk-angle)*carry
    if a.w==3 then handY=handY+(2+.8*armSwing)*carry end
    -- 摆臂改为绕肩旋转：手沿弧线走，肩-肘-腕链长不变，袖子不会被拉长（GAIT-12、GEN-05）
    local shX,shY=shoulder+4,hip+25-fold
    local swingAng=math.rad((14+18*(a.runBlend or 0))*armSwing)*(1-guard)
    if swingAng~=0 then
        local ca,sa=math.cos(swingAng),math.sin(swingAng)
        local hdx,hdy=handX-shX,handY-shY
        handX=shX+hdx*ca-hdy*sa
        handY=shY+hdx*sa+hdy*ca
    end
    local block=guardPoses[a.w]
    handX=handX+(block[1]-handX)*guard
    handY=handY+(hip+block[2]-handY)*guard
    angle=angle+(block[3]-angle)*guard
    if a.w==1 and guard>0 then
        -- Rotate the handle around the midpoint of the two string attachments.
        local radius=(grips[1]-105/384)*gripReach[1]/(1-grips[1])
        local turn=angle+.65*ease((guard-.18)/.82)
        handX=handX+radius*(math.cos(turn)-math.cos(angle))
        handY=handY+radius*(math.sin(turn)-math.sin(angle))
        angle=turn
    end
    if down then
        handX=handX+(2-handX)*fall
        handY=handY+(hip+16-handY)*fall
        angle=(angle-.32*kneel)*(1-fall)^2-collapse+.025*fall
    end
    local dragging=not bakedWeapon and a.w==4 and s=="idle" and a.grounded and not down
    local groundEdge
    if dragging then
        carry=0
        handX=1+1.2*walk
        handY=hip+4
        angle,groundEdge=daoEdge.dragAngle(gear[4],grips[4],gripReach[4],handY)
    end
    local previous=a.gripFrom
    if previous and previous[4]==a.w and previous[5]==face and a.t<.11 then
        local blend=ease(a.t/.11)
        handX=previous[1]+(handX-previous[1])*blend
        handY=previous[2]+(handY-previous[2])*blend
        angle=previous[3]+((angle-previous[3]+math.pi)%(2*math.pi)-math.pi)*blend
    end
    local co,si=math.cos(angle),math.sin(angle)
    if q and a.w==4 and not a.move.spin then
        -- Bring the common handle into reach before solving either elbow.
        for pass=1,3 do
            for _,near in ipairs({true,false}) do
                local grip=near and 12 or 3
                local wx,wy=pos(handX+co*grip,handY+si*grip,5)
                local lx=(near and -.16 or -.06)*torsoWidth
                local ly=.35*torsoHeight
                local sx=px+lx*math.cos(torsoTurn)+ly*math.sin(torsoTurn)
                local sy=py-lx*math.sin(torsoTurn)+ly*math.cos(torsoTurn)
                local dx,dy=wx-sx,wy-sy
                local r=math.sqrt(dx*dx+dy*dy)
                if r>38 and math.abs(yaw)>.3 then
                    handX=handX-dx*(1-38/r)/(face*yaw)
                    handY=handY-dy*(1-38/r)
                end
            end
        end
    end
    local grip=a.lastGrip or {}
    grip[1],grip[2],grip[3],grip[4],grip[5]=handX,handY,angle,a.w,face
    a.lastGrip=grip
    local len=gripReach[a.w]-9
    local guardProjection=1-guard*(a.w==3 and .41 or 0)
    local function along(n) return handX+n*co*guardProjection*(q and q.bladeYaw and q.bladeYaw/q.yaw or 1),handY+n*si+(q and q.tipDepth*10*n/(len+9) or 0) end
    local endX,endY=along(len);local tipX,tipY=along(len+9)
    local bx,by=along(blade and -8 or -37)
    for i,n in pairs(gear) do n.visible=i==a.w end
    local sprite=gear[a.w]
    local gx,gy=pos(handX,handY,5)
    local tx,ty=pos(tipX,tipY,5)
    if a.groundBurst then
        a.groundBurst=nil
        local floor=90+(a.alt or 0)
        local function edgeX(u)
            return gx+(tx-gx)*u
        end
                    for i=1,28 do
                        local side=i%2==0 and 1 or -1
                        fx[#fx+1]={soil=true,x=edgeX(.50+.035*((i*5)%11)),y=floor+2,
                            vx=side*(29+(i*37)%111),vy=28+(i*23)%83,
                            radius=1.6+(i%6)*.55,life=.20+(i%7)*.036}
                    end
                    for j=1,12 do
                        local duration=.30+.04*(j%4)
                        fx[#fx+1]={dust=true,x=edgeX(.52+.03*((j*7)%11)),y=floor+3,
                            vx=(j%2==0 and 1 or -1)*(22+5*j),vy=46+j%5*9,
                            life=duration,duration=duration,base=floor,radius=4+j%4}
                    end
    end
    local dx,dy=tx-gx,ty-gy
    sprite.anchor=V(grips[a.w],gripHeights[a.w])
    sprite.position=V(gx,gy)
    sprite.angle=-math.deg(math.atan(dy,dx))
    sprite.scaleX=math.sqrt(dx*dx+dy*dy)/(sprite.width*(1-grips[a.w]))
    sprite.scaleY=face*(len+9)/(sprite.width*(1-grips[a.w]))*(a.w==4 and daoEdge.thickness or blade and 1.32 or 1.12)*(dragging and -1 or 1)
    if q and a.move.spin then
        -- Mirror longitudinally. Rotating the broadside texture 180 degrees
        -- would invert its edge. Rolling it flat reveals a narrow spine.
        local side=dx>=0 and 1 or -1
        sprite.angle=-math.deg(math.atan(dy*side,math.abs(dx)))
        sprite.scaleX=sprite.scaleX*side
        sprite.scaleY=math.abs(sprite.scaleY)*(1-.79*q.flat)
        if not bakedWeapon and q.flat>.2 then
            line(gx+dx*.19,gy+dy*.19,tx,ty,.72*q.flat,0xffd9dfcb)
        end
    end
    local edgeContact=groundEdge and daoEdge.point(sprite,groundEdge[1],groundEdge[2])
    if not daoContactX and edgeContact and (a.alt or 0)==0 and math.abs(edgeContact.y-90)<2 then
        daoContactX=edgeContact.x
    end
    scratches.drag(a,daoContactX,clock,fx)
    if a.w==4 then sprite.opacity=1 end
    local release=weaponDrop.apply(a,sprite,90,droppedModels[a.w])
    local draw=ease((bowTime-.40)/.22)
    local fullDraw=38
    local tension=draw*(1-ease((bowTime-wind)/.035))
    local nockX,nockY=along(-16-(fullDraw-16)*tension)
    -- Image-relative contact points use the identical scale and rotation as the prop.
    local function propPoint(u,v)
        local forward=(u-grips[a.w])*sprite.width*sprite.scaleX
        local vertical=(v-gripHeights[a.w])*sprite.height*sprite.scaleY*face
        return handX+co*forward-si*vertical,handY+si*forward+co*vertical
    end
    local muzzleX,muzzleY=propPoint(.985,.47)
    local flameAttack=a==p and flameJ.active(a)
    if flameAttack and illustratedMuzzle and a.t<a.shotWind then
        flameJ.warm(a.x+(illustratedMuzzle[1]-128)*.5*face,90+(a.alt or 0)+(208-illustratedMuzzle[2])*.5,
            face,a.t/a.shotWind)
    end
    for _,shot in ipairs(shots) do
        if shot.awaitingPose and shot.w==a.w then
            local x,y=muzzleX,muzzleY
            if a.w==1 and not illustratedMuzzle then
                x,y=along(-fullDraw+shotArt[1][2]*.92)
            end
            if illustratedMuzzle then
                shot.x=a.x+(illustratedMuzzle[1]-128)*.5*face
                shot.y=90+(a.alt or 0)+(208-illustratedMuzzle[2])*.5
            else
                shot.x,shot.y=pos(x,y,5)
            end
            if a.weaponAction=="air" then
                local speed=weapons[a.w].shot*1.18
                shot.v=a.dir*speed
            end
            shot.awaitingPose=false
            if shot.extraArrow then shot.y=shot.y+7 end
            a.releaseShown=true
            if shot.martialAngle then
                local speed=math.abs(shot.v)
                shot.v=shot.dir*speed*math.cos(shot.martialAngle)
                shot.vy=speed*math.sin(shot.martialAngle)
            end
            if shot.martialAngle or shot.extraArrow then
                if flameAttack then flameJ.projectile(shot)
                elseif a==p and bowJ.active(a) then bowJ.projectile(shot) end
            elseif shot.windArrow then
                addShake(bowJ.release(shot,clock))
            elseif flameAttack then
                addShake(flameJ.release(shot,clock,a.weaponAction=="attack" and 90+(a.alt or 0) or nil))
            elseif shot.w~=1 then feedback.shot(fx,shot.w,shot.x,shot.y,shot.dir) end
            shot.limitX=a.x+shot.dir*playerReach[shot.w]
            shot.origin=a.x -- sweep from the shooter through the illustrated muzzle on release
            a.recoil=a.w==6 and 9 or 2
        end
    end
    if a.w==1 and not release then
        local nx,ny=pos(nockX,nockY,5)
        for _,side in ipairs({-1,1}) do
            local x,y=propPoint(105/384,side==1 and 1-8/288 or 1-278/288)
            local ex,ey=pos(x,y,5)
            stringInk:drawSegment(V(ex,ey),V(nx,ny),.55,C(0xffddd3af))
        end
    end
    if not bakedWeapon and (a.w==1) then
        local rx,ry=along(-12)
        -- Animate the retrieval relative to the mouth of the worn quiver.
        local function retrieve(t,startX,startY,endX,endY)
            local ox,oy=pos(0,0,5)
            local reachX,reachY=(rimX-ox)*face,rimY-oy
            local lift=ease(t/.34)
            local dip=ease((t-.34)/.17)
            local clear=ease((t-.53)/.18)
            local place=ease((t-.71)/.29)
            local x=startX+(reachX+5-startX)*lift-5*dip-4*clear
            local y=startY+(reachY+12-startY)*lift-12*dip+19*clear
            local clearance=8*math.sin(math.pi*place)
            return x+(endX-x)*place,y+(endY-y)*place+clearance,place
        end
        if a.w==1 then
            local idleX,idleY=shoulder-5-7*walk+(rearSwing+7*walk)*carry,hip-3+rearLift*carry
            local relax=ease((bowTime-.69)/.19)
            local fingerX,fingerY=along(-16-(fullDraw-16)*draw)
            local place
            rx,ry,place=retrieve(bowTime/.40,idleX,idleY,fingerX,fingerY)
            rx=rx+(idleX-rx)*relax
            ry=ry+(idleY-ry)*relax
            rx=rx+(shoulder+4-rx)*guard;ry=ry+(hip+19-ry)*guard
            if bowTime>=.40*.51 and bowTime<wind then
                local x,y=pos(rx,ry,5)
                local pitch=-1.83+(1.83+angle)*place
                carriedArrow.visible=true;carriedArrow.position=V(x,y)
                carriedArrow.angle=-math.deg(math.atan(math.sin(pitch),face*math.cos(pitch)))
                carriedArrow.scaleX=shotArt[1][2]/carriedArrow.width;carriedArrow.scaleY=face*carriedArrow.scaleX
            end
        end
    end
    if not weapons[a.w].shot and not q and swing and drive>0 and recover>.9 then
        rod(endX-18,endY+5,tipX+8,tipY+5,.8,0xccffe2a6)
    end
end
local villagers,villagerMoves={},{}
for i,id in ipairs({14,8,8}) do
    villagers[i-1],villagerMoves[i-1]=require("Game.story-actor")(root,80,90,id,false)
end

local dialogue=require("Game.dialogue")
local fieldReader=dialogue.new()
local fieldStyle=require("Game.dialogue-view")
local fieldView=fieldStyle.new(root,"Game/assets/fonts/sarasa-mono-sc-regular.ttf")
fieldView.node.order=19
fieldView.node.visible=false
local fieldFace,fieldName
local drawHero=heroArt.renderer(root,updateWeaponPose,{
    spearContact=function(key,cel,s)
        if phase~="fight" or not p.move then return end
        local hits=p.hit
        if p.move.sweepTrail then
            p.tailHit=p.tailHit or {}
            hits=p.tailHit
        end
        daoFxHit(p,foes,damage,key,cel,s,hits,spearPower(p.move),spearFxFrames)
    end,
    bladeContact=function(key,cel,s,hits,power)
        if phase=="fight" then daoFxHit(p,foes,damage,key,cel,s,hits,power) end
    end,
    gear=gear,quiver=quiver,stringInk=stringInk,heldAmmo={carriedArrow}
})
local function render(dt)
    local scale=math.min(D.View.size.width/960,D.View.size.height/540)
    local shakeAmp=shakeT*shakeT*10
    local shakeX=shakeAmp*math.sin(clock*67.1)
    local shakeY=shakeAmp*math.sin(clock*83.7+1.3)
    local crossroads=active and story.id=="C" and not story.route
    for i,sign in ipairs(field.roadSigns) do
        sign.visible=crossroads and campaign.mode=="play" and not hud.open()
        if sign.visible then
            local name=story.roads[i][2]
            sign.text=story.done[i] and name.." · 已完成" or (story.nearRoad(p.x)==i and "F  " or "")..name
        end
    end
    local camera=field.camera
    if crossroads or active and story.id=="H" then
        camera=0;field.camera=0
    elseif arena~=1 then
        -- Pan only when the player crosses the 42% or 58% screen mark.
        local target=clamp(camera,p.x-557,p.x-403)
        local limits=run and run.plan.map.camera
        camera=clamp(camera+(target-camera)*(1-math.exp(-12*(dt or 0))),limits and limits[1] or -960,limits and limits[2] or 960)
        field.camera=camera
    end
    local view=field.intro.view(field.entrance)
    local zoom=view and 1+.6*view.focus or 1
    local cx,cy=camera+480,270
    local lift=0
    if field.terrain and field.terrain.map.roofCamera then
        local target=clamp(p.alt-235,0,195)
        local previous=field.terrain.cameraLift or 0
        lift=previous+(target-previous)*(1-math.exp(-15*(dt or 0)))
        field.terrain.cameraLift=lift
        cy=cy+lift
    end
    if view then
        cx=cx+(field.entrance.actor.x-cx)*view.focus
        cy=math.max(270/zoom,270-105*view.focus)
    end
    scale=scale*zoom
    root.scaleX,root.scaleY=scale,scale
    backgrounds[1].x=camera*(1-saltPanTravel/1920)
    root.position=V((-cx+shakeX)*scale,(-cy+shakeY)*scale)
    local left,bottom=cx-shakeX-480/zoom,cy-shakeY-270/zoom
    hud.layer.position=V(left,bottom)
    hud.layer.scaleX,hud.layer.scaleY=1/zoom,1/zoom
    field.drawIntro(field.entrance,view,zoom,left,bottom)
    kit.x=24+camera;health.x=934+camera
    banner.x=480+camera;note.x=480+camera
    scratches.render(clock)
    trails:clear();ink:clear();stringInk:clear();carriedArrow.visible=false
    if run then
        local warning=not run.screen and p.hp>0 and (run.announcement or run.warningX and run.warningKind)
        run.warningView:render(warning,run.wait,run.warningX,90+(run.warningX and field.street.spawnHeight(run.plan.map,run.warningX,run.warningSurface) or 0))
        field.difficulty.draw(field.bossMark,not run.screen and run.boss)
    end
    local dummy=foes[1]
    rack.visible=arena==1
    if arena==1 then


        for j=-26,53 do
            local x=j*36+8*math.sin(j*2.3)
            local y=86+5*math.sin(j*1.73)
            line(x,y,x+3+j%5,y+.6,.65,0x827f654b)
        end
        local cx=dummy and dummy.x or rackX
        line(cx-14,90,cx+14,90,2,0x55363231)
    end
    for _,fallen in ipairs(fallenRaiders) do raiders.draw(fallen) end
    for _,enemy in ipairs(foes) do
        if enemy.raider then raiders.draw(enemy) end
        if enemy.quake then require("Game.endless-porter").drawWave(enemy.quake,line) end
    end
    if run then
        field.endlessBoss=run.survivalView:render(run.survival,foes,left,left+960/zoom,bottom,bottom+540/zoom,run.screen)
    end
    dummyBody.visible=dummy~=nil and not dummy.raider
    dummyStand.visible=dummyBody.visible;dummyHead.visible=dummyBody.visible
    if dummyBody.visible then
        local ps=dummyScale
        dummyStand.scaleX=ps;dummyStand.scaleY=ps
        dummyBody.scaleX=ps;dummyBody.scaleY=ps
        dummyHead.scaleX=ps;dummyHead.scaleY=ps
        dummyStand.position=V(dummy.x,90)
        dummyBody.position=V(dummy.x,90+dummyStand.height*ps-1)
        local wind=dummy.windup and ease(1-dummy.windup/1.8) or 0
        local bodyAngle=swingAt(dummy.bodySwing,dummy.t,18,5)-8*wind
        local neck=math.rad(bodyAngle)
        local length=(dummyBody.height-2)*ps
        dummyBody.angle=bodyAngle
        dummyHead.position=V(dummy.x+length*math.sin(neck),dummyBody.y+length*math.cos(neck))
        dummyHead.angle=swingAt(dummy.headSwing,dummy.t,22,6)-8*wind
        if wind>0 then dot(dummy.x,185,2+wind*2,0xffffc96c) end
    end
    flameJ.beginFrame()
    local heroSprite,heroCel=drawHero(p,clock)
    bowJ.drawPose(p,heroSprite,heroCel,clock)
    flameJ.render(shots,clock+(finisher.node and finisher.time or 0),finisher.node and finisher.node.order+1)
    bowJ.render(shots,clock+(finisher.node and finisher.time or 0),finisher.node and finisher.node.order+1)
    for id,model in pairs(droppedModels) do
        model.visible=p.state=="down" and p.dropped~=nil and p.w==id
        if model.visible then gear[id].visible=false end
    end
    if p.state~="special" or p.w~=4 then p.inkTime=nil end
    for _,b in ipairs(shots) do
        if (b.w==1 and b.enemy) and b.flight then
            local speed=math.sqrt(b.v*b.v+b.vy*b.vy)
            local ux,uy=b.v/speed,b.vy/speed
            local shaft=b.crossbow and 27 or 40
            local tail=V(b.x-shaft*ux,b.y-shaft*uy)
            local age=math.min(.066,b.flight)
            local endPoint=V(tail.x-b.v*age,tail.y-b.vy*age-.5*b.gravity*age*age)
            trails:drawSegment(endPoint,tail,1.6,C(0xb0473227))
            trails:drawSegment(endPoint,tail,.82,C(0xffffdf91))
            trails:drawSegment(tail,V(b.x-4*ux,b.y-4*uy),1.45,C(0xffffedbb))
            b.sprite.scaleY=b.dir*b.sprite.scaleX
        end
        if b.martialSource=="blade_arc.1" then field.martial.waveFrame(b.sprite,b.flight or 0) end
        b.sprite.position=V(b.x,b.y)
        b.sprite.angle=-math.deg(math.atan(b.vy,b.v))
    end
    drawDodgeEchoes(p)
    impactInk:clear()
    for _,f in ipairs(fx) do
        if f.feedback then
            feedback.draw(impactInk,f)
        elseif f.dust then
            local u=f.life/f.duration
            local y=math.max(f.base,f.y)
            dot(f.x,y,f.radius*(1.6-u),math.floor(98*u)*0x1000000+0xb9a183)
        elseif f.soil then
            local r=f.radius*math.min(1,f.life/.09)
            if f.y>=90 then
                dot(f.x,f.y,r,0xff624a34)
                dot(f.x-.23*r,f.y+.24*r,r*.72,0xffc79d68)
            end
        elseif f.impact then
            impactInk:drawSegment(V(f.x,f.y),V(f.x-f.vx*.065,f.y-f.vy*.065),
                math.min(1.25,f.life*20),C(f.c))
        else line(f.x,f.y,f.x-f.vx*.026,f.y-f.vy*.026,1,f.c) end
    end
    if run then hud.status.order=run.town and run.screen=="town" and not run.town.page and 251 or 0 end
    hud.render(p,run and run.survival.wallet.balance or active and story.loadout and story.loadout.coins or 0,active and story.title or arenas[arena].name,nil,weapons[p.w].name,weapons[p.w].light,camera,allowed,arena)
    if run then
        health.visible=false;shadeMap.visible=false
        run.battleHud:update(run,p,foes,not run.screen and field.deckAction(),dt or 0)
        run.choice:update(dt or 0)
        run.experience:update(run.growth,dt or 0,run.screen,field.endlessBoss)
        kit.text=""
    else
        health.text=arena==2 and ("已撤离 "..campaign.saved.." / 2") or arena==3 and (campaign.doorReady and "走入东门" or "等乡亲入城") or "盐场操练"
        kit.text=campaign.hint(p) or ""
    end
    banner.text="";note.text=""
    local camp=active and story.id=="C" and story.route==1
    field.passTorches.visible=active and story.id=="F"
    field.shipPoles.visible=active and story.id=="E"
    field.forkReeds.visible=active and story.id=="D"
    field.reeds.visible=active and story.id=="C" and story.route==3 or false
    field.brazier.visible=camp or false
    field.flame.visible=camp and story.step==2 or false
    if field.flame.visible then
        local elapsed=story.time-story.ignitedAt
        local frame=math.floor(elapsed*12)%8
        field.flame.textureRect=D.Rect(frame%4*128,frame//4*128,128,128)
        field.flame.size=D.Size(128,128)
        local growth=math.min(1,elapsed/.22)
        field.flame.scaleX=(32+22*growth)/128
        field.flame.scaleY=(10+45*growth)/128
    end
    local guiding=active and story.id=="A" and campaign.mode=="play" and not story.paused
    local searching=active and story.id=="G" and phase=="fight" and campaign.mode=="play" and not hud.open() and not story.paused
    local assault=active and story.id=="H" and phase=="fight" and campaign.mode=="play" and not hud.open() and not story.paused
    local questVisible=active and campaign.mode=="play" and phase=="fight" and not story.paused
    practicePanel(not hud.open() and (guiding or (questVisible and not (assault and view))),p.w,story,p.x)
    field.callText.visible=searching and story.lastCall~=nil and story.t-story.lastCall<1.3
    field.bossHp((run and not run.screen and field.endlessBoss) or assault and not view and story.leader and story.leader.hp>0 and not finisher.node and story.leader or nil,dt)
    if searching then
        field.callText.position=V(p.x,216+(p.alt or 0))
    end
    kit.y=34+lift
    if not run and (not active or story.id=="A" and not guiding or story.id=="patrol" and story.paused) then box(camera,lift,960,68,0xf31d2b31) end
    if arena==1 and campaign.mode=="play" and math.abs(p.x-exitX)>=65 then
        kit.text="随地换武器　1 长枪　2 双手刀　3 弓　4 火铳"
    elseif arena==1 and math.abs(p.x-exitX)<65 then
        kit.text=p.w==0 and "按数字键选择武器" or "按回车进入第二关 · 上金救人"
    end
    for i=0,2 do villagers[i].visible=false end
    local function villager(x,id,moving)
        local n=villagers[id];n.visible=true
        local dx=x-n.x
        villagerMoves[id](moving and math.abs(dx)<40 and dx or 0)
        n.position=V(x,90)
    end
    if arena==1 and (not active or guiding and story.completed()==4) then
        local x,y=exitX,208
        for _,stroke in ipairs({{4,0xff503a27},{2,0xffffd083}}) do
            line(x-17,y,x+13,y,stroke[1],stroke[2])
            line(x+2,y+11,x+14,y,stroke[1],stroke[2])
            line(x+2,y-11,x+14,y,stroke[1],stroke[2])
        end
    elseif arena==2 and not active and not run then
        local x=80
        villager(x,0,false);line(x-25,90,x-25,173,2,0xff654d35);box(x-25,158,24,16,0xffffca6b)
        if not active and arena==2 then for i=campaign.saved+1,2 do villager(campaign.people[i],i,i==campaign.saved+1 and not dummy) end end
    elseif arena==3 then
        if campaign.arrival then villager(180+campaign.arrival*70,1,true) end
    end
    if campaign.mode=="brief" or campaign.mode=="result" or phase=="lost" then
        if campaign.mode=="brief" then box(camera+200,269,560,130,0xbac9cdc4) end
        banner.text=phase=="lost" and "陈石头倒下了" or campaign.mode=="result" and campaign.results[arena] or campaign.names[arena]
        note.text=phase=="lost" and "按 R 重试本关" or campaign.mode=="result" and (arena==3 and "试玩结束 · 按回车重新试玩" or "按回车进入下一关") or campaign.tasks[arena]
        kit.text=campaign.mode=="brief" and arena==3 and "多年后，乡亲们筑起永昌堡。陈石头守在东门，等最后一人进城。" or ""
    end

    if active then
        local hint=campaign.mode=="brief" and story.hint() or ""
        health.text=story.title;kit.text=""
        local scene=({A="salt",B="shore",C=({[0]="crossroads","camp","salt-ship","reed"})[story.route or 0],
            D="shelter-fork",E="deck",F="pass",G="jinao-long-bank",H="east-gate-yard",patrol="west-road"})[story.id]
        if field.scene~=scene then
            if field.picture then field.picture:removeFromParent() end
            local path=story.id=="F" and "Game/assets/images/story-field/meitou-seawall.jpg" or story.id=="A" and "Game/assets/images/scenes/training-yard.png" or "Game/assets/images/story-field/"..scene..".jpg"
            field.scene=scene;field.picture=assert(D.Sprite(path),path)
            field.picture:addTo(field.layer)
            -- Uniform overscan covers the 10-unit camera shake on both axes.
            local overscan=564/540
            field.picture.scaleX=(story.id=="D" and 2920 or crossroads and 960 or 1120*overscan)/field.picture.width
            field.picture.scaleY=story.id=="D" and field.picture.scaleX or 540*(crossroads and 1 or overscan)/field.picture.height
            if story.id=="H" then field.picture.scaleX,field.picture.scaleY=960/field.picture.width,540/field.picture.height end
            if story.id=="F" then field.picture.scaleX=field.picture.scaleY end
            if story.id=="B" or story.id=="F" then
                -- Anchor the painted sand to the same world coordinates as the actors.
                local w=field.picture.width
                for _,side in ipairs({-1,1}) do
                    local extension=assert(D.Sprite(path))
                    extension.scaleX=-1
                    extension.position=V(w*(.5+side),field.picture.height*.5)
                    extension:addTo(field.picture)
                end
            end
            if story.id=="G" then
                field.picture.scaleX=2900/field.picture.width
                hud.setMap(path,-970,2900)
            else hud.setMap(path) end
        end
        field.picture.position=V((story.id=="G" or story.id=="B" or story.id=="D" or story.id=="F") and 480 or camera+480-clamp(camera*.08,-70,70),270)
        if story.id=="H" then
            local dawn=clamp((story.t-32)/33,0,1)
            field.picture.color3=D.Color3((math.floor(170+85*dawn)<<16) |
                (math.floor(180+75*dawn)<<8) | math.floor(201+54*dawn))
        end
        for i=0,2 do villagers[i].visible=false end
        local function torch(x,h)
            line(x,90,x,90+h,3,0xff563a27)
            local y=90+h
            line(x,y,x+3*math.sin(clock*9+x),y+10+3*math.cos(clock*7),4,0xffed803e)
        end
        if story.id=="B" then
            for j=0,20 do local x=1250+j*30;line(x,97+4*math.sin(clock+j),x+22,98,2,0xff8db6be) end
        elseif story.id=="C" and story.route==3 then villager(story.reedRescueX,1,false)
        elseif story.id=="D" then villager(-760,1,false);villager(-795,2,false)
        elseif story.id=="E" then


            if story.step==2 then for j=0,math.min(32,math.floor((story.t-story.time)*2)) do torch(1820-j*24,20) end end
        elseif story.id=="F" then for j=0,2 do villager(35+40*j,j,false) end
        end
        local target=story.target
        


        if target and story.id~="E" and story.id~="B" then line(target,90,target,180,3,0xffffc776);box(target,165,27,15,0xffc99452) end
        if story.paused then banner.text=story.title;note.text="回车继续　／　R 重试本场";kit.text="A D 移动　空格 跳跃　J 刺击　U 招式　F 互动"
        elseif phase=="lost" then banner.text="行动失利";note.text="按 R 从本场重试"
        elseif campaign.mode=="result" then banner.text=story.result;note.text="";kit.text=""
        elseif campaign.mode=="brief" then banner.text=story.title;note.text=hint;kit.text="" end
    end
    local who,line=kit.text:match("^(.-：)(.*)$")
    if who=="王小七：" or who=="乡亲：" then
        local name=who:sub(1,-#"："-1)
        if fieldName~=name then
            if fieldFace then fieldFace:removeFromParent() end
            fieldFace=fieldStyle.portrait(fieldView,name);fieldName=name
            require("Game.typewriter").play(fieldView.speaker,who)
        end
        fieldView.node.visible=not hud.open()
        fieldView.node.x=camera+fieldView.x
        local prefix=dialogue.read(fieldReader,line,hud.open() and 0 or (dt or 0))
        fieldView.write(line,utf8.len(prefix))
        kit.text=""
    else
        fieldView.node.visible=false;fieldReader.line=""
    end
    field.loss.show(not run and phase=="lost" and not hud.open())
    if run and phase=="lost" then banner.text="";note.text="";kit.text=""
    elseif phase=="lost" then banner.text="行动失利";note.text="";kit.text="" end
    local brief=campaign.mode=="brief"
    banner.color3=D.Color3(0xffffff)
    note.color3=banner.color3
    shadeTitle.color3=D.Color3(brief and 0x182128 or 0x32221b)
    shadeNote.color3=shadeTitle.color3
    entryText.visible=brief;entryStroke.visible=brief
    entryText.x=banner.x;entryStroke.x=banner.x+1
    shadeTitle.y=banner.y-(brief and 2 or 0);shadeTitle.x=banner.x+1;shadeTitle.text=banner.text
    shadeNote.y=note.y-(brief and 2 or 0);shadeNote.x=note.x+1;shadeNote.text=note.text
    shadeMap.x=health.x+1;shadeMap.text=health.text

end
if run then
    field.difficulty=require("Game.endless-difficulty")
    field.bossMark=D.DrawNode();field.bossMark:addTo(root,25)
    run.enemies=function() return foes end
    field.spawnEnemy=function(kind,x,surface)
        local elite=kind=="elite"
        local enemy=raiders.spawn(root,elite and "saber" or kind,x)
        if elite then
            enemy.elite=true
            enemy.maxhp=math.floor(enemy.maxhp*require("Game.endless-waves").eliteHealth)
            enemy.hp=enemy.maxhp
        end
        field.difficulty.spawn(enemy,run.wave,run.waveRandom)
        if field.terrain and field.terrain.map.road then
            enemy.onRelief=true
            enemy.terrainHeight=field.street.spawnHeight(field.terrain.map,x,surface)
            enemy.leapHeight=enemy.terrainHeight
        end
        foes[#foes+1]=enemy
        return enemy
    end
    field.withdraw=function()
        raiders.clear(foes)
        foes={}
        for i=#shots,1,-1 do
            if shots[i].enemy then
                shots[i].sprite:removeFromParent()
                table.remove(shots,i)
            end
        end
    end
    field.enterMap=function(map)
        field.withdraw()
        raiders.clear(fallenRaiders);fallenRaiders={}
        for _,shot in ipairs(shots) do shot.sprite:removeFromParent() end
        shots={};enemyShot=raiders.shooter(root,shots,weapons,shotArt,sound)
        bowJ.reset();flameJ.reset();scratches.reset();hud.chain.reset()
        fx,queued,nextKit,freeze,slowT,shakeT={},nil,nil,0,0,0
        change(p,"idle");sprint.interrupt(p)
        p.x,p.dir,p.alt,p.vy,p.vx=map.start,1,0,0,0
        p.grounded,p.jumpPending,p.jumpHeld,p.moving=true,false,false,false
        p.combo,p.chainUntil,p.echoBeat,p.flight,p.land=0,0,nil,nil,0
        p.hitFollow,p.airFollow,p.crashT,p.hitSpeed=nil,nil,nil,0
        p.endlessChill=nil
        if field.terrain then
            if field.terrain.rail then field.terrain.rail:removeFromParent() end
            field.terrain.root:removeFromParent();field.terrain=nil
        end
        arena=map.arena
        if map.pieces then
            local board=run.routeBoard
            board.damage=board.damage or {}
            field.terrain=field.street.mount(backgrounds[arena],map,board.damage,root)
            p.alt=field.street.ground(map,map.start)
        end
        run.survivalView.surface=map.road and function(x,alt)
            return field.street.floor(field.terrain,x,alt or 0)
        end or nil
        arenas[arena].bounds=map.bounds
        field.camera=clamp(p.x-480,map.camera[1],map.camera[2])
        for id,node in ipairs(backgrounds) do node.visible=id==arena end
        hud.setMap(map.preview or "Game/assets/images/scenes/"..arenas[arena].art..".png",
            map.camera[1],map.camera[2]-map.camera[1]+960,{})
    end
    run:attach(root,hud.layer,function() reset(2,true) end,function()
        root.keyboardEnabled=false
        root:removeFromParent()
    end,field.enterMap)
end
reset(run and 2 or campaign.resume and 3 or 1,nil,not run)
root.keyboardEnabled=true
local pageTurn=run and require("Game.endless-page-turn")
root:slot("KeyDown",function(k) if not pageTurn or not pageTurn.busy() then key(k) end end)
root:slot("KeyUp",release)
render()
root:schedule(function(dt)
    if not root.visible then return false end
    if field.pendingStoryMusic and not field.waitForRouteGuard and active and campaign.mode=="play" and phase=="fight"
        and not require("Game.tide-transition").busy() then
        require("Game.scene-music").play(field.pendingStoryMusic)
        field.pendingStoryMusic=nil
    end
    if pageTurn and pageTurn.busy() then render(0);return false end
    local remaining=math.min(dt,.1)
    while remaining>0 and root.visible do
        local step=math.min(remaining,1/90);update(step);remaining=remaining-step
    end
    if root.visible then render(dt) end;return false
end)

return {start=function(id,callback,session)
    story.townSession=session
    story.paused=false;story.start(id,session);active=true;onComplete=callback
    field.scene=nil
    for _,prop in ipairs(story.shoreProps or {}) do prop:removeFromParent() end
    story.shoreProps={}
if active and story.id=="B" then
    for _,item in ipairs({{"shore-torch",1040,68,.5},{"shore-pennant",1280,106,.12}}) do
        local sprite=assert(D.Sprite("Game/assets/images/story/"..item[1]..".png"))
        sprite.anchor=V(item[4],0);sprite.position=V(item[2],90)
        sprite.scaleX=item[3]/sprite.height;sprite.scaleY=sprite.scaleX
        sprite:addTo(root);sprite.order=1;table.insert(story.shoreProps,sprite)
    end
end
    local goods=require("Game.market-goods")
    story.loadout=session and goods.ensure(session)
    story.mealBonus,story.attackBonus=0,0
    if story.loadout then
        story.mealBonus,story.attackBonus=story.loadout.preparedHp or 0,story.loadout.preparedAtk or 0
        story.loadout.preparedHp,story.loadout.preparedAtk=nil,nil
    end
    inventory.refresh(story.loadout or campBag)
    root.visible=true;root.keyboardEnabled=true
    reset(id=="A" and 1 or id=="H" and 3 or 2)
    campaign.enter()
    require("Game.training-scenes").track(root,true,{weapon=choose,weaponId=p.w})
    render()
end}
end

local campaignBattle
return {
    start=function(id,callback,session)
        if not campaignBattle then campaignBattle=createBattle() end
        campaignBattle.start(id,callback,session)
    end,
    startEndless=function(run) createBattle(run) end,
}
