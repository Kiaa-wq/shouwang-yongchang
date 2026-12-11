-- Same simulated input policy for each weapon; no HP, shielding or enemy stat overrides.
do
    local originalAxis,originalRandom,originalWaveRandom=heldAxis,run.random,run.waveRandom
    local axis=0
    heldAxis=function() return axis end
    for _,weapon in ipairs({3,4,1,6}) do
        local seed=197
        run.random=function() seed=seed*48271%2147483647;return seed/2147483647 end
        run.waveRandom=run.random
        reset(2,true);p.w=weapon
        local firstLevel,firstEvolution
        for frame=1,21600 do
            axis=0
            if run.screen=="lost" then break end
            if run.screen=="upgrade" then
                firstLevel=firstLevel or run.wave
                local best,weight=1,-1
                for i,c in ipairs(run.cards) do
                    local value=c.weapon and 10 or c.id=="strength" and 7 or c.id=="drain" and 5 or c.id=="health" and 3 or 1
                    if value>weight then best,weight=i,value end
                end
                for _=2,best do key("d") end
                key("return");release("return")
            elseif run.screen=="martial" then
                key("return");release("return")
            elseif run.screen=="reward" then
                if run.rewardWeapon then firstEvolution=firstEvolution or run.wave end
                key("return");release("return")
            elseif run.screen=="town" then
                visit(6);key("return");release("return")
            else
                local nearest,distance=nil,math.huge
                for _,foe in ipairs(foes) do
                    if foe.hp>0 and math.abs(foe.x-p.x)<distance then nearest,distance=foe,math.abs(foe.x-p.x) end
                end
                if nearest then
                    local dir=nearest.x>p.x and 1 or -1
                    local reach=({[1]=300,[6]=470,[3]=130,[4]=64})[weapon]
                    if distance>reach or p.dir~=dir then axis=dir
                    elseif p.state=="idle" then key("j") end
                end
                if p.hp<p.maxhp*.70 then key("e");release("e") end
            end
            update(1/120);update(1/120);render(1/60)
        end
        print(("ENDLESS: BALANCE weapon=%d seconds=%.1f reached=%d kills=%d level=%d first_level_wave=%s first_evolution_wave=%s taken=%.1f")
            :format(weapon,run.stats.elapsed,run.wave,run.kills,run.growth.level,tostring(firstLevel),tostring(firstEvolution),run.survival.damageTaken))
    end
    heldAxis,run.random,run.waveRandom=originalAxis,originalRandom,originalWaveRandom
    reset(2,true)
end
