local B={liveLimit=18,shadowTargets=6,formationPeriod=3}
local art="Game/assets/images/ui/endless/upgrade_cards/illustrations/"
local rules={
    ["spear_shadows.1"]={image="dragonspear",trigger="thrust",coefficient=.35,limit=2,offsets={-14,14}},
    ["spear_shadows.2"]={image="five-spear-shadows",trigger="thrust",coefficient=.35,limit=4,offsets={-14,14,-30,30}},
    ["spear_shadows.3"]={image="returning-spears",trigger="thrust",coefficient=.35,limit=5,offsets={-14,14,-30,30},
        formation={period=B.formationPeriod,offsets={-14,14,-30,30,-7,7,-46,46}}},
    ["spear_giant.1"]={image="spearcraft",trigger="thrust",coefficient=1,limit=1,scale=1.25},
    ["blade_giant.1"]={image="cleave",trigger="slash",coefficient=1,limit=1,scale=1.25},
    ["blade_arc.1"]={image="breakarmy",trigger="slash",coefficient=.35,limit=1,speed=395,range=220},
    ["bow_volley.1"]={image="twinbow",trigger="release",coefficient=.35,limit=2,angle=7},
    ["gun_spread.1"]={image="burstgun",trigger="release",coefficient=.35,limit=2,angle=10},
}
local weapons={[3]={"spear_giant.1","spear_shadows.1"},[4]={"blade_giant.1","blade_arc.1"},
    [1]={false,"bow_volley.1"},[6]={false,"gun_spread.1"}}
function B.register(martial)
    for id,r in pairs(rules) do
        r.art=art..r.image..".png"
        r.apply=function(g) g.martialWeapon=nil end
        martial.register(id,r)
    end
end
-- One immutable loadout and attack number from windup through the last projectile.
function B.event(run,a)
    if a.state~="light" or a.afterFlipShot or not a.hit then return end
    local pair=weapons[a.w]
    if not pair then return end
    local g=run.growth
    if not g.martialWeapon or g.martialWeapon.learned~=g.martial.learned or g.martialWeapon.claimed~=g.martial.claimed then
        local state={learned=g.martial.learned,claimed=g.martial.claimed}
        for w,ids in pairs(weapons) do
            local giant=ids[1] and state.learned[ids[1]]
            local extra=state.learned[ids[2]] and ids[2]
            if w==3 and state.learned["spear_shadows.3"] then extra="spear_shadows.3"
            elseif w==3 and state.learned["spear_shadows.2"] then extra="spear_shadows.2" end
            if giant or extra then state[w]={scale=giant and rules[ids[1]].scale or 1,extra=extra} end
        end
        g.martialWeapon=state
    end
    local spec=g.martialWeapon[a.w]
    if not spec then return end
    if not a.hit.martial then
        run.stats.attackSerial=(run.stats.attackSerial or 0)+1
        a.hit.martial={id=run.stats.attackSerial,w=a.w,scale=spec.scale,extra=spec.extra}
    end
    return a.hit.martial
end
-- Count only the first live contact window. Cancelled windups and weapon switches do not charge the next array.
function B.beginShadows(run,e)
    if not e or e.offsets then return end
    local rule=rules[e.extra]
    if not rule or not rule.offsets then return end
    e.offsets=rule.offsets
    if rule.formation then
        local n=(run.stats.spearFormationStep or 0)+1
        e.formation=n>=rule.formation.period
        run.stats.spearFormationStep=e.formation and 0 or n
        if e.formation then e.offsets=rule.formation.offsets end
    end
    e.hits={};e.perTarget={};e.limit=rule.limit
    for i=1,#e.offsets do e.hits[i]={count=0} end
end
function B.extend(e,x,y,tx,ty)
    if not e or e.scale==1 then return x,y,tx,ty end
    local factor=e.scale-1
    if e.w==3 and math.abs(tx-x)>1 then
        local distance=(tx-8)*factor
        return x,y,tx+distance,ty+distance*(ty-y)/(tx-x)
    end
    return x,y,tx+(tx-x)*factor,ty+(ty-y)*factor
