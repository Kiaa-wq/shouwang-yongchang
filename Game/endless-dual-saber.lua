local M={art="Game/assets/images/characters/raider/twin-saber-motion.png",windup=.36,recovery=.78}
local cuts={
    {start=.04,finish=.13,duration=.20,reach=58,height=24},
    {start=.055,finish=.14,duration=.22,reach=59,height=72},
    {start=.085,finish=.18,duration=.25,reach=52,height=32},
}
local function phase(a,state)
    a.state,a.t=state,0
end
local function step(a,dir,distance)
    a.state="walk";a.dir=dir;a.x=a.x+dir*distance;a.step=a.step+distance/42
end
function M.update(a,p,dt,damage,exit,bounds)
    local dx=p.x-a.x
    local dir=dx>=0 and 1 or -1
    local base=a.terrainHeight or 0
    if a.state=="windup" then
        if a.t>=M.windup then a.duelCut=1;a.struck=false;phase(a,"slash") end
    elseif a.state=="slash" then
        local c=cuts[a.duelCut]
        local h=base+c.height-(p.alt or 0)
        if not a.struck and a.t>=c.start and a.t<=c.finish and dx*a.dir>=0 and dx*a.dir<=c.reach and h>=4 and h<=89 then
            a.struck=true;damage(p,a,1)
        end
        if a.t>=c.duration then
            if a.duelCut==#cuts then phase(a,"recover")
            else a.duelCut=a.duelCut+1;a.struck=false;phase(a,"slash") end
        end
    elseif a.state=="recover" then
        if a.t>=M.recovery then a.flankTried=nil;phase(a,"idle") end
    elseif a.state=="hurt" then
        if (a.stunLeft or 0)<=0 then phase(a,"idle") end
    elseif a.state~="down" then
        local sameLane=math.abs(base-(p.alt or 0))<60
        if exit or not sameLane or math.abs(dx)>165 then a.flankX=nil end
        if not exit and sameLane and not a.flankTried and math.abs(dx)>=49 and math.abs(dx)<=94 and p.dir==-dir then
            a.flankX=math.max(bounds[1]+12,math.min(bounds[2]-12,p.x+dir*30))
            a.flankTime=.88;a.flankTried=true
        end
        if a.flankX then
            local left=a.flankX-a.x
            a.flankTime=a.flankTime-dt
            if math.abs(left)>3 and a.flankTime>0 then
                step(a,left>=0 and 1 or -1,math.min(math.abs(left),140*dt));return
            end
            a.flankX=nil
        end
        if not exit and sameLane and math.abs(dx)<=46 then
            a.dir=dir;phase(a,"windup")
        else
            step(a,exit or dir,exit and 85*dt or math.min(math.abs(dx),94*dt))
        end
    end
end
local cels=require("Game.endless-enemy-cels")
local timings={windup=M.windup,cuts={cuts[1].duration,cuts[2].duration,cuts[3].duration},recover=M.recovery}
function M.draw(a)
    cels.draw(a,cels.twin,timings)
end
return M
