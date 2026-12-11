local S={campBrazierX=1800,reedRescueX=1800}
local titles={"盐场教学","抢滩滩头","三条训练线","上金追击","焚船夜战","梅头坡口","金岙寻人","东门迎敌"}
function S.suppressesFinisher()
    local id = S.id
    return id == "D" or id == "E" or id == "F" or id == "G" or id == "H"
        or (id == "C" and S.route == 2)
        or id == "patrol" or (id == "B" and S.wave < 3)
end
function S.start(id,session)
    S.id=id
    S.done={}
    S.saved=0
    S.merit=0;S.xp=0
    S.attempts=0
    S.title=id=="patrol" and "西门外 · 海防古道" or titles[string.byte(id)-64]
end
function S.reset()
    S.t,S.step,S.route,S.status,S.target,S.time=0,1,nil,nil,nil,0
    S.leader=nil
    S.nextWave=3;S.wave=0;S.bounty=0
    S.practice={}
    S.misses=0;S.lastSwing=-1
    S.calls,S.firstCall,S.lastCall,S.callHeld=0,nil,nil,false
    S.attempts=S.attempts+1
end
local function finish(s) S.status="result";S.result=s end
local function fail() S.status="lost" end
function S.down()
    if S.id=="patrol" then finish("退回西门")
    elseif S.id=="B" then finish("潮水冲散了队伍")
    elseif S.id=="D" then finish("潮涨收队")
    elseif S.id=="F" then finish("坡口失守")
    elseif S.id=="G" then fail()
    else fail() end
end
local drills={
    [3]={"平刺","突进刺"}, [4]={"挥砍","冲锋重斩"},
    [1]={"快射","推掌后翻"}, [6]={"铳击","推掌后翻"}
}
S.drills=drills
function S.tried(w,k)
    if S.id~="A" or not drills[w] then return end
    S.practice[w]=S.practice[w] or {}
    S.practice[w][k]=true
end
function S.commands(w)
    if not drills[w] then return "" end
    local done=S.practice[w] or {}
    local items={}
    for i,k in ipairs({"J","U","K","Shift","AirJ"}) do
        local name=({drills[w][1],drills[w][2],"跳跃","闪避","跳跃攻击"})[i]
        items[i]=(done[k] and "✓ " or "· ")..k.." "..name
    end
    return table.concat(items,"    ")
end
local function completed()
    local n=0
    for w in pairs(drills) do
        local t=S.practice[w]
        if t and t.J and t.U and t.K and t.Shift and t.AirJ then n=n+1 end
    end
    return n
end
S.completed=completed
function S.tick(dt,p)
    S.t=S.t+dt
    local id=S.id
    if id=="A" then
        if completed()==4 and p.x>=881 then finish("操练完成") end
    elseif id=="B" then
        S.target=1280
        if p.x>=1280 then finish("抵达水线") end
    elseif id=="C" and S.route then
        S.time=S.time+dt
        local won=S.route==1 and S.step==2 and S.time-S.ignitedAt>=1 or S.route==2 and S.time>=35 or S.route==3 and S.step==2
        if won then
            if S.route==3 then S.saved=1 end
            S.done[S.route]=true;S.route=nil
            local n=0;for _ in pairs(S.done) do n=n+1 end
            if n>=2 then finish("训练完成 · 救回 "..S.saved.." 人") end
        end
    elseif id=="D" then
        if not S.route then
            if p.x<=270 then S.route="left" elseif p.x>=690 then S.route="right" end
        end
        if S.route=="left" and p.x<=-760 then S.saved=2;S.xp=3;finish("救回百姓 · 经验提高")
        elseif S.route=="right" and p.x>=1720 then S.merit=1;finish("已探明村尾上堤路 · 记战功")
        elseif S.t>75 then finish("潮涨收队") end
    elseif id=="E" then
        S.target=S.step==1 and 1820 or -870
        if S.step==2 and p.x<=-830 then finish("登上船尾")
        elseif S.step==2 and S.t-S.time>50 then fail() end
    elseif id=="F" then
        if S.t>=90 then finish("等到乡亲撤离") end
    elseif id=="G" then
        if S.firstCall and S.t-S.firstCall>=35 then finish("潮水封路，沿岸未寻到王德") end
    elseif id=="H" then
        if S.leader and S.leader.hp<=0 then finish("赤目已倒，余众退去") end
    end
