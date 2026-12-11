local S={art="Game/assets/images/characters/raider/bamboo-spearman-motion.png",
    windup=.50,active=.22,recovery=.64}

-- Atlas cells share a foot pivot. In the thrust cell the point is 248 art
-- units ahead and 111 above the pivot (416 x 210 design units per cell).
local scale=.54
S.reach,S.height=248*scale,111*scale
local function phase(a,state)
    a.state,a.t=state,0
end
local function inLine(p,a)
    local height=S.height+(a.terrainHeight or 0)-(p.alt or 0)
    return height>=4 and height<=86
end
function S.update(a,p,dt,damage,exit)
    local dx=p.x-a.x
    if a.state=="windup" then
        if a.t>=S.windup then phase(a,"slash");a.struck=false end
    elseif a.state=="slash" then
        local ahead=dx*a.dir
        if a.t>=S.active then
            phase(a,"recover")
        elseif not a.struck and ahead>=0 and ahead<=S.reach and inLine(p,a) then
            a.struck=true
            damage(p,a,2)
        end
    elseif a.state=="recover" then
        if a.t>=S.recovery then phase(a,"idle") end
    elseif a.state=="hurt" then
        if (a.stunLeft or 0)<=0 then phase(a,"idle") end
    elseif a.state~="down" then
        a.dir=exit or (dx>=0 and 1 or -1)
        if not exit and math.abs(dx)<=S.reach-12 and inLine(p,a) then
            phase(a,"windup")
        else
            a.state="walk"
            local step=exit and 85*dt or math.min(math.abs(dx),70*dt)
            a.x=a.x+a.dir*step
            a.step=a.step+step/45
        end
    end
end
local cels=require("Game.endless-enemy-cels")
local timings={windup=S.windup,slash=S.active,recover=S.recovery}
function S.draw(a)
    cels.draw(a,cels.spear,timings)
end
return S