end
-- Short steel afterimages share the collision segment, including its height and orientation.
function B.ink(ink,a,e,field,x,y,tx,ty)
    local D,V=Dora,Dora.Vec2
    if e.offsets then
        e.visualTime=a.t
        e.visualLanes=e.visualLanes or {}
        for i=#e.visualLanes,1,-1 do e.visualLanes[i]=nil end
    end
    local function edge(offset,width,tint)
        local ax,ay,bx,by=a.x+a.dir*x,90+y+offset,a.x+a.dir*tx,90+ty+offset
        if field.terrain then
            local t=field.terrain
            local startY=(a.alt or 0)+52+offset
            if field.street.trace(t,a.x,startY,ax,ay-90) or field.street.earthHit(t.map,a.x,startY,ax,ay-90) then return end
            local _,cargo=field.street.trace(t,ax,ay-90,bx,by-90)
            local road=field.street.earthHit(t.map,ax,ay-90,bx,by-90)
            local stop=cargo
            if road and (not stop or math.abs(road-ax)<math.abs(stop-ax)) then stop=road end
            if stop then
                if math.abs(bx-ax)<.001 then return end
                by=ay+(by-ay)*(stop-ax)/(bx-ax);bx=stop
            end
        end
        local dx,dy=bx-ax,by-ay
        local len=math.max(.01,math.sqrt(dx*dx+dy*dy))
        local nx,ny=-dy/len*width,dx/len*width
        if offset~=0 then
            e.visualLanes[#e.visualLanes+1]={ax=ax,bx=bx,offset=offset}
            -- Lacquer shaft, tied tassel and a bright steel point read as a spear at combat zoom.
            local neck=V(ax+dx*.69,ay+dy*.69)
            ink:drawSegment(V(ax,ay),neck,1.15,D.Color(0xb2745439))
            ink:drawSegment(neck,V(ax+dx*.60+nx*1.2,ay+dy*.60+ny*1.2),1.2,D.Color(0xe1aa4837))
            ink:drawPolygon({neck,V(ax+dx*.79+nx,ay+dy*.79+ny),V(bx,by),
                V(ax+dx*.79-nx,ay+dy*.79-ny)},D.Color(tint))
        else
            ink:drawPolygon({V(ax,ay),V(ax+dx*.68+nx,ay+dy*.68+ny),V(bx,by),
                V(ax+dx*.72-nx,ay+dy*.72-ny)},D.Color(tint))
        end
        ink:drawSegment(V(ax+.47*dx,ay+.47*dy),V(bx,by),.7,D.Color(0xbbece0b5))
    end
    if e.scale>1 then edge(0,e.w==3 and 2.4 or 4.1,0xbb91b4a6) end
    if e.offsets then
        for i,offset in ipairs(e.offsets) do
            edge(offset,2.5,e.formation and i>4 and 0xf3e3b57d or 0xe5aacec5)
        end
    end
end
function B.coefficient(id) return rules[id].coefficient end
local function free(shots)
    local n=0
    for _,s in ipairs(shots) do if s.martialSource then n=n+1 end end
    return B.liveLimit-n
end
function B.fan(root,shots,main,e,artFile)
    if not e or not e.extra or e.fired then return end
    e.fired=true
    local r=rules[e.extra]
    if free(shots)<r.limit then return end
    for _,side in ipairs({-1,1}) do
        local s=assert(Dora.Sprite(artFile));s:addTo(root);s.anchor=main.sprite.anchor
        s.scaleX,s.scaleY=main.sprite.scaleX,main.sprite.scaleY
        local angle=math.rad(r.angle*side)
        shots[#shots+1]={sprite=s,w=e.w,dir=main.dir,power=main.power,v=main.v,vy=0,gravity=0,
            martialAngle=angle,martialSource=e.extra,martialEvent=e,awaitingPose=true}
    end
end
-- Crop the original running slash ink strip to the traveling blade's silhouette.
function B.waveFrame(sprite,age)
    local frame=3+math.floor(age*22)%5
    sprite.textureRect=Dora.Rect(frame%4*456+11,frame//4*246+54,201,191)
    sprite.size=Dora.Size(201,191)
end
function B.wave(root,shots,a,e,x,y)
    if e.fired then return end
    e.fired=true
    if free(shots)<1 then return end
    local r=rules[e.extra]
    local s=assert(Dora.Sprite("Game/assets/images/characters/chen/dadao/run-cut-fx/trail.png"))
    s:addTo(root,5);s.tag="martial-blade-trail"
    s.scaleX,s.scaleY=32/201,34/191*a.dir
    B.waveFrame(s,0)
    shots[#shots+1]={sprite=s,w=4,x=a.x+a.dir*x,y=90+y,origin=a.x,v=a.dir*r.speed,vy=0,
        gravity=0,power=4,dir=a.dir,limitX=a.x+a.dir*(x+r.range),martialSource=e.extra,martialEvent=e}
end
return B
