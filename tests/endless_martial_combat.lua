-- Engine probe. Uses the live actor, pose sampler, projectile loop and retail registry.
local M=require("Game.endless-martial")
local C=require("Game.endless-checkpoint")
local B=field.martial
local base=require("Game.combat-balance")
local function near(n,m) return math.abs(n-m)<.001 end
local function fresh(w,ids)
    reset(2,true);field.withdraw();run.wait=1000
    p.w=w;p.x=100;p.dir=1;p.alt=0;p.grounded=true
    local g=run.growth
    for _,id in ipairs(ids or {}) do
        g.level=g.level+5
        assert(M.choose(g,w))
        local d=g.martial.draft
        assert(M.claim(g,id,d))
    end
    return g
end
local function foe(dist,hp)
    local e=field.spawnEnemy("saber",p.x+dist);e.hp=hp or 500;e.maxhp=e.hp
    e.counterProtected=true
    return e
end
local function melee(w,ids,dist,wall)
    fresh(w,ids);local e=foe(dist)
    local other=foe(dist+2)
    if wall then
        field.terrain={map={pieces={{kind="cargo",x=p.x+16,w=18,y=0,h=140}}},nodes={{visible=true}},damage={}}
    end
    initiate("light");local move=assert(p.move)
    for i=1,90 do
        p.t=move.time*i/100
        resolve(p,foes)
    end
    if wall then field.terrain=nil end
    return 500-e.hp,500-other.hp,move
end
local s1="spear_shadows.1"
local s2="spear_giant.1"
local d1="blade_giant.1"
local d2="blade_arc.1"
local function reach(w,ids)
    fresh(w,ids);initiate("light");local m=p.move
    field.martial.event(run,p)
    local furthest=0
    for i=1,90 do
        p.t=m.time*i/100
        if i/100>=m.start+.035 and i/100<=m.contact+.09 then
            local q=motion.sample(m,i/100)
            for x=furthest+1,180 do
                if touches(p,{x=p.x+x,alt=0},q,false) then furthest=x end
            end
        end
    end
    return furthest
end
for _,w in ipairs({3,4}) do
    local giant=w==3 and s2 or d1
    local ordinary=reach(w,{});local extended=reach(w,{giant})
    assert(extended>ordinary+3,"reach "..w.." "..ordinary.."/"..extended)
    local before,_,animation=melee(w,{},extended)
    local after,_,larger=melee(w,{giant},extended)
    assert(before==0 and after>0 and animation==larger)
    print(("ENDLESS: reach weapon=%d base=%d giant=%d unchanged animation PASS"):format(w,ordinary,extended))
