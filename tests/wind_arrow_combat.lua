-- Real training input, original collision solver and renderer, in a disposable scene.
local function checkBow()
    local function tick()
        update(1/90)
        render()
    end
    local function nodes(kind)
        local list={}
        root:eachChild(function(n)
            if n.visible and n.tag=="bow-j-"..kind then list[#list+1]=n end
            return false
        end)
        return list
    end
    local function press(k) key(k);release(k) end
    local function start(dir,mode,target,weapon)
        selectTarget(target);choose(weapon or 1)
        p.x=420;p.dir=dir
        if foes[1] then foes[1].x=p.x+dir*322 end
        if mode=="air" then
            press("space")
            for i=1,6 do tick() end
        end
        press(mode=="U" and "u" or "j")
    end
    local function clean()
        for _,name in ipairs({"BowChargeGlow","BowstringEnergy","GatheringWind","ReleaseFlash",
            "ReleaseShockRing","ArrowEnergy","ArrowTrail","WindParticles","ArrowHitBurst"}) do
            assert(#nodes(name)==0,"residual "..name)
        end
    end
    for _,mode in ipairs({"ground","air"}) do
        for _,dir in ipairs({1,-1}) do
            for _,target in ipairs({1,2}) do
                start(dir,mode,target)
                local launched,hit,pastRecovery=false,false,false
                local expectedY
                for frame=1,680 do
                    tick()
                    local b=shots[1]
                    if p.state=="light" and p.t<p.shotWind then
                        assert(#nodes("GatheringWind")==0 and #nodes("ReleaseShockRing")==0,
                            "orbit or shock ring visible before release")
                        assert(#nodes("ArrowTrail")==0 and #nodes("ReleaseFlash")==0)
                    end
                    if b and b.windArrow and not launched then
                        assert(b.power==2 and b.gravity==0 and b.dir==dir)
                        local isAir=mode=="air"
                        local wind=isAir and .32 or .42
                        assert(p.t>=wind and p.t<wind+.014)
                        local _,cel=drawHero(p,clock)
                        assert(cel==(isAir and 8 or 7),"wrong release cel: "..cel)
                        assert(math.abs(math.abs(b.v)-535*(isAir and 1.18 or 1))<.01)
                        assert(#nodes("ReleaseFlash")==1 and #nodes("ArrowTrail")==1)
                        expectedY=b.y;launched=true
                        -- Place an airborne target at the existing horizontal trajectory.
                        if isAir and foes[1] then foes[1].leapHeight=b.y-135 end
                    end
                    if p.state=="idle" and #nodes("ArrowTrail")>0 then pastRecovery=true end
                    for _,sp in ipairs(nodes("ArrowHitBurst")) do
                        assert(foes[1] and math.abs(sp.x-foes[1].x)<.01 and math.abs(sp.y-expectedY)<.01)
                        hit=true
                    end
                end
                assert(launched and hit==(target==2),mode.." target="..target)
                if target==1 then assert(pastRecovery);clean() end
            end
        end
    end
    for _,case in ipairs({{1,"U"},{6,"ground"}}) do
        start(1,case[2],1,case[1])
        for i=1,190 do tick();clean() end
    end
    start(1,"ground",1)
    local overlap=false
    for i=1,720 do
        if i==65 or i==130 then press("j") end
        tick()
        if #nodes("ArrowTrail")>1 then overlap=true end
    end
    assert(overlap);clean()
    print("BOW: 08/09 release, both facings, hits/misses, immunity of U and gun, concurrent arrows and cleanup passed")
    start(1,"ground",2)
    local frame,pending,hitFrame,airFrame=0,false,nil,nil
    local costs={}
    local function capture(name)
        if not folder then return end
        pending=true
        assert(D.Director:captureGameAsync(folder.."/"..name..".png",function(ok)
            assert(ok);pending=false
        end))
    end
    root:schedule(function()
        if pending then return false end
        local now=D.App.runningTime
        tick()
        costs[#costs+1]=(D.App.runningTime-now)*1000
        frame=frame+1
        if frame==34 then capture("01-拉弓")
        elseif frame==41 then capture("02-地面离弦")
        elseif frame==66 then capture("03-箭矢飞行")
        elseif not hitFrame and #nodes("ArrowHitBurst")>0 then hitFrame=frame
        elseif hitFrame and frame==hitFrame+4 then capture("04-实际命中")
        elseif frame==155 then
            assert(hitFrame)
            start(-1,"air",1)
        elseif frame>155 and not airFrame and #nodes("ReleaseFlash")>0 then
            airFrame=frame
        elseif airFrame and frame==airFrame+2 then capture("05-空中离弦")
        elseif frame==235 then
            assert(airFrame)
            table.sort(costs)
            print(string.format("BOW: Lua update+render p95 %.3f ms (%d samples)",costs[math.ceil(#costs*.95)],#costs))
            print("BOW: PASS")
            return true
        end
        return false
    end)
end
checkBow()
return hud
