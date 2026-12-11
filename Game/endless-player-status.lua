local D,V,C=Dora,Dora.Vec2,Dora.Color
local UI=require("Game.endless-card-view")
local stamina=require("Game.stamina")
local armorDuration=require("Game.player-poise").duration
local path="Game/assets/images/ui/endless/player-status/"

return function(root)
    local function image(file,x,y,w,h)
        local sprite=assert(D.Sprite(file),file)
        sprite.position=V(x,y);sprite.scaleX=w/sprite.width;sprite.scaleY=h/sprite.height
        sprite:addTo(root);return sprite
    end
    local function text(x,y,size,font,color,align,value)
        local n=UI.label(root,font,size,x,y,color)
        n.anchor=V(align,.5);n.text=value or "";return n
    end
    image(path.."ink-wash.png",132,504,250,65.43)
    local cx,cy=42.2,504.5
    local mask=D.DrawNode();mask:drawDot(V(0,0),20.8,C(0xffffffff))
    local portrait=D.ClipNode(mask);portrait.position=V(cx,cy);portrait:addTo(root)
    local face=assert(D.Sprite("Game/assets/images/characters/chen/portrait.png"))
    face.scaleX=46/face.width;face.scaleY=face.scaleX;face.position=V(0,-1.2);face:addTo(portrait)
    text(73,519.5,16,UI.font.title,0x302f2a,0,"陈石头")
    local coin=D.DrawNode();coin:addTo(root)
    coin:drawDot(V(171,519.7),4.2,C(0xff77573a))
    coin:drawDot(V(171,519.9),3.45,C(0xffb08c52))
    coin:drawPolygon({V(170,519),V(172,519),V(172,521),V(170,521)},C(0xff534a36))
    local cash=text(219,519.8,11,UI.font.body,0x443c2e,1)
    text(222,519.8,9,UI.font.body,0x645643,0,"文")
    local function brush(file,x,y,w,h)
        local n=image(path..file,x,y,w,h);n.anchor=V(0,.5)
        return n
    end
    local function track(file,x,y,w,h)
        local n=brush(file,x,y,w,h);n.color3=D.Color3(0x38352c);n.opacity=.22
    end
    local function fill(n,w,ratio)
        n.visible=ratio>0
        if n.visible then n.scaleX=w*ratio/n.width end
    end
    local hpX,hpWidth=94,81
    text(72,503,10,UI.font.body,0x703d32,0,"气血")
    track("cinnabar.png",hpX,502.9,hpWidth,12.5)
    local lag=brush("cinnabar.png",hpX,502.9,hpWidth,12.5);lag.opacity=.38
    local blood=brush("cinnabar.png",hpX,502.9,hpWidth,12.5)
    local hp=text(230,503,10,UI.font.body,0x462f2c,1)
    text(72,487.8,10,UI.font.body,0x364b46,0,"体力")
    local segments={}
    local cellWidth=20
    for i=1,4 do
        local x=hpX+(i-1)*21
        track("indigo.png",x,487.7,cellWidth,7.5)
        segments[i]=brush("indigo.png",x,487.7,cellWidth,7.5)
    end
    local breath=text(226,488,10,UI.font.body,0x364b46,1)
    local guard=D.DrawNode();guard:addTo(root)
    local armor=text(cx,483.5,10,UI.font.title,0x782e24,.5,"霸体");armor.visible=false
    local function rim(fraction,color)
        local count=math.ceil(30*fraction)
        local function point(t)
            local a=math.rad(209+121*t)
            return V(cx+22.3*math.cos(a),cy+22.3*math.sin(a))
        end
        local prev=point(0)
        for i=1,count do
            local p=point(fraction*i/count)
            guard:drawSegment(prev,p,.95,C(color));prev=p
        end
    end
    local owner,health,trail,delay,lastHp,lastMax,lastCash,lastBreath,lastGuard,lastArmored
    lag:schedule(function(dt)
        if health and trail>health then
            if delay>0 then delay=delay-dt else
                trail=math.max(health,trail-dt*.9);fill(lag,hpWidth,trail)
            end
        end
        return false
    end)
    return function(p,coins)
        local value=math.max(0,math.min(1,p.hp/p.maxhp))
        if p~=owner or value~=health then
            if owner~=p or value>=health then trail=value;delay=0
            else trail=math.max(health,trail);delay=.16 end
            owner,health=p,value;fill(lag,hpWidth,trail);fill(blood,hpWidth,value)
        end
        local current,maximum=math.ceil(p.hp),math.ceil(p.maxhp)
        if current~=lastHp or maximum~=lastMax then
            lastHp,lastMax=current,maximum;hp.text=("%d / %d"):format(current,maximum)
            local scale=math.min(.5,52/math.max(1,hp.width))
            hp.scaleX,hp.scaleY=scale,scale
        end
        if lastCash~=coins then
            lastCash=coins;cash.text=tostring(coins)
            local scale=math.min(.5,42/math.max(1,cash.width))
            cash.scaleX,cash.scaleY=scale,scale
        end
        local energy=p.stamina or stamina.max
        if energy~=lastBreath then
            lastBreath=energy;breath.text=tostring(math.ceil(energy))
            for i,n in ipairs(segments) do fill(n,cellWidth,math.max(0,math.min(1,energy/stamina.cost-i+1))) end
        end
        local armored=p.armorLeft~=nil
        local amount=armored and p.armorLeft/armorDuration or (p.poise or 0)/100
        local step=math.floor(math.min(1,math.max(0,amount))*100+.5)
        if step~=lastGuard or armored~=lastArmored then
            lastGuard,lastArmored=step,armored;guard:clear();armor.visible=armored
            rim(1,0xff4b473e)
            rim(step/100,armored and 0xffd9b373 or 0xffb4aa86)
        end
    end
end