end
local direct=melee(3,{},65)
local combined,second=melee(3,{s1,s2},65)
assert(near(direct,12.5) and near(combined,direct*1.7) and near(second,combined))
assert(melee(3,{s1,s2},60,true)==0)
print(("ENDLESS: two targets, combined spear %.3f -> %.3f, wall blocks all lanes PASS"):format(direct,combined))
local function step(dt) update(dt);render(dt) end
for _,w in ipairs({1,6,4}) do
    local id=({[1]="bow_volley.1",[6]="gun_spread.1",[4]=d2})[w]
    local function releaseCount(enhanced)
        fresh(w,enhanced and {id} or {})
        local enemy=foe(w==4 and 125 or 90);enemy.wait=90
        initiate("light");local duration=timings(p)
        if w==4 then
            p.t=(p.move.start+.05)*p.move.time
        else p.t=duration+.001 end
        resolve(p,foes);resolve(p,foes);render(.01)
        local count=#shots
        if enhanced then
            if w~=4 then
                assert(count==3 and shots[2].vy<0 and shots[3].vy>0)
                for _,b in ipairs(shots) do
                    assert(w==1 and b.windVisualReady or w==6 and b.flameShot)
                    assert(near(b.sprite.scaleX,shots[1].sprite.scaleX))
                end
            else assert(count==1 and shots[1].martialSource==d2) end
        end
        change(p,"idle");p.w=3
        for i=1,120 do
            if #shots==0 then break end
            step(1/90)
        end
        assert(#shots==0)
        if enhanced then
            assert(enemy.lastAttackWeapon==w and enemy.lastAttackId==1)
            assert((run.stats.martialDamage or {})[id]>0)
        end
        return count,500-enemy.hp
    end
    local a,damageA=releaseCount(false)
    local b,damageB=releaseCount(true)
    local full=base.againstRaider(w,false,1,0)
    assert(w==4 and a==0 and near(damageB,full*.35) or b==3 and a==1 and near(damageA,full) and near(damageB,full*1.7),
        w.." hits "..damageA.."/"..damageB)
    print(("ENDLESS: weapon=%d objects=%d->%d base=%.3f breakthrough=%.3f after swap PASS"):format(w,a,b,damageA,damageB))
end
-- A real cargo partition on the shipped blade-alley map blocks the traveling edge.
fresh(4,{d2})
local routes=require("Game.endless-routes")
run.routeBoard=routes.create(5,run.runId)
run.routeBoard.offers[2].layout="blade_alley";run.routeBoard.selected=2;run.routeBoard.locked=true
run.routeId="dao_shi";run.completed=5;run:startWave(6);field.enterMap(run.plan.map);run.wait=1000
p.x=860;p.dir=1;local blocked=foe(205)
initiate("light");p.t=(p.move.start+.05)*p.move.time;resolve(p,foes);render(.01)
change(p,"idle")
for i=1,100 do step(1/90);if #shots==0 then break end end
assert(#shots==0 and blocked.hp==500 and field.terrain.damage["4"]==1,("wave/cargo shots=%s hp=%s cargo=%s"):format(#shots,blocked.hp,tostring(field.terrain.damage["4"])))
-- Only a side arrow reaches the high target; switch weapons before impact.
fresh(1,{"bow_volley.1"})
run:startWave(6);run.wait=1000;local mark={kind="bow",count=0,selected=true}
run.bounties={wave=5,map=run.plan.map.arena,locked=true,jobs={mark},results={}}
local high=foe(180,1);high.waveSpawn=6
initiate("light");p.t=timings(p)+.002;resolve(p,foes);render(.01)
local highLane=shots[3]
-- Freeze the target on a ledge while still running the actual swept projectile checks.
local ground=highLane.y-90+4
change(p,"idle");p.w=4
for i=1,180 do
    high.x=p.x+180;high.leapHeight=ground;high.counterProtected=true
    step(1/90)
    if high.defeatCounted then break end
end
assert(high.defeatCounted and high.lastAttackSource=="bow_volley.1" and high.bountyWeapon==1 and mark.count==1,"side arrow bounty")
run:defeated(high);assert(mark.count==1)
print("ENDLESS: blade-alley cargo blocks blade wave; side-arrow kill credits bow bounty once after switch PASS")
-- Capture the retail pose and actual rendered objects in a deterministic engine frame.
for _,sample in ipairs({{3,{s1,s2},"枪影与化形"},{4,{d1,d2},"巨刃与刀气"},{1,{"bow_volley.1"},"三矢齐发"},{6,{"gun_spread.1"},"三弹散射"}}) do
    fresh(sample[1],sample[2]);local target=foe(330)
    initiate("light")
    if p.move then p.t=(p.move.start+.07)*p.move.time else p.t=timings(p)+.002 end
    resolve(p,foes);render(.01)
    if sample[1]~=3 then
        for i=1,(sample[1]==4 and 36 or 19) do step(1/90) end
    end
    field.testStill=true;audit.capture("实机-"..sample[3]);field.testStill=false
end
-- Deliberately emit faster than legal player input, then release the burst on a 30-enemy field.
fresh(1,{"bow_volley.1"});run.survival.shield=10000
for i=1,30 do foe(180+i*9) end
for i=1,15 do
    change(p,"idle");initiate("light");p.t=timings(p)+.001
    resolve(p,foes);render(.001)
end
local secondary=0
for _,shot in ipairs(shots) do if shot.martialSource then secondary=secondary+1 end end
assert(secondary==B.liveLimit and #shots==15+secondary)
local function benchmark()
    local intervals={}
    field.testStill=true
    local start=D.App.runningTime
    for i=1,180 do
        step(1/60);D.sleep(0)
        local now=D.App.runningTime;intervals[i]=(now-start)*1000;start=now
    end
    field.testStill=false;table.sort(intervals)
    return ("p50=%.2fms p95=%.2fms p99=%.2fms"):format(intervals[90],intervals[171],intervals[179])
end
local boosted=benchmark()
field.enterMap(run.plan.map);assert(#shots==0)
fresh(1,{});run.survival.shield=10000
for i=1,30 do foe(180+i*9) end
for i=1,15 do
    change(p,"idle");initiate("light");p.t=timings(p)+.001
    resolve(p,foes);render(.001)
end
assert(#shots==15)
print(("ENDLESS: 30 enemies and 15 simultaneous shots, 180 samples per case: baseline %s; with %d secondary %s; map cleanup PASS"):format(benchmark(),secondary,boosted))
-- Normal key input in the active world; derived rounds respect direction and the primary stays intact.
fresh(6,{"gun_spread.1"});p.dir=-1;key("j");release("j")
for i=1,100 do step(1/90);if #shots>0 then break end end
assert(#shots==3 and shots[1].flameShot and shots[2].v<0 and shots[3].v<0)
print("ENDLESS: left-facing J attack produced primary muzzle flash and two real side rounds PASS")
fresh(3,{});run.growth.level=5;run:afterGrowth()
assert(run.screen=="martial");key("return");release("return");render(0)
assert(#run.growth.martial.draft.ids==2);D.sleep(.1);audit.capture("实装突破-长枪秘籍")
key("return");release("return");assert(not run.screen)
local cp=C.capture(run,foes);assert(C.valid(cp));C.restore(run,cp,field.enterMap,field.spawnEnemy)
assert(run.growth.martial.claimed==1)
run:startWave(2);assert(run.growth.martial.claimed==1)
reset(2,true);assert(run.growth.martial.claimed==0)
print("ENDLESS: retail choices, disk schema, map inheritance, restart PASS")

-- Freeze the normal frame scheduler and sample the same retail attack over time.
field.testStill=true
for _,case in ipairs({{6,"gun_spread.1","gun"},{1,"bow_volley.1","bow"},
    {3,"spear_shadows.1","spear"},{4,"blade_arc.1","blade"}}) do
    local w,id,label=table.unpack(case)
    fresh(w,{id});p.x=380;field.camera=0
    initiate("light")
    if w==3 or w==4 then p.t=p.move.start*p.move.time+.01 else p.t=timings(p)+.001 end
    resolve(p,foes);render(0)
    local peak=0
    local tag=({[6]="fire-j-FireWrap",[1]="bow-j-ArrowEnergy",[3]="martial-spear-edge",[4]="martial-blade-trail"})[w]
    for i=1,7 do
        for j=1,2 do step(1/60) end
        local visible=0
        local function countLayers(node)
            if not node.visible then return end
            if node.tag==tag then visible=visible+1 end
            node:eachChild(function(child) countLayers(child);return false end)
        end
        countLayers(root)
        peak=math.max(peak,visible)
        audit.capture(("fx-%s-%02d"):format(label,i))
    end
    assert(peak==({[6]=3,[1]=3,[3]=2,[4]=1})[w],label.." actual effect layers: "..peak)
    print(("ENDLESS: %s peak visible %s layers=%d PASS"):format(label,tag,peak))
end
field.testStill=false
