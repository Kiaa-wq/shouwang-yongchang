-- Appended to a temporary copy of training.lua by run_ice_dragon_combat.py.
-- All casts go through the normal equipment and keyboard paths.
local function runDragonChecks()
    local function cast(target,dir)
        selectTarget(target)
        choose(3)
        p.x,p.dir=410,dir
        if foes[1] then foes[1].x=p.x+dir*150 end
        key("u");release("u")
        update(1/90)
        assert(p.move==motion.spear.lunge and p.state=="special","U binding")
    end
    -- Sample the normal resolver after its physical spear window, then revisit the same victim.
    for _,dir in ipairs({1,-1}) do
        for _,case in ipairs({{190,0,true},{100,90,true},{-45,15,true},{210,0,false},{-125,0,false},{100,145,false}}) do
            cast(2,dir)
            local v=foes[1]
            v.x,v.alt=p.x+dir*case[1],case[2]
            p.t=.70*p.move.time
            resolve(p,foes)
            local event=p.iceDragonHit
            assert((event~=nil)==case[3],"dragon silhouette at "..case[1]..","..case[2])
            resolve(p,foes)
            assert(p.iceDragonHit==event,"repeat FX damage")
        end
        cast(2,dir)
        foes[1].x=p.x+dir*70
        p.t=.42*p.move.time
        resolve(p,foes)
        local event=p.iceDragonHit
        assert(event and not event.previous,"weapon and dragon stacked")
        p.t=.70*p.move.time
        resolve(p,foes)
        assert(event==p.iceDragonHit,"second hit from trailing effect")
    end
    print("ICE_DRAGON: FX-only spear, head, body, outside, overlap and both facings PASS")
    local impactDuration=require("Game.ice-dragon-style").impact.duration
    for _,dir in ipairs({1,-1}) do
        for _,target in ipairs({1,2}) do
            cast(target,dir)
            local event,counts,sawBurst=nil,0,false
            for i=1,105 do
                update(1/90)
                if p.iceDragonHit and p.iceDragonHit~=event then
                    event=p.iceDragonHit
                    counts=counts+1
                    assert(event.dir==dir and math.abs(event.x-(410+dir*150))<=24
                        and math.abs(event.y-(90+foes[1].strikeY))<.01,"world-space contact")
                    assert(freeze>0 and shakeT>0,"hit feedback")
                end
                render()
                local visible=false
                root:eachChild(function(node)
                    if node.tag=="ice-dragon-impact-hit" and node.visible then
                        assert(event and math.abs(node.x-event.x)<.05 and math.abs(node.y-event.y)<.05,
                            "burst drifted away from the world contact")
                        assert(node.scaleX*dir>0,"burst facing")
                        visible,sawBurst=true,true
                    end
                    return false
                end)
                local age=event and clock-event.time
                assert(visible==(age~=nil and age>=0 and age<impactDuration),"burst lifetime or miss")
            end
            assert(counts==target-1 and sawBurst==(target==2) and p.state=="idle" and not p.iceDragonHit,"hit count or cleanup")
            print("ICE_DRAGON: "..(dir==1 and "RIGHT" or "LEFT").." "..(target==1 and "MISS" or "HIT").." events="..counts)
        end
    end
    cast(3,1)
    local enemy=foes[1]
    enemy.state,enemy.dir,enemy.guardCD="guard",-1,0
    enemy.perfectUntil=guardRule.clock+guardRule.perfectWindow
    local hp=enemy.hp
    assert(not damage(enemy,p,2) and hp==enemy.hp and not p.iceDragonHit,"blocked cast emitted a burst")
    enemy.state="idle"
    p.contactX,p.contactHeight=enemy.x,58
    damage(enemy,p,2)
    local first=p.iceDragonHit
    assert(first and enemy.hp<hp and first.x==enemy.x and first.y==148,"raider damage event")
    local other=raiders.spawn(root,targets[3].kind,enemy.x+15)
    foes[#foes+1]=other
    p.contactX=other.x
    damage(other,p,2)
    assert(p.iceDragonHit.previous==first and p.iceDragonHit.x==other.x,"lost second target")
    print("ICE_DRAGON: GUARD / RAIDER / TWO TARGETS PASS")

    local capture=D.Director
    local pending,failed=false,false
    local stage,frame=1,0
    local profile,lastWall={},nil
    root:schedule(function(dt)
        if failed then return true end
        if pending then return false end
        if stage<=3 then
            if frame==0 then
                if stage==3 then
                    selectTarget(2);choose(3);p.dir=1;key("j");release("j")
                else
                    cast(stage==1 and 2 or 1,1)
                    if foes[1] then foes[1].x=p.x+215 end
                end
            end
            if frame<=29 then
                for i=1,3 do update(1/90) end
                render()
                if captureFolder then
                    local filename=string.format("%s/%d-%02d.png",captureFolder,stage,frame)
                    pending=true
                    assert(capture:captureGameAsync(filename,function(ok)
                        pending=false
                        if not ok then failed=true;print("ICE_DRAGON: FAIL capture "..filename) end
                    end),"capture refused")
                end
                frame=frame+1
            else
                stage=stage+1
                frame=0
                if stage==4 and captureFolder then capture:endGameCapture() end
            end
            return false
        end
        -- Warmed scene. Sample real frame intervals over six full casts with capture disabled.
        if stage<=9 then
            local wall=D.App.runningTime
            if frame==0 then cast(2,stage%2==0 and 1 or -1) end
            local remaining=math.min(dt,.1)
            while remaining>0 do
                local step=math.min(1/90,remaining)
                update(step)
                remaining=remaining-step
            end
            render()
            if frame>0 and lastWall and p.move==motion.spear.lunge then profile[#profile+1]=wall-lastWall end
            lastWall=wall
            frame=frame+1
            if p.state=="idle" then stage=stage+1;frame=0 end
            return false
        end
        table.sort(profile)
        local sum=0
        for _,t in ipairs(profile) do sum=sum+t end
        assert(#profile>0,"no active frames sampled")
        print(string.format("ICE_DRAGON: PERF frames=%d mean_ms=%.2f p95_ms=%.2f",#profile,1000*sum/#profile,1000*profile[math.ceil(.95*#profile)]))
        print("ICE_DRAGON: PASS")
        return true
    end)
end
runDragonChecks()
return hud
