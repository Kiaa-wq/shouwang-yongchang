local balance=require("Game.combat-balance")
local guardRule=require("Game.guard")
local motion=require("Game.motion")
local ranged=require("Game.ranged-raider")
local Footman=require("Game.endless-shield-footman")
local Spear=require("Game.endless-bamboo-spear")
local Crossbow=require("Game.endless-crossbowman")
local Duel=require("Game.endless-dual-saber")
local Porter=require("Game.endless-porter")
local R={}
-- 腿部动作参数（可人工试调；依据 ACT-MOVE-05 重心前移、KNE-03 屈膝方向、GEN-04 骨骼链）
-- 这些值只影响小怪的腿部与躯干联动，不改变步频/周期
local legParams={
    walkLift=6,      -- 摆动相抬脚高度（px）：11 时像高抬腿踏步，偏重；7 更接近正常步态
    pelvisBob=1.1,    -- 走路骨盆起伏（px）：原来 1.2，降下来减少“砸地感”
    walkLean=3,      -- 移动时额外前倾（度）：原来 7，过大会压低重心显得沉
    strideFront=7,  -- 攻击时前脚前移（px），形成弓步
    strideLift=5,    -- 攻击时前脚抬起（px）
    backPush=2,      -- 攻击时后脚向后蹬伸（px），让腿部发力与躯干前倾连贯
    windSit=5,       -- 攻击蓄力时重心后坐（px）：前脚后移、后脚承重
    footPivotFront=11.84, -- 脚掌前滚支点（脚踝到脚尖距离），保证脚尖贴地
    footPivotBack=-2.0,   -- 脚掌后摆支点（脚跟侧），避免抬脚跟时脚底穿地
    kneeMin=8,           -- 最小膝屈角（度）：后腿永不拉成一条直线，避免“劈叉式僵直”
    pelvisSwing=2.0,      -- 骨盆独立摆幅（度）：与躯干错开相位，避免上下半身同频
    pelvisLag=.12,        -- 骨盆相对躯干的相位落后（周期比例）
}
local cuts={motion.light[2][1],{start=.29}}
local function currentCut(a) return cuts[a.cutIndex or 1] end
local attackTime=.80
local lowHold=.64
local function offset(x,y,length,angle)
    angle=math.rad(angle)
    return x+length*math.sin(angle),y-length*math.cos(angle)
end
local function smooth(t)
    t=math.max(0,math.min(1,t));return t*t*(3-2*t)
end
local function enter(a,state)
    a.previousPose=R.pose(a)
    a.state=state;a.t=0
    a.counterProtected=nil
    if state=="hurt" or state=="down" then
        if a.terrainHeight and a.leap then
            -- Let terrain gravity take over an interrupted airborne attack at its current height.
            a.terrainHeight=a.terrainHeight+(a.leap.height or 0)
        end
        a.leap=nil;a.leapHeight=a.terrainHeight or 0
    end
    if state~="walk" then a.speed=0 end
end
R.enter=enter
-- 敌方架势：被命中累积，打满即崩解（打击感文档 P1-1）。总量与速率均为待实测的初值。
local POISE_MAX=100
-- 涨架势效率：长枪轻招 12 / 长枪重招 20 / 砍刀 9 / 远程弹道 4（P2-3 让远程能磨但磨不快）
local function poiseGain(attacker,n)
    if attacker.projectile then return 4*(n or 1) end
    local w=attacker.w
    if w==3 then
        local m=attacker.move
        local heavy=m and (m.counter or m.lunge or m.sweepTrail)
        return heavy and 20 or 12
    end
    if w==4 then return 9 end
    return 6
