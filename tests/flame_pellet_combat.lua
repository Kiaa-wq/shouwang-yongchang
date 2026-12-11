-- Included in a disposable training scene. Captures use the real renderer and keyboard bindings.
local function checkFlame()
    local function sprites(kind)
        local result={}
        root:eachChild(function(n)
            if n.visible and n.tag=="fire-j-"..kind then result[#result+1]=n end
            return false
        end)
        return result
    end
    local function tick()
        update(1/90);render()
    end
    local function trigger(dir,target,w,action)
        selectTarget(target);choose(w)
        p.dir=dir;p.x=420
        if foes[1] then foes[1].x=p.x+dir*265 end
        key(action);release(action)
    end
    local function idleEffects()
        for _,k in ipairs({"MuzzleFlash","ShockRing","FlameTrail","EmberParticles","GunSmoke","HitExplosion","BulletVisual","FireWrap","PressureWave"}) do
            assert(#sprites(k)==0,"residual "..k)
        end
    end
    for _,dir in ipairs({1,-1}) do
        for _,target in ipairs({1,2}) do
            trigger(dir,target,6,"j")
            local saw,hit=false,false
            for i=1,320 do
                tick()
                local b=shots[1]
                if b and b.flameShot and not saw then
                    assert(p.t>=.22 and p.t<.234 and math.abs(b.v)==900 and b.power==5 and b.gravity==0)
                    assert(#sprites("FlameTrail")==1 and #sprites("ShockRing")==1)
                    assert(#sprites("FireWrap")==1 and math.abs(b.sprite.width*b.sprite.scaleX-4.5*require("Game.flame-pellet-style").BulletVisual.size)<.001)
                    saw=true
                end
                for _,sp in ipairs(sprites("HitExplosion")) do
                    assert(foes[1] and math.abs(sp.x-foes[1].x)<.01)
                    hit=true
                end
            end
            assert(saw and hit==(target==2));idleEffects()
        end
    end
    for _,dir in ipairs({1,-1}) do
        for _,target in ipairs({1,2}) do
            trigger(dir,target,6,"space")
            for i=1,6 do tick() end
            local jumpX=p.x
            key("j");release("j")
            local launchY,hit,warm
            for i=1,320 do
                tick()
                assert(math.abs(p.x-jumpX)<.001,"standing jump shot moved horizontally by "..(p.x-jumpX))
                local b=shots[1]
                if p.state=="light" and p.t<p.shotWind then
                    warm=warm or #sprites("MuzzleFlash")>0
                    assert(#sprites("FlameTrail")==0 and #sprites("ShockRing")==0)
                end
                if b and not launchY then
                    assert(not p.grounded and p.weaponAction=="air" and b.flameShot)
                    assert(p.t>=.34 and p.t<.354 and math.abs(b.v-dir*900*1.18)<.001)
                    assert(b.power==5 and b.gravity==0 and not b.normalShot)
                    local flash=sprites("MuzzleFlash")[1]
                    assert(flash and math.abs(flash.x-b.x)<.01 and math.abs(flash.y-b.y)<.01)
                    assert(#sprites("ShockRing")==1 and #sprites("FireWrap")==1 and #sprites("FlameTrail")==1)
                    launchY=b.y
                    if foes[1] then foes[1].leapHeight=b.y-135 end
                end
                for _,sp in ipairs(sprites("HitExplosion")) do
                    assert(foes[1] and math.abs(sp.x-foes[1].x)<.01 and math.abs(sp.y-launchY)<.01)
                    hit=true
                end
            end
            assert(warm and launchY and (hit==true)==(target==2));idleEffects()
        end
    end
    for _,case in ipairs({{6,"u"},{1,"j"}}) do
        trigger(1,1,case[1],case[2])
        for i=1,105 do tick();idleEffects() end
    end
    -- Repeated full casts on the same scene, including overlap between two live shots.
    trigger(1,1,6,"j")
    local overlap=false
    for i=1,450 do
        if i==78 or i==156 then key("j");release("j") end
        tick()
        if #sprites("FlameTrail")>=2 then overlap=true end
    end
    idleEffects()
    assert(overlap,"two simultaneously flying pellets expected")
    print("FIRE: hits, misses, both directions, repeat casts and cleanup passed; overlap="..tostring(overlap))
    trigger(1,2,6,"j")
    local frame,pending,hitCapture=0,false,false
    local function capture(name)
        if not folder then return end
        pending=true
        assert(D.Director:captureGameAsync(folder.."/"..name..".png",function(ok)
            assert(ok);pending=false
        end))
    end
    local costs={}
    root:schedule(function()
        if pending then return false end
        local start=D.App.runningTime
        tick()
        costs[#costs+1]=1000*(D.App.runningTime-start)
        frame=frame+1
        if frame==22 then capture("07-开火") end
        if frame==34 then capture("弹丸飞行") end
        if not hitCapture and #sprites("HitExplosion")>0 then hitCapture=true;capture("实际命中") end
        if frame>=150 then
            table.sort(costs);print(string.format("FIRE: update+render Lua p95 %.3f ms (%d samples)",costs[math.ceil(#costs*.95)],#costs))
            assert(hitCapture);print("FIRE: PASS");return true
        end
        return false
    end)
end
checkFlame()
return hud
