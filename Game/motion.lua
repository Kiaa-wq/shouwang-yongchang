-- Each pose describes the weight shift, shoulder, front hand and weapon angle.
-- Poses are blended through anticipation, contact, follow-through and recovery.
local function pose(shift, drop, lean, hand, height, angle, stride)
    return {shift=shift,drop=drop,lean=lean,hand=hand,height=height,angle=angle,stride=stride}
end
local spear=pose(0,0,3,22,55,.27,0)
local sword=pose(0,0,3,18,61,1.08,0)
local function move(name,time,start,contact,rest,wind,strike,follow,spin)
    return {name=name,time=time,start=start,contact=contact,rest=rest,wind=wind,strike=strike,follow=follow,spin=spin}
end
local SPEAR_TIME=.52
local SPEAR_START=.30
local SPEAR_CONTACT=.50
local function spearMove(name,windPose,strikePose,followPose)
    return move(name,SPEAR_TIME,SPEAR_START,SPEAR_CONTACT,spear,windPose,strikePose,followPose)
end
-- 三种普攻共用步法、手位与判定时序，只调整出枪方向。
local function spearThrust(name,degrees)
    local aim=math.rad(degrees)
    return spearMove(name,
        pose(-10,5,-8,10,58,.22+aim*.35,-4),
        pose(13,10,10,46,60,.03+aim,14),
        pose(11,9,10,42,59,.03+aim,13))
end
local light={
    {
        move("探刺",.48,.32,.55,spear,pose(-8,5,-9,-18,60,.32,-3),pose(12,9,16,41,60,.02,12),pose(10,8,14,36,60,.01,12)),
        move("斜挑",.54,.32,.65,spear,pose(-5,13,-3,4,40,-.36,0),pose(9,2,11,32,59,.53,13),pose(8,0,9,28,68,.84,12)),
        move("低身进刺",.61,.36,.56,spear,pose(-10,11,-8,-19,52,.11,-4),pose(16,17,19,46,44,-.14,17),pose(13,15,18,42,44,-.12,16))
    },
    {
        move("斜劈",.44,.27,.58,sword,pose(-5,2,-8,0,81,2.24,-3),pose(8,10,12,34,62,-.39,10),pose(9,12,14,28,49,-.92,11)),
        move("反撩",.45,.23,.61,sword,pose(4,13,8,15,40,-1.27,8),pose(7,4,9,35,65,.53,11),pose(3,0,2,17,81,1.59,6)),
        move("横抹",.53,.34,.60,sword,pose(-9,6,-11,-10,70,2.89,-3),pose(12,9,13,40,64,.08,15),pose(11,10,11,31,60,-.27,14))
    },
    {
        spearThrust("平刺",0),
        spearThrust("上刺",8),
        spearThrust("下刺",-8),
        move("绕身横扫",.28,.82,.94,spear,spear,spear,spear)
    }
}
light[1][2].rising=true
local skills={
    move("踏步突刺",.76,.38,.56,spear,pose(-12,13,-11,-24,52,.41,-6),pose(15,15,20,46,54,.02,20),pose(14,12,16,42,54,.02,18)),
    move("回身旋斩",.85,.22,.66,sword,pose(-6,12,-8,6,65,1.86,-3),pose(5,7,9,38,68,.14,9),pose(6,13,12,34,50,-.12,11),true),
    false -- 长枪重击位：原「沉身重刺」已改为突进刺，此槽改由枪尾反扫占用（见下方 spear.sweep）。
}
light[4]={
    move("大弧劈",.70,.36,.64,sword,pose(-11,7,-9,0,80,2,0),pose(15,11,13,38,55,-.4,16),pose(13,12,12,29,45,-1,15)),
    move("前刺",.68,.30,.65,sword,pose(-6,11,-3,7,40,-1,4),pose(12,4,12,38,67,.6,14),pose(9,2,9,23,80,1.4,12))}
