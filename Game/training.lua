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
local bounds={-915,1875}
local weapons = {
    [0]={name="空手",light="直拳",reach=48,wind=.26,finish=.64},
    {name="弓",light="快射",skill="后翻追射",reach=360,wind=.42,finish=.55,airWind=.32,airFinish=.61,shot=535,power=2},
    false, -- Retired equipment ID.
    {name="长枪", light="平刺", skill="突进刺", reach=149,wind=.26,finish=.64},
    {name="双手砍刀",light="挥砍", skill="冲锋重斩",reach=28,wind=.15,finish=.48},
    false, -- Retired equipment ID 5.
    {name="火铳",light="铳击",skill="后翻追射",reach=710,wind=.22,finish=.78,airWind=.34,airFinish=.61,shot=900,power=5}
}
local weaponChoices={
    {id=0,key="1",label=weapons[0].name},
    {id=3,key="2",label=weapons[3].name},
    {id=4,key="3",label="双手刀"},
    {id=1,key="4",label=weapons[1].name},
    {id=6,key="5",label=weapons[6].name}
}
local targets={
    {label="空场"},
    {label="训练假人",dummy=true},
    {label="双刀倭寇",kind="saber"},{label="弓手倭寇",kind="bow"},
    {label="火铳手",kind="gun"},
    {label="赤目首领",kind="boss"}
}
for side=-1,1 do
    local bg=assert(D.Sprite("Game/assets/images/scenes/training-yard.png"));bg:addTo(root)
    bg.position=V(480+960*side,270)
    bg.scaleX=(side==0 and 960 or -960)/bg.width;bg.scaleY=540/bg.height
end
require("Game.weapon-rack")(root,300)
local scratches=require("Game.ground-scratches")(root)
local daoInk=require("Game.dao-ink")

local trails=D.DrawNode();trails:addTo(root)
local ink=D.DrawNode();ink:addTo(root)
local dummyFrames={}
for name=1,8 do
    local sprite=D.Sprite("Game/assets/images/training/dummy-"..name..".png")
    sprite.anchor=V(.5,0)
    sprite.scaleX=91/sprite.height
    sprite.scaleY=sprite.scaleX
    sprite.visible=false
    sprite:addTo(root)
    dummyFrames[name]=sprite
end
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
    ink:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},C(c))
