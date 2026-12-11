local Economy=require("Game.endless-economy")
local B={}
local specs={
    spear={"枪出如龙","长枪击杀敌人",3,35,3},
    blade={"横刀立马","双手刀击杀敌人",3,35,4},
    bow={"箭无虚发","弓击杀敌人",3,35,1},
    gun={"火器争锋","火铳击杀敌人",3,35,6},
    elite={"擒贼先擒王","击败阶段精英",1,45},
    boss={"江湖除恶","击败阶段首领",1,35},
    clean={"刀枪不入","无伤完成首波",1,50},
    fast={"苦修之路","首波不食用食物",1,35},
    arsenal={"十八般武艺","四种武器各击杀一人",4,80},
    duel={"决战无伤","无伤完成首领波",1,80},
}
B.specs=specs
local function job(kind,wave)
    return {kind=kind,id=("%d/%s"):format(wave,kind),count=0}
end
function B.arrive(run,map)
    local prev=run.bounties
    if prev and prev.wave==run.completed then return end
    local results={}
    if prev then
        for _,r in ipairs(prev.results) do if r.done and not r.paid then results[#results+1]=r end end
        for _,j in ipairs(prev.jobs) do
            if j.selected then
                j.done=j.count==specs[j.kind][3];results[#results+1]=j
            end
        end
    end
    local wave=run.completed
    local b={wave=wave,map=map.arena,jobs={},results=results}
    local pool={"spear","blade","bow","gun","elite","boss","clean","fast"}
    -- All routes guarantee an elite, a boss and at least four opponents outside timed waves.
    local seed=(run.runId*271+wave*7919+run.survival.wallet.seed)%2147483646+1
    local function pick(n) seed=seed*48271%2147483647;return 1+seed%n end
    for i=1,5 do b.jobs[i]=job(table.remove(pool,pick(#pool)),wave) end
    b.jobs[6]=job(pick(2)==1 and "arsenal" or "duel",wave)
    run.bounties=b
end
-- Layouts may exclude tasks their terrain or encounter set cannot support.
function B.compatible(board,layout)
    for _,j in ipairs(board.jobs) do
        if j.selected and layout.excludedJobs and layout.excludedJobs[j.kind] then
            return false,"此路线无法完成「"..specs[j.kind][1].."」"
        end
    end
    return true
end
function B.unpaid(b)
    for _,r in ipairs(b.results) do if r.done and not r.paid then return true end end
    return false
end
local function atBoard(run)
    return run.screen=="town" and run.town and run.town.page==4 and not run.leaving
        and run.bounties and not run.bounties.locked and run.bounties.wave==run.completed
end
function B.toggle(run,i)
    if not atBoard(run) then return false end
    local b=run.bounties
    local j=b.jobs[i]
    if not j or B.unpaid(b) then return false end
    if not j.selected and run.routeBoard then
        local layout=require("Game.endless-routes").current(run.routeBoard)
        if layout.excludedJobs and layout.excludedJobs[j.kind] then return false end
    end
    local n=0
    for k=1,5 do if b.jobs[k].selected then n=n+1 end end
    if i<=5 and not j.selected and n>=2 then return false end
    j.selected=not j.selected
    return true
end
function B.collect(run)
    if not atBoard(run) then return 0 end
    local total=0
    for _,r in ipairs(run.bounties.results) do
        if r.done and not r.paid then
            total=total+Economy.awardBounty(run.survival,specs[r.kind][4])
            r.paid=true
        end
    end
    return total
end
local function active(run)
    local b=run.bounties
    return b and b.locked and run.wave>b.wave and run.wave<=b.wave+5 and run.plan.map.arena==b.map
end
function B.kill(run,foe)
    if not active(run) or foe.waveSpawn~=run.wave or not foe.bountyWeapon then return end
    for _,j in ipairs(run.bounties.jobs) do
        local rule=specs[j.kind]
        if j.selected and j.count<rule[3] then
            local hit=foe.bountyWeapon==rule[5] or j.kind=="elite" and foe.elite or j.kind=="boss" and foe==run.boss
            if j.kind=="arsenal" then
                local bit=({[1]=1,[3]=2,[4]=4,[6]=8})[foe.bountyWeapon]
                if bit and ((j.mask or 0)&bit)==0 then j.mask=(j.mask or 0)|bit;hit=true end
            end
            if hit then j.count=j.count+1 end
        end
    end
end
function B.finishWave(run)
    if not active(run) then return end
    local first=run.wave==run.bounties.wave+1
    local clean=run.survival.damageTaken==run.waveDamage
    for _,j in ipairs(run.bounties.jobs) do
        if j.selected and (j.kind=="clean" and first and clean or j.kind=="fast" and first and run.stats.food==run.waveFood
            or j.kind=="duel" and run.plan.kind=="boss" and run.bossDefeated and clean) then j.count=1 end
    end
end
function B.tracked(board)
    local parts={}
    for _,j in ipairs(board.jobs) do
        if j.selected then parts[#parts+1]=("%s %d/%d"):format(specs[j.kind][1],j.count,specs[j.kind][3]) end
    end
    return table.concat(parts,"　")
end
function B.hud(run)
    return active(run) and B.tracked(run.bounties) or ""
end
function B.valid(b)
    if type(b)~="table" or type(b.wave)~="number" or not math.tointeger(b.wave) or b.wave<5 or b.wave%5~=0 or (b.map~=2 and b.map~=3)
        or type(b.jobs)~="table" or #b.jobs~=6 or type(b.results)~="table" or #b.results>3 then return false end
    local function valid(j)
        local r=type(j)=="table" and specs[j.kind]
        return r and type(j.id)=="string" and type(j.count)=="number" and j.count%1==0 and j.count>=0 and j.count<=r[3]
            and (j.mask==nil or type(j.mask)=="number" and j.mask%1==0 and j.mask>=0 and j.mask<=15)
    end
    local seen,ordinary={},0
    for i,j in ipairs(b.jobs) do
        if not valid(j) or j.id~=("%d/%s"):format(b.wave,j.kind) or seen[j.id] then return false end
        local special=j.kind=="duel" or j.kind=="arsenal"
        if special~=(i==6) or (j.selected~=nil and type(j.selected)~="boolean") then return false end
        seen[j.id]=true
        if i<=5 and j.selected then ordinary=ordinary+1 end
    end
    if ordinary>2 or b.locked~=nil and type(b.locked)~="boolean" then return false end
    for _,r in ipairs(b.results) do
        if not valid(r) or seen[r.id] or not r.selected or r.done~=(r.count==specs[r.kind][3])
            or (r.paid~=nil and (r.paid~=true or not r.done)) then return false end
        local stage,kind=r.id:match("^(%d+)/(%a+)$")
        stage=tonumber(stage)
        if kind~=r.kind or not stage or stage<5 or stage%5~=0 or stage>=b.wave then return false end
        seen[r.id]=true
    end
    return true
end
return B