skills[4]=move("冲锋重斩",.57,.28,.64,sword,pose(-10,12,-8,4,69,2,0),pose(11,8,11,40,65,.1,16),pose(9,13,12,31,48,-.4,12),true)
light[4][1].armTrack={{-8,130,24},{-34,34,-15},{-58,16,-23}}
light[4][2].armTrack={{-64,18,-20},{-25,82,19},{-8,109,22}}
skills[4].armTrack={{-21,117,24},{-24,48,2},{-54,29,-19}}
local daoCounter=move("双手刀反击",.42,.14,.39,sword,
    pose(-4,5,-3,14,67,1.42,-1),pose(11,8,8,36,60,-.18,11),pose(7,9,7,29,52,-.55,9))
daoCounter.counter=true
daoCounter.heavyBody=true
daoCounter.armTrack={{-22,96,11},{-32,44,-8},{-46,27,-16}}
skills[2].halfTurn=true
-- Full spin returns to the original facing.
-- Upper-arm heading, positive elbow flexion from extension, wrist offset.
local ready={-53,87,24}
local tracks={
    {{-20,122,22},{-37,30,-16},{-54,18,-18}},
    {{-55,19,-17},{-33,83,14},{-17,108,16}},
    {{-46,113,19},{-25,35,-7},{-37,29,-12}},
    {{-44,110,22},{-33,49,4},{-46,32,-10}}
}
for i,m in ipairs(light[2]) do m.armTrack=tracks[i] end
skills[2].armTrack=tracks[4]
-- Oblique cuts cross the view plane; retain the original overhead opener.
for _,w in ipairs({2}) do
    local heavy=w==4
    local m=move("侧步斜砍",heavy and .72 or .51,.30,.66,sword,
        pose(-5,4,-6,0,73,.8,0),pose(9,8,11,36,53,-.3,12),pose(7,10,8,32,46,-.5,10))
    m.armTrack={{-15,75,8},{-39,32,-14},{-48,23,-18}}
    m.oblique=true
    table.insert(light[w],2,m)
end
local aerial={}
aerial[1]=move("凌空斜刺",.65,.17,.49,spear,pose(-4,4,-5,4,66,-.08,0),
    pose(10,4,12,36,59,-.32,0),pose(9,5,10,34,58,-.35,0))
aerial[3]=move("凌空斜刺",.65,.17,.49,spear,pose(-4,4,-5,4,63,-.13,0),
    pose(10,5,13,33,46,-.68,0),pose(8,6,12,31,45,-.74,0))
for _,w in ipairs({2,4}) do
    local m=move("落地劈斩",w==4 and .99 or .68,.25,w==4 and .50 or .60,sword,
        pose(-4,2,-5,4,81,1.4,0),pose(10,9,12,34,50,-.75,0),pose(7,12,9,31,45,-.9,0))
    m.armTrack=w==4 and {{12,104,13},{-63,22,12},{-66,23,13}} or {{12,104,13},{-42,32,-8},{-49,26,-4}}
    m.heavyDive=w==4
    aerial[w]=m
end
for _,m in ipairs(aerial) do m.air=true end
-- ===== 长枪新增招式（《后续需要优化的战斗（武器）问题》P0-3 / P0-4 / P0-5 / P0-6） =====
-- 判定窗口仍由 main.lua 的 resolve() 按 start/contact 驱动；这里只定义出枪姿态与
-- 位移 / 转身 / 收尾标记，伤害与距离统一在 weapons[3] 与 light 层控制。
local spearMoves={}
-- 上挑先沉枪尖再翻起，下压先抬枪尖再向下扫。手位随后跟进。
spearMoves.rising=spearMove("上挑",
    pose(-8,6,-5,12,55,-.18,-3),
    pose(9,3,11,33,66,.60,14),
    pose(7,0,8,25,58,.35,12))
spearMoves.rising.rising=true
spearMoves.rising.tipFirst=true
spearMoves.press=spearMove("下压",
    pose(-6,2,-4,2,55,.45,0),
    pose(11,13,14,33,46,-.48,14),
    pose(13,15,15,29,52,.10,12))
spearMoves.press.press=true
spearMoves.press.tipFirst=true
-- 枪尾反扫：先顺势刺出，再反手用枪尾扫回；只扫身前。
-- 新招式一律不挂 armTrack：armTrack 会用肩/肘关节解算覆盖 pose 的手位与枪角，
-- 而长枪原有的三招正是靠 pose 的 hand/height/angle 直接定位枪姿。
spearMoves.sweep=move("枪尾反扫",.66,.24,.56,spear,
    pose(-8,4,-6,8,48,.34,-4),
    pose(15,12,17,45,58,.02,17),
    pose(9,10,9,32,54,.15,12))