end
local function caption(x,y,size,left,control)
    local n=assert(D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",size))
    n:addTo(root); n.position=V(x,y)
    if left then n.anchor=V(0,.5) end
    return n
end
local hud=require("Game.hud")(root,{targets=targets,weapons=weaponChoices})
local inventory=require("Game.inventory")(hud.layer)
local campBag=require("Game.market-goods").ensure({})
campBag.food={1,2,3}
inventory.refresh(campBag)

hud.chain=require("Game.hit-chain")(hud)
local banner=caption(480,357,22)
local note=caption(480,329,15,false,true)
local releaseSound={[1]="bow-shoot-real",[6]="gun-shot-real"}
local sound=require("Game.audio-settings").effect
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local p,foes,fx,clock,phase,nextKit,freeze,queued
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
local platform={left=77,right=209,height=58}
local platformEnabled
local shotArt={[1]={"arrow",43},[6]={"pellet",4.5}}
local shots={}
local bowJ=require("Game.wind-arrow")(root)
local flameJ=require("Game.flame-pellet")(root)
local raiders=require("Game.raider-runtime")
local enemyShot
local targetIndex=1
local function reset(i,equipped)
    hud.chain.reset()
    scratches.reset()
    bowJ.reset()
    flameJ.reset()
    for _,shot in ipairs(shots) do shot.sprite:removeFromParent() end
    shots={}
    raiders.clear(foes)
    enemyShot=raiders.shooter(root,shots,weapons,shotArt,sound)
    local kind=targets[i].kind
    require("Game.scene-music").play(kind=="boss" and "boss" or kind and "battle" or "ordinary")
    targetIndex=i;clock=0;phase="fight";fx={};nextKit=nil;freeze=0;queued=nil
    slowT,shakeT=0,0
    p=fighter(410,1,balance.health,0);p.w=equipped or 0;p.alt=0;p.vy=0;p.grounded=true;p.jumpHeld=false;p.land=0
    local target=targets[i]
    platformEnabled=target.dummy
    foes={}
    if target.dummy then
        foes[1]=fighter(520,-1,24,1)
    elseif target.kind then
        foes[1]=raiders.spawn(root,target.kind,650)
        foes[1].waitingForAttack=true
    end
    p.relaxed=#foes>0 and 0 or 1;p.combatLean=1-p.relaxed
end
local function change(a,state)
    if a==p then sprint.startAttackStep(p,state) end
    -- Use the last displayed grip when an attack ends or is interrupted.
    a.gripFrom=nil
    if a.lastGrip and (state=="hurt" or state=="down" or (state=="idle" and a.move)) then
        a.gripFrom={table.unpack(a.lastGrip)}
    end
    if a==p and (state=="light" or state=="special") and foes[1] then
        foes[1].waitingForAttack=false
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
local function canChooseWeapon()
    return phase=="fight" or phase=="ready"
end
local function choose(w)
    if not weapons[w] or hud.open() or not canChooseWeapon() then return end
    if p.state=="idle" or p.state=="brace" then
        if p.w~=w then
            p.combo=0;p.chainUntil=0;p.chainWeapon=nil;p.counterUntil=nil;p.lastSpearMove=nil
        end
        change(p,"idle");p.w=w;nextKit=nil
    else nextKit=w end
end
local function selectTarget(i)
    if not hud.open() then reset(i,p.w) end
end
hud.selectTarget=selectTarget
hud.selectWeapon=choose
local function launch()
    p.jumpForward=heldAxis()~=0 or math.abs(p.vx or 0)>20
    p.airTime=0
    sprint.launch(p)
    p.vy=540;p.takeoff=p.vy;p.land=0;p.grounded=false
end
local escapePressed=false
local function release(k)
    if k:lower()=="escape" or k:lower()=="esc" then
        if escapePressed and root.visible then hud.toggle() end
        escapePressed=false
        return
    end
    sprint.release(p,k:lower())
    if k:lower()=="space" then p.jumpHeld=false end
end
local slots={}
for _,weapon in ipairs(weaponChoices) do slots[weapon.key]=weapon.id end
local trainingHit
local function allowed(k)
    if k=="t" then return foes[1] and targets[targetIndex].dummy end
    if k=="h" or k=="y" then return foes[1] end
    if k=="j" then return phase=="ready" or heroArt.attackAvailable(p.w) end
    if k=="i" then return false end
    if k=="u" then return p.w~=0 end
    return true
end
hud.loss=require("Game.battle-defeat").menu(hud.layer,function()
    root.visible=false;root.keyboardEnabled=false
    require("Game.battle-defeat").town(nil,function()
        root.visible=true;root.keyboardEnabled=true;selectTarget(targetIndex)
    end)
end,function() selectTarget(targetIndex) end)
local function key(k)
    k=k:lower()
    if phase=="lost" and not hud.open() then hud.loss.key(k);return end
    if not hud.open() and inventory.key(k,campBag,function(food)
        p.hp=math.min(p.maxhp,p.hp+food.hp)
        p.foodAttack=(p.foodAttack or 0)+food.atk
    end) then return end
    if k=="escape" or k=="esc" then escapePressed=true;return end
    if hud.open() then hud.key(k);return end
    if not allowed(k) then return end
    sprint.press(p,k)
    if phase=="ready" and (k=="return" or k=="enter" or k=="j") then phase="fight";clock=0;return end
    if k=="r" then selectTarget(targetIndex)
    elseif (k=="h" or k=="y") and phase=="fight" and foes[1] then trainingHit(k)
    elseif k=="t" and foes[1] and phase=="fight" then foes[1].windup=1.8;foes[1].interrupted=nil
    elseif slots[k] then choose(slots[k])
    elseif k=="j" then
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
local impactCue=require("Game.impact-cue")
local function damage(v,a,n)
    local bonus=balance.playerBonus(p,a,campBag,p.foodAttack)
    if v.raider then
        local hpBefore=v.hp
        local result=raiders.hit(v,a,n,bonus)
        if result then
            if hpBefore>0 and v.hp<=0 and (a==p or (a.projectile and not a.enemyShot)) then stamina.gain(p,10) end
            if a==p or (a.projectile and not a.enemyShot) then hud.chain.hit(hpBefore-v.hp) end
            local ordinary=(a==p and p.state=="light" and p.weaponAction=="attack"
                and (not p.move or p.combo>0) and (not p.punchKind or p.punchKind=="light" or p.punchKind=="rear" or p.punchKind=="stride"))
            if ordinary and result==true and v.state=="hurt" and (v.pushLeft or 0)~=0 and p.grounded then
                p.hitFollow=v.pushLeft*.65
            end
            if a==p and a.move and a.move.iceDragon and hpBefore>v.hp then
                local dragon=a.move.iceDragon
                if not a.iceDragonHit or a.iceDragonHit.time~=clock then
                    addShake(dragon.shake)
                    stopFrames(dragon.stopFrames)
                end
                dragon.contact(a,a.contactX or v.x,90+(a.contactHeight or (v.alt or 0)+55),clock)
            end
            impact(v,a,result=="break" and "break" or "hit")
            local cue,frames=impactCue(a,result)
            sound(cue);stopFrames(frames)
        end
        return result
    end
    if v==foes[1] then
        -- 木人始终保持满血，命中仍触发原有的晃动、音效和顿帧。
        if a==p or (a.projectile and not a.enemyShot) then hud.chain.hit(n+bonus) end
        p.practiced=true
        v.lastDamage=n+bonus
        if v.windup and a.move and a.w==3 and a.move.rising then
            v.windup=nil;v.interrupted=clock+.8
        end
        v.t=0;v.state="wobble"
        local heavy=(a.move and a.move.air and (a.w==2 or a.w==4)) or n>1 or a.w==3 or a.w==4
        local dir=v.x>=a.x and 1 or -1
        local height=a.contactHeight or 60
        v.strikeY=height
        v.hitDirection=dir
        v.lift=a.strikeSlope or 0
        local contactX=a.contactX or v.x-dir*8
        if a==p and a.move and a.move.iceDragon then
            a.move.iceDragon.contact(a,contactX,90+height,clock)
        end
        feedback.contact(fx,"wood",contactX,90+height,dir,a.w,v.lift)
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
    v.hp=math.max(0,v.hp-balance.againstPlayer(a,n))
    v.showImpact=true
    sound("contact");stopFrames(3)
    impact(v,a,"player")
    if playerPoise.hit(v,n) then
        if v.state=="hurt" then change(v,"idle") end
        return true
    end
    -- 音效分层：瞬态 + 主体（指南 P0-2）
    sound("thud")
    local push=v.x==a.x and a.dir or (v.x>a.x and 1 or -1)
    v.impactSide=push*v.dir
    v.charge=nil;v.chainUntil=0;v.jumpPending=nil;v.airFollow=nil;queued=nil
    v.hitSpeed=(v.lastPushAt==clock and (v.hitSpeed or 0) or 0)+push*(v.hp==0 and 105 or 70)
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
local function endpoints(a,q,tail,phase)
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
local function touches(a,v,q,tail)
    local x,y,xx,yy=endpoints(a,q,tail)
    local target=(v.x-a.x)*a.dir
    if a==p and playerReach[a.w] and math.abs(target)>playerReach[a.w] then return false end
    -- Include contact between the fighter and the near end of the drawn weapon.
    if a==p and (a.w==3 or a.w==4) and not (a.w==4 and a.move.air) and target>=0 and target<=math.max(13,x+13) then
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
            sound(releaseSound[a.w])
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
    local swordLink=(a.w==2 or a.w==4) and a.state=="light" and a.move and not a.move.air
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
    if inventory.open() or hud.open() then return end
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
    -- 我方架势自然回复（不对称规则，Q13）
    playerPoise.tick(p,dt)
    if foes[1] then guardRule.tick(foes[1],dt) end
    local dummy=foes[1]
    if dummy then
        dummy.t=dummy.t+dt
        dummy.hitPunch=math.max(0,(dummy.hitPunch or 0)-dt*16)
    end
    p.recoil=(p.recoil or 0)*math.exp(-dt*22)
    stamina.tick(p,dt)
    p.t=p.t+dt
    if phase~="fight" then queued=nil;return end
    local b=bounds
    if dummy then dummy.preShotX=dummy.x end
    if dummy and dummy.raider and not dummy.waitingForAttack then raiders.update(dummy,p,dt,damage,enemyShot,b,weapons[1].reach) end
    if dummy and dummy.windup then
        dummy.windup=dummy.windup-dt
        if dummy.windup<=0 then
            dummy.windup=nil
            if math.abs(dummy.x-p.x)<85 and p.alt<45 then damage(p,dummy,1) end
        end
    end
    for i=#shots,1,-1 do
        local b=shots[i]
        if not b.awaitingPose then
        local old=b.origin or b.x;b.origin=nil
        b.flight=(b.flight or 0)+dt
        b.x=b.x+b.v*dt;b.y=b.y+b.vy*dt;b.vy=b.vy-b.gravity*dt
        local reachedLimit=b.limitX and (b.x-b.limitX)*b.dir>=0
        if reachedLimit then b.x=b.limitX end
        if b.range then b.range=b.range-math.abs(b.v)*dt end
        local target=b.enemy and p or dummy
        local base=90+(target and (target.leapHeight or target.alt) or 0)
        if target and (old-(target.preShotX or target.x))*(b.x-target.x)<=0 and b.y>=base+4 and b.y<=base+94 then
            damage(target,{projectile=true,enemyShot=b.enemy,normalShot=b.normalShot,w=b.w,x=old,dir=b.dir,contactX=target.x,contactHeight=b.y-90},b.power)
            local impactShake=bowJ.hit(b,target.x,b.y,clock) or flameJ.impact(b,target.x,b.y,clock)
            if impactShake then addShake(impactShake) end
            b.sprite:removeFromParent();table.remove(shots,i)
        elseif reachedLimit or (b.range and b.range<=0) or b.y<90 or b.x<bounds[1]-100 or b.x>bounds[2]+100 then b.sprite:removeFromParent();table.remove(shots,i) end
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
    local stridePunch=p.state=="light" and p.punchKind=="stride" and p.grounded
    local targetSpeed=stridePunch and axis*105 or (mobile or airMelee) and axis*travelSpeed or 0
    local accel=p.grounded and (axis==0 and 1600 or 1740) or 580
    p.vx=(p.vx or 0)+clamp(targetSpeed-(p.vx or 0),-accel*dt,accel*dt)
    local enemyPresent=#foes>0
    local meleeReady=enemyPresent and (not weapons[p.w].shot or mobile)
    p.combatLean=p.combatLean+((meleeReady and 1 or 0)-p.combatLean)*(1-math.exp(-18*dt))
    local relaxed=p.state=="idle" and p.grounded and not enemyPresent
    p.relaxed=p.relaxed+((relaxed and 1 or 0)-p.relaxed)*(1-math.exp(-16*dt))
    local active=p.grounded and mobile
    local gaitTarget=active and math.min(1,math.abs(p.vx)/travelSpeed) or 0
    p.gait=(p.gait or 0)+(gaitTarget-(p.gait or 0))*(1-math.exp(-24*dt))
    if p.state=="idle" then
        if nextKit then choose(nextKit) end
        if math.abs(p.vx)>1 then p.dir=p.vx>0 and 1 or -1 end
        local nextX=clamp(p.x+p.vx*dt,b[1],b[2])
        if active then
            local distance=math.abs(nextX-p.x)
            p.step=p.step+distance/strideLength(p)
            heroArt.advance(p,distance,running)
        end
        p.x=nextX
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
            if p.fallTime>=1.12 then phase="lost" end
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
    if platformEnabled and p.x>=platform.left and p.x<=platform.right and oldHeight>=platform.height-.001 then floor=platform.height end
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
    local shadowY=(platformEnabled and a.x>=platform.left and a.x<=platform.right and (a.alt or 0)>=platform.height)
        and 90+platform.height or 90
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
    if a.w==4 then sprite.opacity=1 end
    local edgeContact=groundEdge and daoEdge.point(sprite,groundEdge[1],groundEdge[2])
    if not daoContactX and edgeContact and (a.alt or 0)==0 and math.abs(edgeContact.y-90)<2 then
        daoContactX=edgeContact.x
    end
    scratches.drag(a,daoContactX,clock,fx)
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
            a.releaseShown=true
            if shot.windArrow then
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
local function render()
    local scale=math.min(D.View.size.width/960,D.View.size.height/540)
    local shakeAmp=shakeT*shakeT*10
    local shakeX=shakeAmp*math.sin(clock*67.1)
    local shakeY=shakeAmp*math.sin(clock*83.7+1.3)
    root.scaleX=scale;root.scaleY=scale;local camera=clamp(p.x-480,-960,960)
    root.position=V((-480-camera+shakeX)*scale,(-270+shakeY)*scale)
    hud.layer.position=V(camera-shakeX,-shakeY)
    banner.x=480+camera;note.x=480+camera
    scratches.render(clock)
    trails:clear();ink:clear();stringInk:clear();carriedArrow.visible=false
    if platformEnabled then
        local left,right=platform.left,platform.right
        local deck=90+platform.height
        for _,x in ipairs({left+9,right-9}) do
            box(x-4,90,8,platform.height,0xff634a39)
            line(x-3,92,x-3,deck-5,1,0xffa78054)
        end
        line(left+10,92,right-10,deck-6,2.5,0xff78583b)
        line(right-10,92,left+10,deck-6,2.5,0xff78583b)
        box(left,deck-7,right-left,7,0xff795538)
        line(left,deck,right,deck,1.7,0xffd0a46d)
        for x=left+13,right-2,17 do dot(x,deck-3,1.1,0xff493b32) end
    end
    local dummy=foes[1]
    local pose,dir
    if dummy and dummy.raider then raiders.draw(dummy);dummy=nil end
    if dummy then
        pose=1
        dir=1
        if dummy.state=="wobble" and dummy.t<.35 then
            pose=4+math.min(4,math.floor(dummy.t/.07))
            dir=dummy.hitDirection or 1
        elseif dummy.windup then
            pose=dummy.windup>.8 and 2 or 3
            dir=p.x<dummy.x and 1 or -1
        end
        if dummy.windup then dot(dummy.x,185,2+ease(1-dummy.windup/1.8)*2,0xffffc96c) end
    end
    for name,sprite in pairs(dummyFrames) do
        sprite.visible=name==pose
        if sprite.visible then
            sprite.position=V(dummy.x,90)
            sprite.scaleX=dir*sprite.scaleY
        end
    end
    flameJ.beginFrame()
    local heroSprite,heroCel=drawHero(p,clock)
    bowJ.drawPose(p,heroSprite,heroCel,clock)
    flameJ.render(shots,clock)
    bowJ.render(shots,clock)
    for id,model in pairs(droppedModels) do
        model.visible=p.state=="down" and p.dropped~=nil and p.w==id
        if model.visible then gear[id].visible=false end
    end
    if p.state~="special" or p.w~=4 then p.inkTime=nil end
    for _,b in ipairs(shots) do
        if (b.w==1 and b.enemy) and b.flight then
            local speed=math.sqrt(b.v*b.v+b.vy*b.vy)
            local ux,uy=b.v/speed,b.vy/speed
            local shaft=40
            local tail=V(b.x-shaft*ux,b.y-shaft*uy)
            local age=math.min(.066,b.flight)
            local endPoint=V(tail.x-b.v*age,tail.y-b.vy*age-.5*b.gravity*age*age)
            trails:drawSegment(endPoint,tail,1.6,C(0xb0473227))
            trails:drawSegment(endPoint,tail,.82,C(0xffffdf91))
            trails:drawSegment(tail,V(b.x-4*ux,b.y-4*uy),1.45,C(0xffffedbb))
            b.sprite.scaleY=b.dir*b.sprite.scaleX
        end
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
    local w=weapons[p.w]
    hud.render(p,0,"永昌教场",targets[targetIndex].label,
        w.name,w.light,camera,allowed,targetIndex,canChooseWeapon())
    banner.text="";note.text=""
    hud.loss.show(phase=="lost" and not hud.open())
    if phase=="lost" then banner.text="行动失利";note.text="" end

end
reset(2)
root.keyboardEnabled=true
root:slot("KeyDown",key)
root:slot("KeyUp",release)
render()
root:schedule(function(dt)
    if not root.visible then return false end
    local remaining=math.min(dt,.1)
    while remaining>0 do
        local step=math.min(remaining,1/90);update(step);remaining=remaining-step
    end
    render()
    return false
end)

return hud
