local D,V=Dora,Dora.Vec2

-- Left, upper right, lower right. Coordinates are relative to the 960 x 540 canvas.
local function panels(page,first,count)
    if page==31 and first==1 then
        return {
            {V(28,150),V(570,150),V(570,516),V(28,516)},
            {V(582,316),V(932,316),V(932,516),V(582,516)},
            {V(582,150),V(932,150),V(932,305),V(582,305)},
        }
    elseif page==31 then
        return {
            {V(28,250),V(345,250),V(345,516),V(28,516)},
            {V(355,250),V(932,250),V(932,516),V(355,516)},
            {V(92,142),V(932,142),V(932,239),V(120,239)},
        }
    end
    local split,foot,middle=352,309,249
    return {
        {V(20,136),V(foot,136),V(split,524),V(20,524)},
        {V(count==2 and foot+10 or (split+foot)/2+10,count==2 and 136 or middle+5),
         V(940,count==2 and 136 or middle+5),V(940,524),V(split+10,524)},
        {V(foot+10,136),V(940,136),V(940,middle-5),V((split+foot)/2+10,middle-5)},
    }
end

local focus={
    ["ferry-event-2"]={.59,.48},["ferry-event-3"]={.52,.37},
    ["ferry-detail-3"]={.50,.55},["ferry-event-1"]={.33,.50},["ferry-event-4"]={.60,.52},
    ["ferry-event-5"]={.43,.52},["ferry-event-6"]={.53,.55},
    ["ferry-motion-1-3"]={.72,.50},["ferry-detail-6"]={.55,.54},
}

return function(layer,page,lines,line)
    local paper=D.DrawNode()
    paper:addTo(layer)
    paper:drawPolygon({V(0,0),V(960,0),V(960,540),V(0,540)},D.Color(page==31 and 0xffd9cdb6 or 0xff212a30))
    local first=line-(line-1)%3
    local slots=panels(page,first,math.min(3,#lines-first+1))
    local newest
    for i=first,line do
        local points=slots[i-first+1]
        local mask=D.DrawNode()
        mask:drawPolygon(points,D.Color(0xffffffff))
        local clip=D.ClipNode(mask)
        clip:addTo(layer)
        local art=lines[i].art
        local image=assert(D.Sprite("Game/assets/images/story/"..art..".jpg"),art)
        local left=math.min(points[1].x,points[4].x)
        local right=math.max(points[2].x,points[3].x)
        local bottom,top=points[1].y,points[3].y
        local w,h=right-left,top-bottom
        local scale=math.max(w/image.width,h/image.height)
        local anchor=focus[art] or {.5,.5}
        image.scaleX,image.scaleY=scale,scale
        image.position=V(left+w/2+(image.width*scale-w)*(.5-anchor[1]),bottom+h/2+(image.height*scale-h)*(anchor[2]-.5))
        image:addTo(clip)
        newest=image
    end
    return function(t) newest.opacity=math.min(1,t/.22) end
end
