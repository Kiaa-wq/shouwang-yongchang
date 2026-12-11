local D=Dora
local layers={"ghost","edge","star","shards"}
local clips={["平刺"]="flat",["反击刺"]="counter",["上刺"]="up",["下刺"]="down",["绕身横扫"]="sweep"}
return function()
    local sprites={}
    local active
    return function(actor,body,index,contact)
        local key=actor.w==3 and actor.move and clips[actor.move.name]
        if active~=key then
            for _,sprite in ipairs(sprites) do sprite:removeFromParent() end
            sprites={}
            active=key
            if key then
                for i,layer in ipairs(layers) do
                    local s=assert(D.Sprite("Game/assets/images/characters/chen/spear/cold-edge/"..key.."-"..layer..".png"))
                    s.anchor=D.Vec2(360/960,55/420)
                    s:addTo(body.parent)
                    s.order=body.order+(i==1 and -1 or i)
                    sprites[i]=s
                end
            end
        end
        for _,s in ipairs(sprites) do
            s.textureRect=D.Rect(index%4*960,index//4*420,960,420)
            s.size=D.Size(960,420)
            s.scaleX,s.scaleY=body.scaleX,body.scaleY
            s.position=body.position
        end
        if key and contact then contact(key,index,sprites[2]) end
        return sprites[2]
    end
end
