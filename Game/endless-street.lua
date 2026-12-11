local Tavern=require("Game.endless-tavern")
local Alley=require("Game.endless-blade-alley")
local Shops=require("Game.endless-weapon-shops")
local T={maps={weapon_shops=Shops,tavern_end_v2=Tavern.map,blade_alley=Alley,blade_court=require("Game.endless-blade-court")}}
Tavern.map.route=Tavern.route
Tavern.map.roofCamera=true
local scene="Game/assets/images/scenes/"
local textures={table="Game/assets/images/story/warehouse-table.png",cargo=scene.."qingshi/cargo.png",eaves=scene.."qingshi/eaves.png"}
local function piece(kind,x,y,w,h,art,edgeRise)
    return {kind=kind,x=x,y=y,w=w,h=h,art=art,edgeRise=edgeRise}
end
local function layout(id,name,terrain,art,start,pieces)
    T.maps[id]={id=id,name=name,terrain=terrain,art=scene..art,arena=2,start=start,
        bounds={18,1710},camera={0,768},approach=305,bossApproach=380,pieces=pieces,
        preview=scene.."qingshi/"..id..".png"}
end
-- Surface coordinates are traced on the 1728-wide scene. Heights are above the low court.
layout("street_battle","长街会战","双坡沉庭 · 会馆二楼长廊","qingshi/guild-terraces.jpg",864,{
    piece("gallery",620,241,565,0),
    piece("cargo",948,0,98,45),
    piece("steps",365,249,213,0),
    piece("landing",578,133,80,0),
    piece("belfry",406,273,144,0)
})
local square=T.maps.street_battle
square.gallery=square.pieces[1]
square.stairs,square.landing=square.pieces[3],square.pieces[4]
square.pieces[3].rise=-116
square.road={{0,134},{309,134},{607,0},{1118,0},{1440,121},{1728,121}}
local bridge=square.pieces[5]
local bridgeSurfaces={bridge,square.gallery,square.landing,square.stairs}
local function streetLevel(x,height)
    for _,b in ipairs(bridgeSurfaces) do
        if x>=b.x and x<=b.x+b.w then
            local top=b.y+(b.rise or 0)*(x-b.x)/b.w
            if math.abs(top-height)<.1 then return b end
        end
    end
end

-- The stone landing joins the stairs and the gallery. The bell pavilion is
-- reached from the stairs; the street beneath it has no direct jump to it.
function square.route(e,p,from)
    if not p.grounded then return end
    if e.bridgeTakeoff and (e.terrainVy or 0)~=0 then return e.bridgeTakeoff end
    local here=streetLevel(from or e.x,e.terrainHeight or 0)
    local goal=streetLevel(p.x,p.alt)
    if here==goal then
        if here==square.stairs and math.abs(p.alt-e.terrainHeight)>30 then return p.x end
        return
    end
    local landing=square.landing
    if not here then
        return goal==square.gallery and square.gallery.x+16 or landing.x+27,true,landing.y
    elseif here==square.gallery then
        if not goal and p.x>square.gallery.x+square.gallery.w/2 then
            return square.gallery.x+square.gallery.w+12
        end
        return square.gallery.x-14
    elseif here==bridge then
        return bridge.x+bridge.w+12
    elseif not goal then
        return p.x<square.stairs.x and square.stairs.x-12 or landing.x+landing.w+12
    elseif goal==bridge then
        return bridge.x+26,true,bridge.y
    elseif goal==square.gallery then
        return square.gallery.x+16,true,square.gallery.y
    end
    -- Stone stairs and their flat landing form a continuous walking surface.
    return p.x
end

