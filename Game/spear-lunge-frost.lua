-- Camera-relative rendering is handled by the same world parent as the fighter.
-- Poses and combat events supply two independent clocks: a miss never starts an impact.
local D=Dora
local art="Game/assets/images/characters/chen/spear/ice-dragon/packed/"
local cfg=require("Game.ice-dragon-style")
local layout=require("Game.ice-dragon-layout")
local pose=require("Game.ice-dragon-pose")
local densities={low="flakes-low",normal="flakes",high="flakes-high"}

local function makeSlot(parent,layer)
    local file=layer.file=="flakes" and densities[cfg.particleDensity] or layer.file
    local bounds=assert(layout[file],file)
    local w,h,px,py=table.unpack(bounds)
    local sp=assert(D.Sprite(art..file..".png"),file)
    sp.anchor=D.Vec2(px/w,py/h)
    sp.tag="ice-dragon-"..layer.file
    sp.color3=D.Color3(
        (math.floor((layer.tint>>16 & 255)*layer.brightness)<<16) |
        (math.floor((layer.tint>>8 & 255)*layer.brightness)<<8) |
        math.floor((layer.tint & 255)*layer.brightness))
    sp.visible=false
    sp:addTo(parent)
    local rects={}
    for i=0,7 do rects[i]=D.Rect(i%4*w,i//4*h,w,h) end
    return {sp=sp,rects=rects,size=D.Size(w,h)}
end

local function display(slot,index,x,y,sx,sy,order,opacity,angle)
    local sp=slot.sp
    sp.visible=opacity>.003
    if not sp.visible then return end
    if slot.index~=index then
        sp.textureRect=slot.rects[index]
        sp.size=slot.size
        slot.index=index
    end
    sp.x,sp.y=x,y
    sp.scaleX,sp.scaleY=sx,sy
    sp.order=order
    sp.opacity=math.min(1,opacity)
    sp.angle=angle or 0
end

return function(world)
    local poses,bursts={},{}
    local lastEvent,lastClock,lastActor,lastX,lastDir,lastScale
    local travel=0
    local wasActive=false
    local nextBurst=0
    return function(body,cel,actor,clock)
        if actor~=lastActor or (lastClock and clock<lastClock) then
            lastEvent,lastX,lastDir=nil,nil,nil
            for _,slot in ipairs(bursts) do slot.start=nil;slot.sp.visible=false end
        end
        local dt=lastClock and math.max(0,clock-lastClock) or 0
        lastActor,lastClock=actor,clock
        if cel~=nil then
            local phase=math.max(0,math.min(1,actor.t/actor.move.time))
            local dir=actor.dir
            -- Stretch only the detached wake. Keep the lance and dragon anchored to the weapon.
            if wasActive and lastX and lastDir==dir and dt>.00001 then
                local speed=math.max(0,(actor.x-lastX)*dir/dt)
                travel=travel+(math.min(1,speed/720)-travel)*math.min(1,dt*22)
            elseif not wasActive or dir~=lastDir then travel=0 end
            lastX,lastDir,lastScale=actor.x,dir,body.scaleY
            for i,layer in ipairs(cfg.layers) do
                local pool=poses[i]
                if not pool then
                    pool={makeSlot(body.parent,layer)}
                    if layer.smooth then pool[2]=makeSlot(body.parent,layer) end
                    poses[i]=pool
                end
                local index,blend,alpha=pose.frame(layer,phase)
                if index then
                    local ox,oy=pose.offset(layer,cel,index)
                    local x=body.x+body.scaleX*ox
                    local y=body.y+body.scaleY*oy
                    local sx,sy=body.scaleX*layer.scale,body.scaleY*layer.scale
                    if layer.file=="trail" then
                        sx=sx*(.83+.24*travel)
                        alpha=alpha*(.70+.30*travel)
                    end
                    if pool[2] and index>0 and blend<1 then
                        display(pool[2],index-1,x,y,sx,sy,body.order+layer.order,alpha*(1-blend),layer.angle*dir)
                        alpha=alpha*blend
                    elseif pool[2] then pool[2].sp.visible=false end
                    display(pool[1],index,x,y,sx,sy,body.order+layer.order,alpha,layer.angle*dir)
                else
                    for _,slot in ipairs(pool) do slot.sp.visible=false end
                end
            end
        elseif wasActive then
            for _,pool in ipairs(poses) do
                for _,slot in ipairs(pool) do slot.sp.visible=false end
            end
            travel=0
        end
        wasActive=cel~=nil

        local hit=actor.iceDragonHit
        local layer=cfg.impact
        if hit~=lastEvent then
            local event,spawned=hit,0
            while event and event~=lastEvent and spawned<cfg.maxImpacts do
                if clock>=event.time and clock-event.time<layer.duration then
                    spawned=spawned+1
                    nextBurst=nextBurst%cfg.maxImpacts+1
                    local slot=bursts[nextBurst] or makeSlot(world,layer)
                    bursts[nextBurst]=slot
                    slot.start,slot.x,slot.y=event.time,event.x,event.y
                    slot.scale,slot.dir=lastScale or body.scaleY,event.dir
                    slot.cinematic=event.cinematic
                end
                event=event.previous
            end
            lastEvent=hit
        end
        for _,slot in ipairs(bursts) do
            if slot.start then
                local age=clock-slot.start
                local order=layer.order
                if slot.cinematic then
                    -- The final-kill cut-in pauses combat time and covers the world.
                    age=slot.cinematic.node and age+slot.cinematic.time or layer.duration
                    if slot.cinematic.node then order=slot.cinematic.node.order+1 end
                end
                local t=age/layer.duration
                if t<0 or t>=1 then
                    slot.start,slot.cinematic=nil,nil
                    slot.sp.visible=false
                else
                    local index=math.min(7,math.floor(t*8*layer.speed))
                    local s=slot.scale*layer.scale
                    display(slot,index,slot.x+layer.x*s*slot.dir,slot.y+layer.y*s,
                        s*slot.dir,s,order,layer.opacity,layer.angle*slot.dir)
                end
            end
        end
    end
end
