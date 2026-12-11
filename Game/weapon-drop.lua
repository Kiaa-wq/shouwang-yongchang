local D = Dora
local Drop = {}
local ranges = {[1]=56,[3]=69,[4]=66,[6]=44}

local function ease(t)
    t=math.min(1,math.max(0,t))
    return t*t*(3-2*t)
end

local function bottom(sprite, angle)
    local r=math.rad(-angle)
    local x0=-sprite.anchor.x*sprite.width*sprite.scaleX
    local x1=(1-sprite.anchor.x)*sprite.width*sprite.scaleX
    local y0=-sprite.anchor.y*sprite.height*sprite.scaleY
    local y1=(1-sprite.anchor.y)*sprite.height*sprite.scaleY
    return math.min(x0*math.sin(r),x1*math.sin(r))+math.min(y0*math.cos(r),y1*math.cos(r))
end

-- Display sizes are in scene units. Each sprite keeps its source aspect ratio.
local models={
    [1]={"bow",82,.50,.5}, [3]={"spear",157,.38,.76},
    [4]={"dao",87,.16,.5}, [6]={"handgonne",76,.32,.5}
}
function Drop.load(root)
    local sprites={}
    for id,info in pairs(models) do
        local prop=assert(D.Sprite("Game/assets/images/equipment/dropped/"..info[1]..".png"))
        prop.anchor=D.Vec2(info[3],info[4])
        prop.visible=false
        prop:addTo(root)
        sprites[id]=prop
    end
    return sprites
end

function Drop.apply(actor, sprite, floor, model)
    if actor.state~="down" then
        actor.heldPose={x=sprite.x,y=sprite.y,angle=sprite.angle,weapon=actor.w,
            sx=sprite.scaleX,sy=sprite.scaleY}
        return false
    end
    if not model or actor.fallTime<.13 then return false end
    if not actor.dropped then
        local grip=actor.heldPose
        if not grip or grip.weapon~=actor.w then
            grip={x=sprite.x,y=sprite.y,angle=sprite.angle,sx=sprite.scaleX,sy=sprite.scaleY}
        end
        actor.dropped={x=grip.x,y=grip.y,angle=grip.angle,time=actor.fallTime,
            sx=grip.sx,sy=grip.sy,floor=floor,dir=actor.dir}
    end
    local drop=actor.dropped
    local elapsed=math.max(0,actor.fallTime-drop.time)
    local travel=math.min(1,elapsed/.52)
    local flat=actor.w==1 and 90*drop.dir or 0
    local arc=(drop.angle-flat+180)%360-180
    local angle=flat+arc*(1-ease(elapsed/.42))
    local x=drop.x+drop.dir*(ranges[actor.w] or 52)*(1-(1-travel)^2)
    local scale=models[actor.w][2]/math.max(model.width,model.height)
    model.scaleX,model.scaleY,model.angle=scale*drop.dir,scale,angle
    local ground=drop.floor+.5-bottom(model,angle)
    local y=math.max(ground,drop.y+30*elapsed-370*elapsed^2)
    model.position=D.Vec2(x,y)
    return true
end

return Drop
