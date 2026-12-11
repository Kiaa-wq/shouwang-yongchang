local I = {}

I.data = {
    chimu = {name="赤目", draw="cross", drawSound="dao-sweep", duration=3},
}

local function limit(t)
    return math.max(0,math.min(1,t))
end

local function ease(t)
    t=limit(t)
    return t*t*(3-2*t)
end

function I.start(key,actor)
    local scene={spec=assert(I.data[key],key),actor=actor,time=0}
    actor.intro=scene
    return scene
end

function I.cancel(scene)
    if scene and scene.actor.intro==scene then scene.actor.intro=nil end
end

function I.advance(scene,dt,sound)
    if not scene then return end
    local spec=scene.spec
    if scene.actor.hp<=0 or scene.actor.execTime then I.cancel(scene);return end
    local previous=scene.time/spec.duration
    scene.time=scene.time+dt
    local t=scene.time/spec.duration
    if spec.music and previous==0 and t>0 then sound(spec.music) end
    if spec.drawSound and previous<.28 and t>=.28 then sound(spec.drawSound) end
    if t>=1-1e-8 then I.cancel(scene);return end
    return scene
end

function I.view(scene)
    if not scene then return end
    local t=scene.time/scene.spec.duration
    local out=1-ease((t-.8)/.2)
    return {
        focus=ease(t/.2)*out,
        bars=ease(t/.13)*out,
        title=ease((t-.2)/.2)*out,
        draw=limit((t-.2)/.2),
    }
end

function I.renderer(parent)
    local D,V,C=Dora,Dora.Vec2,Dora.Color
    local layer=D.Node();layer:addTo(parent);layer.order=96
    local ink=D.DrawNode();ink:addTo(layer)
    local pose=assert(D.Sprite("Game/assets/images/characters/raider/boss-intro.png"))
    pose.anchor=V(.5,24/256);pose:addTo(parent,4);pose.visible=false
    local shadow=assert(D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",62));shadow:addTo(layer)
    local title=assert(D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",62));title:addTo(layer)
    shadow.color3=D.Color3(0x231306);title.color3=D.Color3(0xf7d69a)
    local function band(y,height)
        ink:drawPolygon({V(0,y),V(960,y),V(960,y+height),V(0,y+height)},C(0xff12100e))
    end
    return function(scene,view,zoom,left,bottom)
        pose.visible=scene~=nil
        if scene then
            local frame=0
            for i,t in ipairs({.13,.27,.52,.72,.9}) do if view.draw>=t then frame=i end end
            pose.textureRect=D.Rect(frame*400,0,400,256);pose.size=D.Size(400,256)
            pose.position=V(scene.actor.x,90);pose.scaleX=.5*scene.actor.dir;pose.scaleY=.5
        end
        layer.visible=view~=nil and view.bars>.002
        if not layer.visible then return end
        layer.scaleX,layer.scaleY=1/zoom,1/zoom
        layer.position=V(left,bottom)
        ink:clear()
        local height=68*view.bars
        band(0,height);band(540-height,height)
        local boss=scene.actor
        local actorX=(boss.x-left)*zoom
        local x=math.max(164,math.min(796,actorX))
        title.text=scene.spec.name;shadow.text=title.text
        local y=402-8*(1-view.title)
        title.position=V(x,y);shadow.position=V(x+2,y-2)
        title.opacity=view.title;shadow.opacity=.9*view.title
        if view.title>.015 then
            local half=66+38*view.title
            local alpha=math.floor(210*view.title)*0x1000000
            ink:drawSegment(V(x-half,y-38),V(x+half,y-38),.7,C(alpha+0xc49b60))
        end
        -- The cross draw's last low cut exposes the point in cell 9 just before the blades rise.
        local glint=1-math.abs(view.draw-.81)/.088
        if scene.spec.draw=="cross" and glint>.02 and boss.state~="hurt" then
            local tipX=actorX+43*boss.dir*zoom
            local tipY=(129.5-bottom)*zoom
            local size=6+11*glint
            local alpha=math.floor(236*glint)*0x1000000
            ink:drawSegment(V(tipX-size,tipY-3),V(tipX+size,tipY+3),.9,C(alpha+0xffedc2))
            ink:drawSegment(V(tipX+2,tipY-size*.6),V(tipX-2,tipY+size*.6),.65,C(alpha+0xffd083))
            ink:drawDot(V(tipX,tipY),1.8,C(alpha+0xfff6d9))
        end
    end
end

return I
