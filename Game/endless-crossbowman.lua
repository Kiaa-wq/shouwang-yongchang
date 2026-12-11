local Street=require("Game.endless-street")
local C={art="Game/assets/images/characters/raider/crossbowman-motion.png",
    aim=.62,release=.18,reload=1.12,speed=460,gravity=220,range=346}

-- All six cells share the same scale. The two horizontal poses end 36
-- world units ahead of the pivot, 79 above the supporting surface.
local muzzle,height=36,79
local function phase(a,state)
    a.state,a.t=state,0
end
local function clear(t,x,y,to,h)
    return not t or not Street.trace(t,x,y,to,h) and not Street.earthHit(t.map,x,y,to,h)
end
local function sight(t,x,base,p)
    local dx=p.x-x
    local distance=math.abs(dx)-muzzle
    if distance<6 or distance>C.range-4 then return false end
    local flight=distance/C.speed
    local y=base+height
    local endHeight=y-.5*C.gravity*flight*flight-(p.alt or 0)
    if endHeight<7 or endHeight>91 then return false end
    local tip=x+(dx>0 and muzzle or -muzzle)
    if not clear(t,x,y,tip,y) then return false end
    local lastX,lastY=tip,y
    for i=1,4 do
        local u=i/4
        local nx=tip+(p.x-tip)*u
        local ny=y-.5*C.gravity*(flight*u)^2
        if not clear(t,lastX,lastY,nx,ny) then return false end
        lastX,lastY=nx,ny
    end
    return true
end
-- Only seek a nearby, reachable low ledge with a clear firing lane.
local function perch(t,a,p)
    if not t then return end
    local best,nearest
    for _,b in ipairs(t.map.pieces) do
        if b.kind~="cargo" and not b.rise and b.w>30 then
            local x=math.max(b.x+14,math.min(b.x+b.w-14,a.x))
            local y=b.y+b.h
            local above=y-Street.ground(t.map,x)
            local d=math.abs(x-a.x)
            if above>=20 and above<=75 and d<100 and (not nearest or d<nearest)
                and math.abs(y-(a.terrainHeight or 0))<=75 and sight(t,x,y,p) then
                best,nearest={x=x,y=y},d
            end
        end
    end
    return best
end
function C.update(a,p,dt,shoot,exit,terrain,bounds)
    local base=a.terrainHeight or 0
    if a.state=="windup" then
        if a.t>=C.aim then
            shoot(a,a.x+a.dir*muzzle,90+base+height)
            phase(a,"release")
        end
    elseif a.state=="release" then
        if a.t>=C.release then phase(a,"reload") end
    elseif a.state=="reload" then
        if a.t>=C.reload then phase(a,"idle") end
    elseif a.state=="hurt" then
        if (a.stunLeft or 0)<=0 then phase(a,"idle") end
    elseif a.state~="down" then
        local dx=p.x-a.x
        local toward=dx>=0 and 1 or -1
        local goal=perch(terrain,a,terrain and terrain.pursuit or p)
        if goal then exit=nil end
        local movingUp=goal and base<goal.y-1
        if not exit and not movingUp and math.abs(a.terrainVy or 0)<1 and sight(terrain,a.x,base,p) then
            a.dir=toward;phase(a,"windup")
            return
        end
        local dir=exit or toward
        if movingUp or goal and math.abs(a.terrainVy or 0)>1 then
            local dist=goal.x-a.x
            dir=math.abs(dist)<1 and 0 or dist>0 and 1 or -1
            a.crossbowJump=movingUp and math.abs(dist)<8
        elseif not exit and math.abs(dx)<54 and math.abs(base-(p.alt or 0))<65 then
            dir=-toward
            if bounds and (a.x+dir*22<bounds[1] or a.x+dir*22>bounds[2]) then dir=toward end
        end
        local step=78*dt*dir
        a.state="walk";a.dir=dir==0 and toward or dir
        a.x=a.x+step;a.step=a.step+math.abs(step)/42
    end
end
local cels=require("Game.endless-enemy-cels")
local timings={windup=C.aim,release=C.release,reload=C.reload}
function C.draw(a)
    cels.draw(a,cels.bow,timings)
end
return C
