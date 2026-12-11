local D,V=Dora,Dora.Vec2
return function(layer,state)
    local root=D.Node();root:addTo(layer)
    local ink=D.DrawNode();ink:addTo(root)
    local function part(name,w,h)
        local n=assert(D.Sprite("Game/assets/images/story/scale-"..name..".png"))
        n:addTo(root);n.scaleX=w/n.width;n.scaleY=h/n.height
        return n
    end
    local beam,pan,weight=part("beam",68,4),part("pan",33,8),part("weight",7,10)
    local function rope(x,y,xx,yy,r,color)
        ink:drawSegment(V(x,y),V(xx,yy),r,D.Color(color))
    end
    return function(load,dt)
        local left=math.min(dt or 0,.1)
        while left>0 do
            local h=math.min(left,1/120)
            state.v=state.v+((load-state.x)*85-state.v*10)*h
            state.x=state.x+h*state.v;left=left-h
        end
        local angle=-.06+.29*state.x
        local c,s=math.cos(angle),math.sin(angle)
        local x,y=347,276
        local ax,ay=x-21*c,y-21*s
        local wx,wy=x+32*c,y+32*s
        local px,py=ax+state.v*.6,ay-60
        ink:clear()
        rope(x,415,x,y,1.1,0xff59402b)
        rope(ax,ay,px-14,py,.7,0xff63492f)
        rope(ax,ay,px+14,py,.7,0xff63492f)
        rope(ax,ay,px,py,.55,0xff96733e)
        rope(wx,wy,wx,wy-10,.7,0xff493926)
        beam.position=V(x+7*c,y+7*s);beam.angle=-math.deg(angle)
        weight.position=V(wx,wy-14);pan.position=V(px,py-2)
        return px,py
    end
end