end
function R.hit(a,attacker,n,bonus)
    if a.hp==0 then return false end
    if a.footman and a.state=="guard" then
        if (attacker.x-a.x)*a.dir>=0 then return false end
    elseif guardRule.block(a,attacker) then return false end
    a.hp=math.max(0,a.hp-balance.againstRaider(attacker.w,a.boss,n,bonus))
    a.poise=(a.poise or 0)+poiseGain(attacker,n)
    a.poiseIdle=0
    if a.hp==0 then a.broken=nil;enter(a,"down");return true end
    -- 架势打满 → 崩解：站不稳的长硬直，此时再命中即处决（P1-4）
    if a.poise>=POISE_MAX and not a.broken then
        a.poise=POISE_MAX
        a.broken=1.8
        a.controlShield=0
        a.controlTime=0
        a.hitStreak=0
        enter(a,"hurt")
        a.stunLeft=1.8
        a.pushLeft=0
        return "break"
    end
    -- 连打累计：不再「僵住免控」，而是靠连续受压攒出狂暴反扑（P0-1 / 3.7）
    if a.counterProtected or (a.controlShield or 0)>0 then return true end
    a.hitStreak=(a.hitStreak or 0)+1
    local heavy=attacker.w==4 or attacker.w==6
    local scale=a.boss and .72 or a.porter and .70 or 1
    local dir=a.x==attacker.x and (attacker.dir or 1) or (a.x>attacker.x and 1 or -1)
    enter(a,"hurt")
    a.pattern=nil
    -- 受击硬直与击退按力度分三档（指南 P0-4、5.3 力度分级表）：
    -- 轻 5px/0.32s、中 8px/0.40s、重 12px/0.50s，扣掉 boss 抗性
    local tier=heavy and 3 or (n>=2 and 2 or 1)
    a.stunLeft=({.32,.40,.50})[tier]*scale
    a.pushLeft=({5,8,12})[tier]*scale*dir
    a.chainGap=.74
    return true
end
-- 狂暴：连续受压到阈值后不再站桩挨打，而是顶着打反扑（一小段霸体 + 变凶）
local function startFrenzy(a)
    a.frenzy=3.0
    a.frenzyPeak=3.0
    a.controlShield=1.0
    a.controlTime=0
    a.stunLeft=0
    a.hitStreak=0
    a.chainGap=.74
    enter(a,"idle")
end
local bossDamage={dash=3,first=2,second=3}
local function bossUpdate(a,p,dt,damage)
    if a.hp<=0 or p.hp<=0 then return end
    local distance=math.abs(p.x-a.x)
    local function pattern(name)
        a.patternStart=R.pose(a)
        a.pattern=name;a.beat=0;a.struck=false
    end
    if not a.pattern then
        a.dir=p.x>=a.x and 1 or -1
        a.state="walk";a.step=a.step+dt*1.3
        if distance>125 then a.x=a.x+a.dir*90*dt;return end
        a.nextDash=not a.nextDash
        pattern((a.nextDash or a.hp<=a.maxhp/2) and "low" or "cross")
    end
    a.beat=a.beat+dt
    if a.pattern=="low" or a.pattern=="cross" then
        a.state="guard"
        if a.beat>=(a.pattern=="low" and lowHold or .78) then pattern(a.pattern=="low" and "dash" or "first") end
    elseif a.pattern=="recover" then
        a.state="idle"
        if a.beat>1.25 then enter(a,"walk");a.pattern=nil end
    else
        local dash=a.pattern=="dash"
        a.state="attack";a.cutIndex=a.pattern=="second" and 2 or 1
        a.t=math.min(.78,a.beat*(dash and 2 or 1.6))
        if dash then
            local clearance=math.max(0,(p.x-a.x)*a.dir-30)
            a.x=a.x+a.dir*math.min(clearance,440*dt)
        end
        if not a.struck and a.beat>(dash and .02 or .19) and distance<(dash and 46 or 82)
            and (not a.onRelief or math.abs((p.alt or 0)-(a.terrainHeight or 0))<=86) then
            a.struck=true;damage(p,a,bossDamage[a.pattern])
        end
        if a.beat>(dash and .43 or .48) then
            if dash and a.hp<=a.maxhp/2 then pattern("cross")
            elseif a.pattern=="first" then pattern("second") else pattern("recover") end
        end
    end
end
-- World-space tuning. Four metres corresponds to the old bow engagement distance.
local metre=ranged.types[1].reach/4
local leapTravel, leapWind, leapFlight, missRecovery=112,.22,.46,.55
local function face(dx,previous)
    if dx==0 then return previous or 1 end
    return dx>0 and 1 or -1