spearMoves.sweep.sweepTrail=true
spearMoves.sweep.tailStart=.26
spearMoves.sweep.tailEnd=.71
-- 突进刺（U）：原「沉身重刺」改造而来，往前冲刺一段再刺出（P0-4）。
local dragonTiming=require("Game.ice-dragon-timing")
spearMoves.lunge=move("突进刺",dragonTiming.duration,.20,.44,spear,
    pose(-9,8,-8,-10,52,.36,-5),
    pose(18,14,22,48,56,.02,22),
    pose(16,12,19,44,56,.02,20))
spearMoves.lunge.lunge=true
spearMoves.lunge.iceDragon=dragonTiming
-- 格挡反击（完美格挡后 J）：专门的快速反击刺，出手比普通前刺更快（P0-6）。
spearMoves.counter=move("反击刺",.36,.18,.32,spear,
    pose(-6,3,-5,14,56,.18,-2),
    pose(11,7,12,44,60,.04,12),
    pose(9,6,10,40,60,.04,10))
spearMoves.counter.counter=true
skills[3]=spearMoves.lunge
local function smooth(t)
    t=math.max(0,math.min(t,1))
    return t*t*(3-2*t)
end
local function clampLead(t,m)
    local beat=math.max(0,math.min(1,(t-m.start+.09)/(m.contact-m.start+.09)))
    return math.sin(math.pi*beat)
end
local function hipHeight(drop)
    return 46-math.min(8,drop*.43)
