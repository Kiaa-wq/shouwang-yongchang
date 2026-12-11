local B={}
-- Texture coordinates are measured from the bottom left of the weapon sprite.
B.asset="broad-dao"
B.gripY=.435
B.thickness=1.95
local edgeUV={{.36,.267},{.55,.185},{.72,.030},{.82,.021},{.91,.152},{.97,.422},{.994,.647}}

function B.dragAngle(sprite, gripU, reach, height)
    local pitch=math.pi/2
    local contact=edgeUV[3]
    local scale=reach/(1-gripU)
    for i=3,#edgeUV do
        local uv=edgeUV[i]
        local x=(uv[1]-gripU)*scale
        local y=(B.gripY-uv[2])*sprite.height/sprite.width*B.thickness*scale
        local candidate=math.asin(math.min(1,height/math.sqrt(x*x+y*y)))-math.atan(y,x)
        if candidate<pitch then pitch=candidate;contact=uv end
    end
    return math.pi+pitch,contact
end

local function point(sprite,u,v)
    local x=(u-sprite.anchor.x)*sprite.width*sprite.scaleX
    local y=(v-sprite.anchor.y)*sprite.height*sprite.scaleY
    local r=math.rad(-sprite.angle)
    return {x=sprite.x+x*math.cos(r)-y*math.sin(r),y=sprite.y+x*math.sin(r)+y*math.cos(r)}
end
B.point=point
local function mix(a,b,t)
    return {x=a.x+(b.x-a.x)*t,y=a.y+(b.y-a.y)*t}
end
local function intersects(a,b,x,y)
    local lo,hi=0,1
    local function clip(origin,delta,min,max)
        if math.abs(delta)<.0001 then return origin>=min and origin<=max end
        local l,h=(min-origin)/delta,(max-origin)/delta
        lo=math.max(lo,math.min(l,h));hi=math.min(hi,math.max(l,h))
        return lo<=hi
    end
    if clip(a.x,b.x-a.x,x-13,x+13) and clip(a.y,b.y-a.y,y+15,y+94) then
        return a.x+(b.x-a.x)*lo,a.y+(b.y-a.y)*lo
    end
end
function B.sample(a,sprite,targets,damage,clock)
    local m=a.move
    local t=m and a.t/m.time or 0
    if not m or a.w~=4 or t<m.start or t>(m.air and .83 or m.spin and .82 or m.contact+.09) then
        a.lastEdge=nil;return
    end
    local edge={time=clock,move=m}
    for i,uv in ipairs(edgeUV) do edge[i]=point(sprite,uv[1],uv[2]) end
    local prev=a.lastEdge
    if prev and prev.time==clock and prev.move==m then return end
    if not prev or prev.move~=m or prev.time>clock then prev=edge end
    a.lastEdge=edge
    a.edgeHistory=a.edgeHistory or {}
    edge.join=prev~=edge
    table.insert(a.edgeHistory,edge)
    for _,v in ipairs(targets) do
        if v.hp>0 and not a.hit[v] then
            local distance=0
            for i=1,#edge do distance=math.max(distance,math.abs(prev[i].x-edge[i].x),math.abs(prev[i].y-edge[i].y)) end
            local steps=math.max(1,math.ceil(distance/4))
            for i=1,steps do
                local u=i/steps
                local last=mix(prev[1],edge[1],u)
                local floor=90+(v.alt or 0)
                local x,y
                for k=2,#edge do
                    local nextPoint=mix(prev[k],edge[k],u)
                    x,y=intersects(last,nextPoint,v.x,floor)
                    if y then break end
                    last=nextPoint
                end
                if y then
                    a.hit[v]=true;a.contactX=x;a.contactHeight=y-90
                    a.strikeSlope=math.max(-1,math.min(1,(edge[#edge].y-prev[#prev].y)/8))
                    damage(v,a,a.state=="special" and 5 or 4);break
                end
            end
        end
    end
end
function B.draw(a,node,clock)
    local h=a.edgeHistory
    if not h then return end
    while h[1] and clock-h[1].time>=.14 do table.remove(h,1) end
    local function bounds(e)
        local life=math.max(0,1-(clock-e.time)/.14)
        local tip=e[#e]
        local inner=mix(tip,e[2],life)
        local core=mix(tip,e[4],.50*life)
        return Dora.Vec2(inner.x,inner.y),Dora.Vec2(tip.x,tip.y),Dora.Vec2(core.x,core.y),life
    end
    local function triangle(a,b,c,color)
        local area = (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
        if math.abs(area)>.09 then node:drawPolygon({a,b,c},color) end
    end
    local function paint(a0,b0,b1,a1,color)
        triangle(a0,b0,b1,color)
        triangle(a0,b1,a1,color)
    end
    for i=2,#h do
        local e=h[i]
        if e.join then
            local a0,b0,c0=bounds(h[i-1]);local a1,b1,c1,life=bounds(e)
            local pulse=life^1.4
            paint(a0,b0,b1,a1,Dora.Color(math.floor(96*pulse)*0x1000000+0xad9bd4))
            paint(c0,b0,b1,c1,Dora.Color(math.floor(112*pulse)*0x1000000+0xf7dfba))
            local edgeAlpha=math.floor(192*pulse)
            if edgeAlpha>2 and (b1.x-b0.x)^2+(b1.y-b0.y)^2>.015 then
                node:drawSegment(b0,b1,.48+.46*life,Dora.Color(edgeAlpha*0x1000000+0xfff1d8))
            end
        end
    end
end
return B