end
local function swing(a,index)
    enter(a,"attack")
    a.cutIndex=index;a.struck=false;a.connected=false
end
-- A final sub-pixel step can round back to the same world coordinate.
local arrivalTolerance=1e-6
local function bowDecision(a,p,dt,bounds,range,travel)
    local dx=p.x-a.x
    local dir=face(dx,a.dir)
    local d=math.abs(dx)
    local route=a.route
    local retreatRoom=dir>0 and a.x-bounds[1] or bounds[2]-a.x
    if a.state=="volley" and a.struck and a.t<ranged.types[1].duration then return end
    if not route then route=d>5*metre and "run" or "shoot" end
    if route=="wall" and a.wallSide==dir and d<=6*metre then
        -- Stay planted through the six-metre boundary.
    elseif d<3*metre or route=="retreat" and d<6*metre-arrivalTolerance or route=="wall" and a.wallSide~=dir and d<6*metre then
        route=retreatRoom>.01 and "retreat" or "wall"
        if route=="wall" then a.wallSide=dir end
    elseif route=="retreat" then route="walk"
    elseif route=="wall" or route=="shoot" and d>range then route="run" end
    if route=="walk" then
        if travel>0 and d>(a.lastGap or d) then a.awayTime=(a.awayTime or 0)+dt else a.awayTime=0 end
        if a.awayTime>=1 then route="run"
        elseif d<=4*metre+arrivalTolerance or travel<0 and d<=5*metre then route="shoot" end
    end
    if route~="walk" then a.awayTime=0 end
    if route=="run" and d<=4*metre+arrivalTolerance then route="shoot" end
    a.lastGap=d;a.route=route
    local shooting=route=="shoot" or route=="wall"
    if not shooting and a.state~="walk" then enter(a,"walk") end
    if a.state~="volley" then a.dir=dir end
    local step=0
    if route=="retreat" then step=-math.min(retreatRoom,6*metre-d,150*dt)
    elseif route=="run" or route=="walk" or route=="shoot" and travel>0 then
        step=math.min(math.max(0,d-4*metre),(route=="run" and 150 or 65)*dt)
    end
    a.x=a.x+dir*step;a.step=a.step+math.abs(step)/48
    if shooting and a.state~="volley" then enter(a,"volley");a.struck=false end