function T.ground(map,x)
    if not map.road then return 0 end
    local points=map.road
    for i=2,#points do
        local a,b=points[i-1],points[i]
        if x<=b[1] then return a[2]+(b[2]-a[2])*math.max(0,(x-a[1])/(b[1]-a[1])) end
    end
    return points[#points][2]
end
layout("market_lane","闹市货巷","货箱掩体 · 中段木摊","market-panorama.jpg",690,{
    piece("table",330,0,160,60),
    piece("cargo",793,0,102,84),
    piece("table",925,0,171,67),
    piece("cargo",1160,0,92,73)
})
layout("market_lane_v2","闹市货巷","青布茶行 · 双层装卸货台","qingshi/tea-market.jpg",1600,{
    piece("ramp",42,0,527,0),
    piece("cargo",946,169,102,60,scene.."qingshi/guild-tea.png"),
    piece("deck",569,169,865,0),
    piece("cargo",1460,0,82,65,scene.."qingshi/guild-tea.png")
})
local market=T.maps.market_lane_v2
market.ramp,market.deck=market.pieces[1],market.pieces[3]
market.ramp.rise=market.deck.y
market.road={{0,0},{1728,0}}
layout("tavern_end","酒楼街尾","西侧双檐 · 东侧平地","market-panorama.jpg",790,{
    piece("eaves",275,133,210,40),
    piece("eaves",515,60,160,30),
    piece("cargo",188,0,100,75),
    piece("table",700,0,118,48)
})
local function sprite(parent,path,x,y,w,h)
    local s=assert(Dora.Sprite(path))
    s.anchor=Dora.Vec2(0,0);s.position=Dora.Vec2(x,y)
    s.scaleX,s.scaleY=w/s.width,h/s.height
    s:addTo(parent)
    return s
end
function T.mount(parent,map,damage,world)
    if map==Tavern.map then return Tavern.mount(parent,damage) end
    local node=Dora.Node();node:addTo(parent,1)
    if map.draw then map.draw(node)
    elseif map.deck then sprite(node,map.art,0,-21,1728,561)
    elseif map.road then sprite(node,map.art,0,0,1728,540)
    else
        local offset=map.id=="tavern_end" and -1140 or -620
        sprite(node,map.art,offset,0,3070,560)
    end
    local t={root=node,map=map,damage=damage,nodes={}}
    if map.gallery then
        -- Cut from the same painting so the handrail passes in front of actors on the gallery.
        t.rail=sprite(world,scene.."qingshi/guild-balustrade.png",615,324,585,52.5)
        t.rail.order=18
        t.cleared=sprite(node,scene.."qingshi/guild-cleared.png",924,71,166,89)
        for i in ipairs(map.pieces) do t.nodes[i]={visible=(damage[tostring(i)] or 0)<3} end
        t.cleared.visible=not t.nodes[2].visible
        return t
    end
    for i,b in ipairs(map.pieces) do
        if b.kind=="eaves" then
            sprite(node,textures.table,b.x+6,90,b.w-12,b.y+7)
        end
        -- The ramp and deck are painted in the panorama. Only breakable cargo needs a sprite.
        local prop={}
        if b.kind=="cargo" or not map.draw and b.kind~="ramp" and b.kind~="deck" then
            prop=sprite(node,b.art or textures[b.kind],b.x,90+b.y,b.w,b.h+(b.edgeRise or 0))
        end
        prop.visible=(damage[tostring(i)] or 0)<3
        t.nodes[i]=prop
    end
    return t
end
function T.floor(t,x,oldHeight,step,from)
    local h=T.ground(t.map,x)
    for i,b in ipairs(t.map.pieces) do
        local top=b.y+b.h+(b.rise or 0)*(x-b.x)/b.w
        local tolerance=b.rise and (step or 0) or 0
        if t.map.eastRamp and b.rise and from and (x-from)*b.rise<0 then tolerance=0 end
        if b==t.map.deck and (x<=b.x+(step or 0) or t.map.eastRamp and x>=b.x+b.w-(step or 0)) then tolerance=step or 0 end
        if t.nodes[i].visible and x>=b.x and x<=b.x+b.w and oldHeight>=top-.01-tolerance then h=math.max(h,top) end
    end
    return h
end
function T.block(t,x,to,height,pad)
    local distance,id,edge=math.huge
    for i,b in ipairs(t.map.pieces) do
        if b.kind=="cargo" and t.nodes[i].visible and height>=b.y-.01 and height<b.y+b.h-.01 then
            local l,r=b.x-pad,b.x+b.w+pad
            local entering=to>x and x<b.x+b.w/2 or to<x and x>b.x+b.w/2
            if (entering or x==to and pad==0) and math.min(x,to)<=r and math.max(x,to)>=l then
                local stop=to>=x and l or r
                local d=math.max(0,(stop-x)*(to>=x and 1 or -1))
                if d<distance then distance,id,edge=d,i,stop end
            end
        end
    end
    return id,edge
end
-- Clip the weapon edge or projectile segment against each crate, nearest first.
local function clip(origin,delta,lo,hi,t0,t1)
    if delta==0 then
        if origin<lo or origin>hi then return 1,0 end
        return t0,t1
    end
    local a,b=(lo-origin)/delta,(hi-origin)/delta
    return math.max(t0,math.min(a,b)),math.min(t1,math.max(a,b))
end
function T.trace(t,x,y,to,height)
    local nearest,id=math.huge
    for i,b in ipairs(t.map.pieces) do
        if b.kind=="cargo" and t.nodes[i].visible then
            local a,z=clip(x,to-x,b.x,b.x+b.w,0,1)
            a,z=clip(y,height-y,b.y,b.y+b.h,a,z)
            if a<=z and a<nearest then nearest,id=a,i end
        end
    end
    if id then return id,x+(to-x)*nearest end
end
-- Find the first crossing of the continuous street, including a ridge between frames.
function T.earthHit(map,x,y,to,height)
    if not map.road then return end
    local dx=to-x
    local near
    for i=2,#map.road do
        local a,b=map.road[i-1],map.road[i]
        local t0,t1=clip(x,dx,a[1],b[1],0,1)
        if t0<=t1 then
            local slope=(b[2]-a[2])/(b[1]-a[1])
            local gap=y-a[2]-(x-a[1])*slope
            local rate=height-y-dx*slope
            local hit
            if gap+rate*t0<0 then hit=t0
            elseif rate<0 and gap+rate*t1<=0 then hit=-gap/rate end
            if hit and (not near or hit<near) then near=hit end
        end
    end
    if near then return x+near*dx end
end
function T.hit(t,i,power)
    local key=tostring(i)
    t.damage[key]=math.min(3,(t.damage[key] or 0)+power)
    t.nodes[i].visible=t.damage[key]<3
    if t.cleared then t.cleared.visible=not t.nodes[i].visible end
end
function T.roofLedge(t,p)
    if not t or not p.grounded or p.hp<=0 then return end
    if t.map==Tavern.map then return Tavern.ledge(p) end
    if t.map==Alley or t.map.dropPlatforms then
        for _,b in ipairs(t.map.pieces) do
            if b.kind~="cargo" and p.x>=b.x and p.x<=b.x+b.w and math.abs(p.alt-b.y)<.02 then return b end
        end
    end
end
-- Route to the last surface the player actually stood on during a jump.
-- Combat targeting still uses the live player position and height.
function T.pursuitTarget(t,p)
    if p.grounded then
        local goal=t.pursuit or {grounded=true}
        goal.x,goal.alt=p.x,p.alt
        t.pursuit=goal
    end
    return t.pursuit or p
end

local function rampSurface(map,x)
    local deck=map.deck
    if x>=deck.x and x<=deck.x+deck.w then return deck.y end
    local ramp=x<deck.x and map.ramp or map.eastRamp
    if ramp and x>=ramp.x and x<=ramp.x+ramp.w then
        return ramp.y+ramp.rise*(x-ramp.x)/ramp.w
    end
end

local function deckDirection(map,e,p)
    if not p.grounded then return end
    local surface=rampSurface(map,e.x)
    local h=e.terrainHeight or 0
    local upstairs=surface and surface>0 and math.abs(h-surface)<.02
    local goal=rampSurface(map,p.x)
    local wantsUpper=goal and goal>0 and p.alt>=goal-.02
    local westToe=map.ramp.x
    local eastToe=map.eastRamp and map.eastRamp.x+map.eastRamp.w
    if wantsUpper and not upstairs then
        -- Commit past the toe. Turning while still underneath causes a two-frame loop.
        if e.x<=westToe then return 1 end
        if eastToe and e.x>=eastToe then return -1 end
        return eastToe and eastToe-e.x<e.x-westToe and 1 or -1
    elseif upstairs and not wantsUpper then
        local east=eastToe or map.deck.x+map.deck.w+4
        if e.x<map.deck.x then return -1 end
        if e.x>map.deck.x+map.deck.w then return 1 end
        return (e.x-westToe)+math.abs(p.x-westToe)<(east-e.x)+math.abs(p.x-east) and -1 or 1
    elseif upstairs and wantsUpper and math.abs(p.alt-h)>30 then
        return p.x>e.x and 1 or -1
    end
end

function T.exitToCourt(map,e,p)
    if map.route then
        local target=map.route(e,p)
        if target and math.abs(target-e.x)>5 then return target>e.x and 1 or -1 end
        return
    end
    if map.deck then return deckDirection(map,e,p) end
end

function T.settleFallen(t,e,dt)
    local base=math.max(e.terrainHeight or 0,e.leapHeight or 0)
    local floor=T.floor(t,e.x,base)
    local vy=math.min(0,e.terrainVy or 0)-1000*dt
    base=math.max(floor,base+vy*dt)
    e.terrainHeight,e.leapHeight,e.terrainVy=base,base,base==floor and 0 or vy
end

function T.enemy(t,e,from,p,dt)
    if e.hp<=0 then T.settleFallen(t,e,dt);return end
    local base,vy=e.terrainHeight or 0,e.terrainVy or 0
    if e.crossbowJump then
        if vy<=0 and math.abs(base-T.floor(t,from,base))<.02 then vy=425 end
        e.crossbowJump=nil
    end
    if t.map.route and (e.state=="walk" or e.state=="idle" or e.state=="attack") then
        local target,jump,landingY=t.map.route(e,p,from)
        if jump and math.abs(e.x-target)<12 and vy<=0 and math.abs(base-T.floor(t,from,base))<.02 then
            vy=landingY and math.sqrt(2000*(math.max(0,landingY-base)+18)) or 620
            if t.map==square then e.bridgeTakeoff=target end
        end
        if t.map==square and e.bridgeTakeoff and vy~=0 then
            -- Remain inside the overlap of the takeoff and landing surfaces.
            e.x=from+math.max(-65*dt,math.min(65*dt,e.bridgeTakeoff-from))
        end
    end
    local id,edge=T.block(t,from,e.x,base,7)
    if id then e.x=edge+(e.x>=from and -.01 or .01) end
    local floor=T.floor(t,e.x,base,math.abs(e.x-from),from)
    -- Stay in the lower passage while chasing someone on the street across a ramp toe.
    if t.map.deck and p.grounded and p.alt<1 and base<1 and vy<=0 then floor=0 end
    local follow=t.map.road and vy<=0 and math.abs(base-T.floor(t,from,base))<.02 and math.abs(base-floor)<=math.abs(e.x-from)+.02
    if base<=floor+.01 and vy<=0 and e.hp>0 then
        if id then
            local obstacle=t.map.pieces[id]
            vy=math.sqrt(2000*(obstacle.y+obstacle.h-base+12))
        elseif t.map~=square and not t.map.deck and p.grounded and p.alt>base+30 and p.alt-base<185 and math.abs(p.x-e.x)<165 then
            -- Only jump onto a real landing. A player's airtime is never a waypoint.
            for _,b in ipairs(t.map.pieces) do
                if not b.rise and b.kind~="cargo" and math.abs(b.y+b.h-p.alt)<1 and
                    e.x>=b.x and e.x<=b.x+b.w and p.x>=b.x and p.x<=b.x+b.w then
                    vy=math.sqrt(2000*(p.alt-base+12));break
                end
            end
        end
    end
    vy=vy-1000*dt
    base=follow and vy<=0 and floor or math.max(floor,base+vy*dt)
    e.terrainHeight,e.terrainVy=base,base==floor and 0 or vy
    if base==floor then e.bridgeTakeoff=nil end
    e.leapHeight=base+(e.leap and e.leap.height or 0)
end
-- The same floor is used by the warning, materialization and checkpoint validation.
function T.spawnHeight(map,x,surface)
    if not surface then return T.ground(map,x) end
    local g=map.gallery
    if g and surface==g.kind and x>=g.x and x<=g.x+g.w then return g.y+g.h end
end
function T.spawn(map,x,playerX,safe)
    local function clear(v)
        if math.abs(v-playerX)<safe or v<map.bounds[1]+24 or v>map.bounds[2]-24 then return false end
        for _,b in ipairs(map.pieces) do
            if b.kind=="cargo" and v>b.x-28 and v<b.x+b.w+28 then return false end
        end
        return true
    end
    if clear(x) then return x end
    for step=1,60 do
        if clear(x+step*32) then return x+step*32 end
        if clear(x-step*32) then return x-step*32 end
    end
end
return T
