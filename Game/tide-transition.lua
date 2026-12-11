local D,V=Dora,Dora.Vec2
local M={}
local active=false

function M.play(switch,finished,heavy)
    if active then return false end
    active=true
    local view=D.View.size
    local w,h=math.floor(view.width),math.floor(view.height)
    local capture=D.RenderTarget(w,h)
    capture.camera=D.Director.currentCamera
    capture:renderWithClear(D.Director.entry,D.Color(0xff171e20))
    local overlay=D.Node()
    overlay.size=D.Size(960,540)
    overlay.scaleX,overlay.scaleY=w/960,h/540
    overlay.order=10000
    overlay.touchEnabled=true
    overlay.swallowTouches=true
    overlay:addTo(D.Director.entry)
    local mask=D.DrawNode()
    local clip=D.ClipNode(mask)
    clip:addTo(overlay)
    local old=D.Sprite(capture.texture)
    old.scaleX,old.scaleY=960/w,540/h
    old.position=V(480,270)
    old:addTo(clip)
    local foam=D.DrawNode()
    local strips={}
    local width=heavy and 212 or 119
    local rows=54
    local step=540/rows
    for i=1,rows do
        local water=D.Sprite("Game/assets/images/ui/tide-scroll.png")
        water.textureRect=D.Rect(1250,math.floor((rows-i)*8),240,10)
        water.size=D.Size(width,step+.6)
        water.opacity=heavy and .96 or .46
        water:addTo(overlay)
        strips[i]=water
    end
    foam:addTo(overlay)
    local elapsed=0
    local function edge(y,t)
        return -140+1450*t*t*(3-2*t)+(y-270)*.23
            +(heavy and 26 or 12)*math.sin(y/73-t*10)+7*math.sin(y/29+t*8)
    end
    local function paint(t)
        mask:clear()
        foam:clear()
        for i,water in ipairs(strips) do
            local y=(i-1)*step
            local a,b=edge(y,t),edge(y+step,t)
            local cutA,cutB=math.min(961,a-width*.52),math.min(961,b-width*.52)
            if cutA<961 or cutB<961 then
                mask:drawPolygon({V(cutA,y),V(962,y),V(962,y+step+.2),V(cutB,y+step+.2)},D.Color(0xffffffff))
            end
            water.position=V((a+b-width)*.5,y+step*.5)
            foam:drawSegment(V(a,y),V(b,y+step),heavy and 2.2 or 1.15,D.Color(0xcce9ddbf))
        end
    end
    paint(0)
    overlay:schedule(function(dt)
        if switch then local apply=switch;switch=nil;apply() end
        elapsed=elapsed+dt
        local t=math.min(1,elapsed/(heavy and 1.65 or 1.85))
        paint(t)
        if t==1 then
            overlay:removeFromParent()
            active=false
            if finished then finished() end
            return true
        end
        return false
    end)
    return true
end
function M.busy() return active end
return M
