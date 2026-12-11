local F={art="Game/assets/images/characters/raider/shield-footman-motion.png",
    brace=.44,windup=.38,slash=.16,recover=.54,reach=48}
local function phase(a,state)
    a.state=state;a.t=0
end
function F.update(a,p,dt,damage,exit)
    local dx=p.x-a.x
    if a.state=="hurt" then
        if a.t>.38 then phase(a,"idle") end
    elseif a.state=="guard" then
        if a.t>=F.brace then phase(a,"windup") end
    elseif a.state=="windup" then
        if a.t>=F.windup then phase(a,"slash");a.struck=false end
    elseif a.state=="slash" then
        local y=(p.alt or 0)-(a.terrainHeight or 0)
        if not a.struck and dx*a.dir>=0 and dx*a.dir<=F.reach and y<=48 and y>=-42 then
            a.struck=true;damage(p,a,2)
        end
        if a.t>=F.slash then phase(a,"recover") end
    elseif a.state=="recover" then
        if a.t>=F.recover then phase(a,"idle") end
    else
        a.dir=exit or (dx>=0 and 1 or -1)
        if not exit and math.abs(dx)<=F.reach-2 and math.abs((p.alt or 0)-(a.terrainHeight or 0))<52 then
            phase(a,"guard")
        else
            a.state="walk"
            local step=exit and 85*dt or math.min(math.abs(dx),58*dt)
            a.x=a.x+a.dir*step;a.step=a.step+step/46
        end
    end
end
local cels=require("Game.endless-enemy-cels")
local timings={guard=F.brace,windup=F.windup,slash=F.slash,recover=F.recover}
function F.draw(a)
    cels.draw(a,cels.shield,timings)
end
return F
