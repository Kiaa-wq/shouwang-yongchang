-- Retail state, real attack poses and hit pipeline, isolated Dora SSR profile.
local M=require("Game.endless-martial")
local C=require("Game.endless-checkpoint")
local t1,t2,t3="spear_shadows.1","spear_shadows.2","spear_shadows.3"
local function fresh()
    reset(2,true);field.withdraw();run.wait=1000
    p.w=3;p.x=100;p.dir=1;p.alt=0;p.grounded=true
end
local function offered(pool,id)
    for i,item in ipairs(pool) do if item==id then return i end end
end
local function learn(id,capture)
    local g=run.growth;g.level=g.level+5
    run:afterGrowth();assert(run.screen=="martial")
    key("return");release("return")
    local draft=assert(g.martial.draft)
    local i=assert(offered(draft.ids,id))
    if capture then audit.capture(capture) end
    run.martialView:confirm(i)
    assert(g.martial.learned[id] and not M.claim(g,id,draft))
end
local function enemy(distance)
    local e=field.spawnEnemy("saber",p.x+distance)
    e.hp=500;e.maxhp=500;e.counterProtected=true
    return e
end
local function swing(capture)
    change(p,"idle");p.chainWeapon=nil;initiate("light")
    local move=assert(p.move)
    for i=1,90 do
        p.t=move.time*i/100;resolve(p,foes)
        if capture and i==math.floor((move.start+.08)*100) then render(0);audit.capture(capture) end
    end
    return assert(p.hit.martial)
end
local function sample(n,damage,shot)
    field.withdraw();local e=enemy(65);local event=swing(shot)
    assert(#event.offsets==n and math.abs((500-e.hp)-damage)<.001,
        ("lanes %d/%d damage %.4f/%.4f"):format(#event.offsets,n,500-e.hp,damage))
    local actual=500-e.hp
    -- Re-evaluating an active pose in the same attack cannot deal or charge twice.
    p.t=p.move.time*(p.move.start+.08);resolve(p,foes);resolve(p,foes)
    assert(math.abs((500-e.hp)-actual)<.001)
    return event
end
fresh();field.testStill=true
assert(not offered(M.pool(run.growth,3),t2) and not offered(M.pool(run.growth,3),t3))
learn(t1);sample(2,21.25)
assert(not offered(M.pool(run.growth,3),t1) and not offered(M.pool(run.growth,3),t3))
learn(t2,"五重枪影-秘籍");sample(4,30,"五重枪影-实战")
learn("spear_giant.1");local giant=sample(4,30);assert(giant.scale==1.25)
learn(t3,"万枪归宗-秘籍")
assert(not offered(M.pool(run.growth,3),t3))
sample(4,30);assert(run.stats.spearFormationStep==1)
change(p,"idle");initiate("light");p.t=0;resolve(p,foes)
assert(not p.hit.martial.offsets and run.stats.spearFormationStep==1)
change(p,"idle");p.w=4;initiate("light");p.t=p.move.time*.45;resolve(p,foes)
assert(run.stats.spearFormationStep==1)
change(p,"idle");p.w=3;sample(4,30);assert(run.stats.spearFormationStep==2)
field.withdraw();change(p,"idle");run:show("paused");assert(run:saveLiving())
local cp=require("Game.endless-profile").open(run.store.dir).data.active.checkpoint
assert(C.valid(cp) and cp.stats.spearFormationStep==2)
cp.stats.spearFormationStep=3;assert(not C.valid(cp));cp.stats.spearFormationStep=2
run:show(nil);C.restore(run,cp,field.enterMap,field.spawnEnemy)
run:startWave(2);field.enterMap(run.plan.map);run.wait=1000;p.x=100;p.dir=1
local burst=sample(8,34.375,"万枪归宗-枪阵")
assert(burst.formation and burst.scale==1.25 and run.stats.spearFormationStep==0)
sample(4,30)
print("ENDLESS: prerequisite and cap, real cards; base=12.5 I=21.25 II=30 III=30/30/34.375, giant combo; cancelled windup, swap, duplicate frame, disk save and travel cadence PASS")
-- The standing crate blocks low lanes. A high lane can legitimately pass above its 72-unit top.
local routes=require("Game.endless-routes")
run.routeBoard=routes.create(5,run.runId);run.routeBoard.offers[2].layout="blade_alley"
run.routeBoard.selected=2;run.routeBoard.locked=true;run.routeId="dao_shi";run.completed=5
run:startWave(6);field.enterMap(run.plan.map);run.wait=1000;p.x=937;p.dir=1
local e=enemy(120);run.stats.spearFormationStep=2;local blocked=swing()
local covered=500-e.hp
assert(blocked.formation and math.abs(covered-4.375)<.001,"covered damage "..covered)
field.terrain.nodes[4].visible=false;run.stats.spearFormationStep=2;e.hp=500
swing()
assert(500-e.hp>covered,"removing cargo should open the lower lanes")
print(("ENDLESS: blade-alley actual cargo covered=%.3f open=%.3f PASS"):format(covered,500-e.hp))
-- Instrumented intervals with the same 30 enemies, fixed positions and one legal swing per 90 frames.
local function frames(tier)
    fresh()
    if tier>0 then learn(t1);learn(t2);learn(t3) end
    for i=1,30 do
        local e=enemy(44+((i-1)%10)*6);e.hp=50000;e.maxhp=e.hp
        e.state="hurt";e.stunLeft=30;e.pushLeft=0
    end
    run.survival.shield=10000
    local times={};local start=D.App.runningTime;local sawBurst=false
    for frame=1,270 do
        if (frame-1)%80==0 and p.state=="idle" then key("j");release("j") end
        update(1/60);render(1/60)
        local ev=p.hit and p.hit.martial
        if ev and ev.offsets then
            sawBurst=sawBurst or ev.formation
            for _,lane in ipairs(ev.hits) do assert(lane.count<=field.martial.shadowTargets) end
            for _,n in pairs(ev.perTarget) do assert(n<=ev.limit) end
            assert(#shots==0)
        end
        D.sleep(0);local now=D.App.runningTime
        times[frame]=(now-start)*1000;start=now
    end
    assert(tier==0 or sawBurst,"live J attack must trigger a formation")
    table.sort(times)
    return ("P50=%.2f P95=%.2f P99=%.2f ms"):format(times[135],times[257],times[268])
end
local baseline=frames(0);local enhanced=frames(3)
print("ENDLESS: actual cargo, 30-target draw and collision, 270 sampled intervals per case; baseline "..baseline.." formation "..enhanced.." PASS")
fresh();assert(not run.stats.spearFormationStep and not run.growth.martial.learned[t3]);field.testStill=false