end
for _,attack in ipairs(light[4]) do attack.heavyBody=true end
skills[4].heavyBody=true
aerial[4].heavyBody=true
local function sample(m,t)
    local a,b,u
    if t<m.start then a,b,u=m.entry or m.rest,m.wind,t/m.start
    elseif t<m.contact then a,b,u=m.wind,m.strike,(t-m.start)/(m.contact-m.start)
    elseif t<.78 then a,b,u=m.strike,m.follow,(t-m.contact)/(.78-m.contact)
    else a,b,u=m.follow,m.rest,(t-.78)/.22 end
    if t>=m.start and t<m.contact then
        -- Break out of the wind-up quickly, then carry momentum past contact.
        u=m.heavyDive and u^1.65 or 1-(1-u)^2.4
    else u=smooth(u) end
    -- 枪头先起势的招式（上挑 / 下压）：把出枪段拆成两段不同的推进量。
    -- 第一段只转枪身朝向（枪尖先动），握点与身体暂不移动；
    -- 第二段才让手位 / 身位跟上（枪身跟随）。两段合起来才是完整的一枪。
    local tipU,bodyU
    if m.tipFirst and t>=m.start and t<m.contact then
        local span=math.max(.001,m.contact-m.start)
        local beat=math.max(0,math.min(1,(t-m.start)/span))
        local split=m.tipLead or .45
        tipU=beat/split
        bodyU=(beat-split)/(1-split)
        if tipU>1 then tipU=1 end
        if bodyU<0 then bodyU=0 end
        tipU=smooth(tipU);bodyU=smooth(bodyU)
    end
    local data={}
    for key in pairs(m.rest) do
        local uu=u
        if tipU then uu=(key=="angle") and tipU or bodyU end
        data[key]=a[key]+(b[key]-a[key])*uu
    end
    if m.rest==sword then
        -- Lead the wrist with the pelvis and shoulder during the release.
        local lead=clampLead(t,m)
        data.shift=data.shift+6*lead
        data.lean=data.lean+9*lead
        data.drop=data.drop+4*math.sin(math.pi*math.min(1,t/m.start))
    end
    local weight=0
    if m.heavyBody then
        weight=smooth((t-m.start)/(m.contact-m.start))*(1-smooth((t-m.contact)/(1-m.contact)))
        data.drop=data.drop+11*weight
        data.shift=data.shift+4*weight
        data.lean=data.lean+6*weight
    end
    if m.armTrack then
        local frames=m.armTrack
        local stages={ready,frames[1],frames[2],frames[3],ready}
        stages[1]=m.entry and m.entry.joints or ready
        local stage=t<m.start and 1 or t<m.contact and 2 or t<.78 and 3 or 4
        local joints={}
        for j=1,3 do
            local weight=u
            if stage==2 then
                local beat=(t-m.start)/(m.contact-m.start)
                local delay=({0,.12,.21})[j]
                local phase=math.max(0,(beat-delay)/(1-delay))
                weight=m.heavyDive and phase^1.6 or smooth(phase)
            end
            joints[j]=stages[stage][j]+(stages[stage+1][j]-stages[stage][j])*weight
        end
        joints[2]=math.max(14,math.min(132,joints[2]))
        if m.spin or m.oblique then
            local sweep=smooth((t-m.start)/(m.contact-m.start))
            local blend=smooth(t/(m.start*.76))*(1-smooth((t-.83)/.17))
            local upper,flex,pitch
            if m.spin then
                upper,flex,pitch=-38+13*sweep,51-19*sweep,0
            else
                -- Lift the grip above the shoulder, sweep outwards, then carry it down.
                -- The curved wrist path and changing blade pitch distinguish this from a thrust.
                upper,flex,pitch=-4-47*sweep,80-52*sweep+12*math.sin(math.pi*sweep),32-61*sweep
            end
            local target={upper,flex,pitch-upper-flex}
            for j=1,3 do joints[j]=joints[j]+(target[j]-joints[j])*blend end
        end
        local upper=math.rad(joints[1])
        local lower=upper+math.rad(joints[2])
        if not m.spin and not m.heavyDive then
            -- As the forearm drops, open the wrist away from the inside elbow.
            local low=smooth((-math.deg(lower)-6)/25)
            joints[3]=joints[3]+(math.max(28,joints[3])-joints[3])*low
        end
        -- Keep the chest above the pelvis. The step supplies the forward travel.
        local posture=data.lean-3
        data.torsoLean=3+posture/(1+math.abs(posture)/3)+7*weight
        local fold=math.max(0,data.torsoLean-3)*.30
        data.fold=fold
        data.elbowX=data.torsoLean*1.25+9+19*math.cos(upper)
        data.elbowY=hipHeight(data.drop)+25-fold+19*math.sin(upper)
        data.hand=data.elbowX+18*math.cos(lower)
        data.height=data.elbowY+18*math.sin(lower)
        data.angle=lower+math.rad(joints[3])
        data.joints=joints
    end
    local turn=m.spin and (m.halfTurn and math.pi or 2*math.pi)*smooth((t-.30)/.52) or 0
    if m.oblique then
        local cut=smooth((t-m.start)/(m.contact-m.start))
        local ready=smooth(t/(m.start*.8))*(1-smooth((t-.8)/.2))
        -- Cross from the far shoulder toward the near hip in a tilted plane.
        turn=(.96-.83*cut)*ready
        data.bladeYaw=math.cos((1.98-1.85*cut)*ready)
    end
    data.legTurn=m.spin and (m.halfTurn and math.pi or 2*math.pi)*smooth((t-.24)/.52) or 0
    data.turn=turn
    data.yaw=math.cos(turn)
    data.depth=m.oblique and 0 or math.sin(turn)
    -- A shallow camera elevation makes the horizontal sweep visible in projection.
    data.tipDepth=m.spin and -1.35*data.depth or data.depth
    if m.sweepTrail then
        local flip=math.pi*smooth((t-m.contact)/(.76-m.contact))*(1-smooth((t-.84)/.16))
        data.bladeYaw=math.cos(flip)
        data.tipDepth=-1.2*math.sin(flip)
    end
    data.flat=m.spin and smooth(t/.22)*(1-smooth((t-.84)/.16)) or 0
    return data
end
for _,w in ipairs({2,4}) do
    for _,m in ipairs(light[w]) do m.time=m.time*1.13 end
end
-- 长枪三招与新增招式不再做整体倍率缩放：time 已是最终手感值。
return {aerial=aerial,light=light,skills=skills,spear=spearMoves,daoCounter=daoCounter,sample=sample,hipHeight=hipHeight}
