local V, C = Dora.Vec2, Dora.Color
local Feedback = {}

local contacts = {
    hit     = {time=.22, reach=28, size=1.0, rays=8, core=0xffe1ca, edge=0xce6843, wave=true},
    wood    = {time=.24, reach=25, size=1.1, rays=9, core=0xffe2ac, edge=0xc99151, chips=true},
    block   = {time=.23, reach=27, size=.95, rays=10, core=0xffeab9, edge=0xffbc5e, arc=.47, shield=true},
    parry   = {time=.30, reach=35, size=1.3, rays=12, core=0xf0ffff, edge=0x79d2e0, arc=.55, shield=true},
    ["break"] = {time=.28, reach=36, size=1.5, rays=12, core=0xffefc0, edge=0xef9d4c, arc=.48},
    execute = {time=.31, reach=44, size=1.65, rays=15, core=0xffedd7, edge=0xe3694d, arc=.45},
    player  = {time=.27, reach=29, size=.9, rays=7, core=0xffc3aa, edge=0xb94739, wave=true, chips=true},
}

local fist = {time=.16, reach=9, size=.8, core=0xffe3b9, edge=0xc38c63, fist=true}

local releases = {
    [1] = {time=.13, reach=13, size=.7, core=0xf4f1d8, edge=0xe6ce91},
    [6] = {time=.34, reach=36, size=1.55, core=0xfff2c9, edge=0xe99944, smoke=true},
}
local touchdown = {time=.34, ground=true, touchdown=true, particles=13}

local function enqueue(queue, style, x, y, direction, slope, strength, released)
    queue[#queue + 1] = {
        feedback = true, style = style, x = x, y = y,
        dir = direction < 0 and -1 or 1, slope = slope or 0, strength = strength,
        life = style.time, released = released,
    }
end

function Feedback.contact(queue, kind, x, y, dir, weapon, slope)
    local strength = weapon == 4 and 1.15 or weapon == 6 and 1.2
        or weapon == 1 and .74 or weapon == 5 and .88 or 1
    local style=weapon==0 and (kind=="hit" or kind=="wood") and fist or contacts[kind]
    enqueue(queue, style, x, y, dir, slope, strength, false)
end

function Feedback.shot(queue, weapon, x, y, dir)
    local style = releases[weapon]
    if style then enqueue(queue, style, x, y, dir, 0, 1, true) end
end

function Feedback.land(queue, x, y, dir, speed)
    enqueue(queue,touchdown,x,y,dir,0,math.min(1.25,.5+speed/800),false)
end

local function color(rgb, alpha)
    return C((math.max(1, math.min(255, math.floor(alpha * 255 + .5))) << 24) | rgb)
end

local function arc(node, point, lo, hi, radius, flatten, width, rgb, alpha, count)
    local previous
    for i=0,count do
        local angle=lo+(hi-lo)*i/count
        local current=point(radius*math.cos(angle),flatten*radius*math.sin(angle))
        if previous then node:drawSegment(previous,current,width,color(rgb,alpha)) end
        previous=current
    end
end

local function dust(node,effect,life)
    local style=effect.style
    local t=1-life
    local spread=31*effect.strength
    do
        local function point(x,y) return V(effect.x+x,effect.y+5+y) end
        local radius=(.30+.89*t)*spread
        arc(node,point,.12,3.03,radius,.12,.72,0xe4c199,life*.59,14)
        arc(node,point,.24,2.89,radius*.78,.095,.49,0x9f7753,life*.43,12)
    end
    for i=1,style.particles do
        local side=i%2==0 and 1 or -1
        local distance=spread*(.23+(i*7%13)*.047)*(.55+1.5*t)
        local lateral=side*distance
        local radius=1.35+(i%4)*.46+2.2*t
        local lift=radius+(2+i%5*1.7)*math.sin(math.pi*t*.85)
        local x,y=effect.x+lateral,effect.y+lift
        node:drawDot(V(x,y),radius,color(i%3==0 and 0xe0bd92 or 0xab8864,life*.40))
        if i%3==0 then
            node:drawSegment(V(x,y),V(x+lateral*.16,y+2+t*3),.47,color(0xf1d8af,life*.56))
        end
    end
end

function Feedback.draw(node, effect)
    if effect.life <= 0 then return end
    local style = effect.style
    local life = math.min(1, effect.life / style.time)
    if life < .01 then return end
    local t = 1 - life
    if style.ground then dust(node,effect,life);return end
    local reach = style.reach * effect.strength * (.5 + .9 * t)
    local weight = style.size * effect.strength
    local function point(x, y)
        return V(effect.x + x * effect.dir, effect.y + y + x * effect.slope * .32)
    end

    if style.fist then
        node:drawDot(point(0,0),2.8*life,color(style.core,life))
        arc(node,point,-1.2,1.2,reach,.9,.8*life,style.edge,life,8)
        return
    end

    if effect.released then
        local flash = math.max(0, 1 - t * (style.smoke and 4 or 2))
        if flash > .03 then
            local flare = style.smoke and 6 or 3
            node:drawPolygon({point(-4, 0), point(6, -flare), point(reach, 0), point(6, flare)},
                color(style.edge, flash * .72))
            node:drawSegment(point(0, 0), point(reach * .78, 0), weight * flash, color(style.core, flash))
            node:drawSegment(point(4, -flare), point(11, -flare * 1.6), .55, color(style.core, flash * .65))
        end
        if style.smoke then
            for i = 1, 5 do
                local x = 4 + (18 + i * 5) * t + i * 2
                local y = math.sin(i * 2.4) * (3 + 8 * t) + t * 14
                node:drawDot(point(x, y), 2 + i * .65 + t * 7, color(0x948574, life * .23))
            end
        end
        return
    end

    local flash = math.max(0, 1 - t * 3.2)
    if flash > .025 then
        node:drawDot(point(1, 0), weight * (2+2.7*flash), color(style.core, flash*.89))
        node:drawSegment(point(-2*flash,0),point(12*flash,0),.9,color(style.core,flash*.82))
    end
    for i = 1, style.rays do
        local angle = i * 2.399963
        local x, y = math.cos(angle), math.sin(angle)
        local stride = reach * (.55 + (i % 4) * .17)
        local start = stride * (.20 + t * .65)
        node:drawSegment(point(x * start, y * start), point(x * stride, y * stride),
            weight * (.35 + .65 * life), color(i % 3 == 0 and style.core or style.edge, life * .78))
    end
    if style.arc then
        local radius = reach * (.62 + t * .73)
        local function shield(x,y) return point(x*.66+4,y) end
        local sweep=math.pi*style.arc
        arc(node,shield,-sweep,sweep,radius,1,weight*(.2+.7*life),style.edge,life*.79,12)
        if style.shield then
            arc(node,shield,-sweep*.87,sweep*.87,radius*.77,1,.63,style.core,life*.56,10)
        end
    end
    if style.wave then
        arc(node,point,-1.07,1.07,reach*(.67+t*.71),.88,.67,style.edge,life*.59,12)
    end
    if style.chips then
        for i=1,6 do
            local x=(6+i*2)*(1+t*.85)
            local y=(i%2==0 and 1 or -1)*(3+i)*(.60+t)
            node:drawDot(point(x,y),(.72+i%3*.31)*life,color(style.edge,life*.81))
        end
    end
end

return Feedback