end
function R.update(a,p,dt,damage,shoot,bounds,arrowRange,exitDirection,terrain)
    if a.hp<=0 or p.hp<=0 then return end
    if a.porter and a.quake then Porter.advanceWave(a,p,terrain,dt,damage) end
    local travel=(p.x-(a.lastPlayerX or p.x))*face(p.x-a.x,a.dir)
    a.lastPlayerX=p.x
    a.controlShield=math.max(0,(a.controlShield or 0)-dt)
    -- 架势回落是时间型：几秒没被砍到就开始快速回（P1-1 / Q30）
    a.poiseIdle=(a.poiseIdle or 0)+dt
    if not a.broken and a.poiseIdle>2.2 and (a.poise or 0)>0 then
        a.poise=math.max(0,a.poise-dt*30)
    end
    local wasBroken=a.broken
    if a.broken then
        a.broken=a.broken-dt
        if a.broken<=0 then a.broken=nil;a.poise=35 end
    end
    if (a.frenzy or 0)>0 then
        a.frenzy=a.frenzy-dt
        if a.frenzy<=0 then a.frenzy=nil end
    end
    if (a.stunLeft or 0)>0 then
        local used=math.min(dt,a.stunLeft)
        local shift=a.pushLeft*(1-math.exp(-used*24))
        a.x=math.max(-915,math.min(1875,a.x+shift))
        a.pushLeft=a.pushLeft-shift
        a.stunLeft=a.stunLeft-used
        if not wasBroken then a.controlTime=(a.controlTime or 0)+used end
        -- 崩解期不再触发狂暴；正常受压到阈值则狂暴反扑，取代原来的「免控站桩」
        if not wasBroken and (a.hitStreak or 0)>=(a.boss and 4 or 5) then
            startFrenzy(a)
            if a.boss then return end
            a.dir=face(p.x-a.x,a.dir)
            if not a.footman and not a.spearman and not a.duelist and not a.porter and not a.ranged and math.abs(p.x-a.x)<=48 then
                swing(a,2);a.counterProtected=true;return
            end
            a.route=nil
        else
            if a.stunLeft<=0 then enter(a,a.broken and "hurt" or "idle") end
            return
        end
    end
    a.chainGap=math.max(0,(a.chainGap or 0)-dt)
    if a.chainGap==0 then a.controlTime=0;a.hitStreak=0 end
    if a.porter then Porter.update(a,p,dt,damage,exitDirection,terrain);return end
    if a.duelist then Duel.update(a,p,dt,damage,exitDirection,bounds);return end
    if a.crossbow then Crossbow.update(a,p,dt,shoot,exitDirection,terrain,bounds);return end
    if a.spearman then Spear.update(a,p,dt,damage,exitDirection);return end
    if a.footman then Footman.update(a,p,dt,damage,exitDirection);return end
    if a.boss then
        if terrain and (terrain.map.deck or terrain.map.gallery) and exitDirection and not a.pattern and a.hp>0 and p.hp>0 then
            a.dir=exitDirection;a.state="walk";a.step=a.step+dt*1.3
            a.x=a.x+exitDirection*90*dt
        else bossUpdate(a,p,dt,damage) end
        return
    end
    local dx=p.x-a.x
    local distance=math.abs(dx)
    if a.state=="down" then return end
    local spec=ranged.types[a.ranged]
    local reach=spec and spec.reach or 48
    if exitDirection and (a.state=="walk" or a.state=="idle") then
        a.dir=exitDirection
        a.state="walk";a.step=a.step+dt*1.3
        a.x=a.x+exitDirection*85*dt
        return
    end
    if a.ranged==1 then bowDecision(a,p,dt,bounds,arrowRange,travel) end
    if a.leap then
        local l=a.leap
        if a.t>=leapWind and not l.finish then
            local target=dx*a.dir<0 and l.target or p.x
            l.finish=l.start+a.dir*math.min(leapTravel,math.max(0,(target-l.start)*a.dir))
        end
        local phase=math.max(0,math.min(1,(a.t-leapWind)/leapFlight))
        if l.finish then a.x=l.start+(l.finish-l.start)*phase end
        l.height=144*phase*(1-phase)
        a.leapHeight=(a.terrainHeight or 0)+l.height
        local ahead=(p.x-a.x)*a.dir
        if phase>=.5 and phase<1 and not a.struck and ahead>=0 and ahead<=48 and math.abs(p.alt-a.leapHeight)<70 then
            a.struck=true;a.connected=damage(p,a,2)
        end
        if a.t>=leapWind+leapFlight+(a.connected and .34*attackTime or missRecovery) then
            a.leap=nil;a.leapHeight=a.terrainHeight or 0;enter(a,"idle")
        end
        return
    elseif a.state=="volley" then
        if not a.struck and a.t>=spec.release*spec.duration then
            local pose=R.pose(a)
            local x,y,_,_,pitch=ranged.grips(a)
            local forward=spec.width*(1-spec.pivot)
            shoot(a,a.x+a.dir*(pose[9]+x+forward*math.cos(math.rad(pitch))),90+(a.terrainHeight or 0)+pose[1]+y+forward*math.sin(math.rad(pitch)))
            a.struck=true
        end
        if a.t>=spec.duration then enter(a,"idle") end
    elseif a.state=="attack" then
        if not a.struck and a.t>=currentCut(a).start*attackTime and a.t<=.66*attackTime then
            local gx,gy,tipX,tipY=R.blade(a)
            local target=dx*a.dir
            local vx,vy=tipX-gx,tipY-gy
            local u=math.max(0,math.min(1,(target-gx)/(math.abs(vx)<.001 and .001 or vx)))
            local y=gy+vy*u+(a.terrainHeight or 0)-p.alt
            if math.abs(gx+vx*u-target)<=9 and y>=6 and y<=86 then
                a.struck=true;a.connected=damage(p,a,a.frenzy and 3 or 2)
            end
        end
        if a.t>=attackTime then
            a.dir=face(dx,a.dir)
            if exitDirection then enter(a,"idle")
            elseif distance<=reach then swing(a,1)
            elseif a.cutIndex==1 and not a.connected and travel>0 and distance<=leapTravel+reach then
                swing(a,1);a.leap={start=a.x,target=p.x}
            else enter(a,"idle") end
        end
    elseif a.state=="guard" or a.state=="hurt" then
        if a.t>(a.state=="guard" and .52 or .38) then enter(a,"idle") end
    elseif p.hp>0 and a.ranged~=1 then
        a.dir=dx>=0 and 1 or -1
        local frenzy=a.frenzy and true or false

        if distance>reach then
            local top=frenzy and 76 or 50
            local speed=math.min(top,(a.speed or 0)+dt*(frenzy and 520 or 300),math.sqrt(2*420*(distance-reach)))
            a.speed=speed
            local step=math.min(distance-reach,dt*speed)
            a.x=a.x+a.dir*step;a.step=a.step+step/48
            if a.state~="walk" then enter(a,"walk") end
        elseif a.state=="walk" then enter(a,"idle")
        elseif spec and a.t>(frenzy and .26 or .42) then enter(a,"volley");a.struck=false
        elseif not spec then
            swing(a,1)
        end
    end
