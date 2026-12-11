local D = Dora
local path = "Game/assets/images/characters/chen/dadao/run-cut-fx/"
local tracks = {{"trail",0,11},{"blades",4,13},{"ground",0,15},{"burst",11,15}}
return function(second)
    local folder = second and "Game/assets/images/characters/chen/dadao/run-two-fx/" or path
    local sequence = tracks
    if second then
        sequence = {table.unpack(tracks)}
        sequence[#sequence+1] = {"accent",0,15}
    end
    local active, layers, ghosts, lastX = false, {}, {}, nil
    return function(body, cel, clock, contact)
        if cel == nil then
            if active then
                for _,s in pairs(layers) do s:removeFromParent() end
                for _,g in ipairs(ghosts) do g.sprite:removeFromParent() end
                layers, ghosts, lastX, active = {}, {}, nil, false
            end
            return
        end
        active=true
        for i,track in ipairs(sequence) do
            local s=layers[i]
            if cel>=track[2] and cel<=track[3] then
                if not s then
                    s=assert(D.Sprite(folder..track[1]..".png"))
                    s.anchor=D.Vec2(190/456,35/246)
                    s:addTo(body.parent)
                    s.order=body.order-8+i
                    layers[i]=s
                end
                s.textureRect=D.Rect(cel%4*456,cel//4*246,456,246)
                s.size=D.Size(456,246)
                s.scaleX,s.scaleY=body.scaleX*1.6,body.scaleY*1.6
                s.position=body.position
                s.visible=true
                if contact and (track[1]=="blades" or track[1]=="burst") then
                    contact((second and "run-two-fx/" or "run-cut-fx/")..track[1],cel,s)
                end
            elseif s then s.visible=false end
        end
        for i=#ghosts,1,-1 do
            local g=ghosts[i]
            local age=(clock-g.time)/.16
            if age>=1 then
                g.sprite:removeFromParent()
                table.remove(ghosts,i)
            else
                g.sprite.visible=(body.x-g.x)*body.scaleX>1
                g.sprite.opacity=.44*(1-age)
            end
        end
        if cel<=9 and #ghosts<3 and (not lastX or math.abs(body.x-lastX)>=3) then
            local s=assert(D.Sprite(folder.."echo.png"))
            s.textureRect=body.textureRect
            s.size=body.size
            s.anchor=body.anchor
            s.scaleX,s.scaleY=body.scaleX,body.scaleY
            s.position=body.position
            s:addTo(body.parent)
            s.order=body.order-1
            s.visible=false
            ghosts[#ghosts+1]={sprite=s,time=clock,x=body.x}
            lastX=body.x
        end
    end
end