end
S.roads={{394,"倭寨"},{658,"盐船"},{902,"芦苇"}}
function S.nearRoad(x)
    for i,road in ipairs(S.roads) do
        if math.abs(x-road[1])<=52 then return i,road[2] end
    end
end
function S.key(k,p)
    if S.id=="C" and not S.route then
        local i=k=="f" and S.nearRoad(p.x)
        if i and i>=1 and i<=3 and not S.done[i] then
            S.route=i;S.step=1;S.time=0
        end
    elseif k=="f" then
        if S.id=="G" then
            if S.callHeld or S.status then return end
            S.callHeld=true
            S.calls=S.calls+1
            S.firstCall=S.firstCall or S.t
            S.lastCall=S.t
            return true
        elseif S.id=="C" and S.route==1 and S.step==1 and math.abs(p.x-S.campBrazierX)<75 then S.step=2;S.ignitedAt=S.time
        elseif S.id=="C" and S.route==3 and math.abs(p.x-S.reedRescueX)<85 then S.step=2
        elseif S.id=="E" and S.step==1 and math.abs(p.x-1820)<100 then S.step=2;S.time=S.t

        end
    end
end
function S.searchRemaining()
    return S.firstCall and math.max(0,math.ceil(35-S.t+S.firstCall)) or 35
end
function S.hint(separator)
    if S.id=="patrol" and S.loadout and S.loadout.patrolEarned~=nil and not S.loadout.tutorialReturned then
        if S.loadout.patrolEarned>=45 then return table.concat({"赏钱已足","按 X 返回城镇拜访三位店主"},separator or "　") end
        return table.concat({("第 %d 波"):format(S.wave),("挣取赏钱 %.0f/45 文"):format(S.loadout.patrolEarned),"X 返城"},separator or "　")
    end
    if S.id=="patrol" then return table.concat({("第 %d 波"):format(S.wave),("赏钱 %d 文"):format(S.bounty),"X 返城"},separator or "　") end
    local id=S.id
    if id=="A" then
        if completed()==4 then return "操练完成　向右走到校场出口 →" end
        return "任务指引　演练兵器 "..completed().."/4\n随地换武器　1 长枪　2 刀　3 弓　4 火铳"
    elseif id=="B" then return "向右行进，抵达齐腰深水"
    elseif id=="C" then
        if not S.route then
            return "选择任意一条道路，按 F 进入"
        end
        return ({"到右方火盆按 F 点火","守住码头，等船进港 · "..math.max(0,math.ceil(35-S.time)).." 秒","前往最右岸边，按 F 接应妇人"})[S.route]
    elseif id=="D" then return "与王沛分头行动，任选一路　　← 接两名乡亲上堤　　去村尾探上堤路 →"
    elseif id=="E" then return S.step==1 and "向右接近桅杆，按 F 点火" or "向左撤回船尾 · "..math.max(0,math.ceil(50-S.t+S.time)).." 秒"
    elseif id=="F" then return "等候乡亲撤离 · "..math.max(0,math.ceil(90-S.t)).." 秒"
    elseif id=="G" then
        return ("沿岸寻找王德　%d 秒\n沿岸任意处按 F 呼喊\n倭寇会循声赶来　已喊 %d 次"):format(S.searchRemaining(),S.calls)
    elseif id=="H" then return "抵挡敌军进攻\n击败赤目，阻止援兵" end
end
return S