end
-- Pelvis height, torso pitch, sword-side shoulder/elbow, wrist pitch,
-- far shoulder/elbow, head pitch, pelvis travel.
local ready={43,7,28,66,19,-12,58,0,0}
local gathered={35,12,-15,85,0,-21,75,5,-5}
local extended={39,15,55,43,0,24,56,6,5}
local function gripPitch(shoulder,elbow,lean,wrist)
    return shoulder-lean+elbow-90+wrist
end
local collapse={
    {0,ready},{.15,{41,-14,4,72,0,-20,65,-13,-2}},
    {.43,{23,16,15,64,-13,26,57,9,0}},
    {.67,{19,48,65,21,-21,62,22,39,3}},
    {1.0,{8,85,155,10,-2,154,15,88,8}}
}
local function blend(a,b,t)
    local result={}
    for i=1,#a do result[i]=a[i]+(b[i]-a[i])*t end
    return result
end
local function sample(keys,t)
    for i=2,#keys do
        local start,stop=keys[i-1],keys[i]
        if t<=stop[1] then
            local duration=stop[1]-start[1]
            local u=math.max(0,(t-start[1])/duration)
            local result=blend(start[2],stop[2],smooth(u))
            local function tangent(index,bone)
                if index==1 or index==#keys then return 0 end
                local l,k,r=keys[index-1],keys[index],keys[index+1]
                local incoming=(k[2][bone]-l[2][bone])/(k[1]-l[1])
                local outgoing=(r[2][bone]-k[2][bone])/(r[1]-k[1])
                if incoming*outgoing<=0 then return 0 end
                return 2*incoming*outgoing/(incoming+outgoing)
            end
            for bone=1,#result do
                result[bone]=result[bone]+duration*u*(1-u)*((1-u)*tangent(i-1,bone)-u*tangent(i,bone))
            end
            return result
        end
    end
    return keys[#keys][2]
end
-- Local side-view poses for the return cut. Carry the tip through level
-- before the elbow folds into the high finish.
local returnCut={
    {0,ready},
    {.29,{40,4,19,47,-51,-5,59,2,-2}},
    {.43,{41,8,48,34,-27,-13,59,4,2}},
    {.55,{43,11,76,24,4,-19,63,6,6}},
    {.67,{45,9,89,35,42,-21,65,5,7}},
    {.78,{45,6,86,52,64,-16,61,3,5}},
    {1,ready}
}
-- Both arms share the pattern clock. The fifth channel in these targets is
-- a local wrist offset, converted to a world-space blade pitch before mixing.
local bossTargets={
    low={gathered,10,lowHold},dash={extended,22,.24},
    cross={{42,5,12,104,0,25,110,0,-2},28,.40},
    first={{39,12,58,28,0,-15,108,6,4},-24,.32},
    second={{43,7,43,80,0,65,34,4,5},25,.34},
    recover={ready,22,.36}
}
function R.pose(a)
    local t=a.t
    local pose=ready
    local target=a.boss and bossTargets[a.pattern]
    if target and a.patternStart and a.hp>0 then
        local finish=target[1]
        local u=smooth(a.beat/target[3])
        pose=blend(a.patternStart,finish,u)
        local pitch=gripPitch(finish[3],finish[4],finish[2],target[2])
        local start=a.patternStart[5]
        pose[5]=start+((pitch-start+180)%360-180)*u
        return pose
    end
    if a.state=="walk" then
        local swing=math.cos(a.step*2*math.pi)
        -- 躯干前倾随移动速度增加：走 2°，全速追击（118px/s）再加 7°（ACT-MOVE-05、LEAN-02）
        local spd=math.min(1,(a.speed or 0)/76)
        -- 骨盆抬高 1px 让支撑腿更接近伸直（原来髋高 48.5 时支撑相膝屈约 34°，接近半蹲）
        pose={49.5-legParams.pelvisBob*math.cos(a.step*4*math.pi),2+.65*swing+legParams.walkLean*spd,18-15*swing,40+6*swing,-17-5*swing,
            9+23*swing,32+7*swing,2,0}
    elseif a.state=="volley" then
        local spec=ranged.types[a.ranged]
        local t=t/spec.duration
        local kick=a.ranged==6 and math.max(0,1-math.abs(t-spec.release-.045)/.045) or 0
        pose={44-kick,3-9*kick,28,66,0,-12,58,2-5*kick,-2*kick}
    elseif a.state=="attack" and a.cutIndex==2 then
        pose=sample(returnCut,t/attackTime)
    elseif a.state=="attack" then
        local q=motion.sample(currentCut(a),math.min(1,t/attackTime))
        local lean=math.deg(math.atan(q.torsoLean,28))
        pose={motion.hipHeight(q.drop)-2,lean,90+q.joints[1]+lean,q.joints[2],
            math.deg(q.angle),-10-q.shift*.7,54+q.drop*.4,lean*.6,q.shift*.77}

    elseif a.state=="guard" then pose=blend({39,8,40,69,72,-8,84,2,-2},{40,7,42,67,69,-6,82,1,-1},smooth(t/.52))
    elseif a.state=="hurt" then pose=blend({39,-16,-12,44,-30,-24,53,-19,-4},ready,.72*smooth((t-.10)/.28))
    elseif a.state=="down" then pose=sample(collapse,t)
    else pose=blend(ready,{44,8,28,68,20,-12,60,1,0},.5+.5*math.sin(t*4)) end
    if a.state=="guard" then pose[9]=pose[9]-3*guardRule.impact(a) end
    if a.previousPose and t<.12 then return blend(a.previousPose,pose,smooth(t/.12)) end
    return pose
end

-- The collision segment uses the same shoulder, wrist and hilt as the renderer.
local function chestPoint(chestX,chestY,lean,x,y)
    return chestX+x*math.cos(lean)+(y-5.6)*math.sin(lean),chestY-x*math.sin(lean)+(y-5.6)*math.cos(lean)
end
local function swordArm(p)
    local lean=math.rad(p[2])
    local belt=lean*(1-.30*smooth((math.abs(p[2])-7)/12))
    local sx,sy=chestPoint(p[9]+5.6*math.sin(belt),p[1]+5.6*math.cos(belt),lean,-8.2,20.5)
    return sx,sy,p[3]-p[2],p[4]
end
local function armEnds(x,y,upper,flex)
    local ex,ey=offset(x,y,16,upper)
    local wx,wy=offset(ex,ey,15,upper+flex)
    return ex,ey,wx,wy
end
function R.blade(a)
    local p=R.pose(a)
    local _,_,wx,wy=armEnds(swordArm(p))
    local gx,gy=offset(wx,wy,2.8,90+p[5])
    local tx,ty=offset(gx,gy,41*.83,90+p[5])
    return gx,gy,tx,ty
end


return R
