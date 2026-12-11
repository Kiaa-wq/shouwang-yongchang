local Street=require("Game.endless-street")
local M={art="Game/assets/images/characters/raider/mountain-porter-motion.png",
    windup=.76,impact=.20,recovery=.90,reach=64,waveReach=153,waveSpeed=215}
local function phase(a,state)
    a.state,a.t=state,0
end
local function land(a,p,t,damage)
    local base=a.terrainHeight or 0
    local target=a.x+a.dir*M.reach
    local box,edge=Street.trace(t,a.x,base+12,target,base+12)
    local ahead=(p.x-a.x)*a.dir
    local y=(p.alt or 0)-base
    local contact=ahead>=0 and ahead<=M.reach and y<64 and y>=-60 and (not box or ahead<math.abs(edge-a.x))
    if contact then damage(p,a,2) end
    if box then
        Street.hit(t,box,3)
    else
        -- Start at the painted hammer head; do not project its front across a ledge.
        local x,y=a.x,base
        for i=1,8 do
            local nextX=x+a.dir*7
            local nextY=Street.floor(t,nextX,y,7,x)
            if math.abs(nextY-y)>8 then break end
            x,y=nextX,nextY
            if i==8 then
                a.quake={x=x,y=y,dir=a.dir,left=M.waveReach-56,spent=contact}
            end
        end
    end
    phase(a,"slam")
end
function M.advanceWave(a,p,t,dt,damage)
    local q=a.quake
    if not q then return end
    local step=math.min(q.left,M.waveSpeed*dt)
    local to=q.x+q.dir*step
    local h=Street.floor(t,to,q.y,step,q.x)
    local _,edge=Street.trace(t,q.x,q.y+5,to,h+5)
    if math.abs(h-q.y)>step+1 or to<t.map.bounds[1] or to>t.map.bounds[2] then a.quake=nil;return end
    local front=edge or to
    local along=(p.x-q.x)*q.dir
    local elevation=(p.alt or 0)-h
    if not q.spent and along>=-5 and along<=(front-q.x)*q.dir+(edge and 0 or 5) and elevation<=18 and elevation>=-8 then
        q.spent=true
        damage(p,{raider=true,porter=true,enemyShot=true,projectile=true,contactHeight=h+8,x=q.x,dir=q.dir,w=a.w,endlessAttack=a.endlessAttack},1)
    end
    q.x,q.y,q.left=to,h,q.left-step
    if edge or q.left<=0 then a.quake=nil end
end
function M.update(a,p,dt,damage,exit,t)
    local base=a.terrainHeight or 0
    if a.state=="windup" then
        if a.t>=M.windup then land(a,p,t,damage) end
    elseif a.state=="slam" then
        if a.t>=M.impact then phase(a,"recover") end
    elseif a.state=="recover" then
        if a.t>=M.recovery then phase(a,"idle") end
    elseif a.state=="hurt" then
        if (a.stunLeft or 0)<=0 then phase(a,"idle") end
    elseif a.state~="down" then
        local dx=p.x-a.x
        local dir=exit or (dx>=0 and 1 or -1)
        local crate=Street.trace(t,a.x,base+12,a.x+dir*math.min(M.reach,math.abs(dx)),base+12)
        local sameLane=math.abs((p.alt or 0)-base)<=52
        local clearShot=not exit and sameLane and math.abs(dx)<=M.waveReach-12
            and not Street.trace(t,a.x,base+5,p.x,(p.alt or 0)+5)
        a.dir=dir
        if math.abs(a.terrainVy or 0)<1 and (crate or clearShot) then phase(a,"windup")
        else
            local step=exit and 85*dt or math.min(math.abs(dx),51*dt)
            a.state="walk";a.x=a.x+dir*step;a.step=a.step+step/52
        end
    end
end
local cels=require("Game.endless-enemy-cels")
local timings={windup=M.windup,slam=M.impact,recover=M.recovery}
function M.draw(a)
    cels.draw(a,cels.hammer,timings)
end
function M.drawWave(q,line)
    local x,y,d=q.x,91+q.y,q.dir
    line(x-13*d,y,x-4*d,y+5,2.6,0xff734b34)
    line(x-4*d,y+5,x,y+17,2.3,0xffc89c69)
    line(x,y+17,x+4*d,y+2,1.4,0xfff1cc89)
    line(x-11*d,y+12,x-15*d,y+16,1.7,0xffaa8057)
end
return M
