-- Each hoop pivots on its own pin in blade-local coordinates.
return function(blade)
    local rings={}
    for i,pin in ipairs({{.47,.68},{.56,.68},{.65,.68},{.74,.69},{.83,.71}}) do
        local hoop=Dora.DrawNode()
        hoop:addTo(blade)
        hoop.position=Dora.Vec2(blade.width*pin[1],blade.height*pin[2])
        local radius=blade.width*.023
        local function rim(width,color,offset)
            local function point(k)
                local t=k*math.pi/12
                return Dora.Vec2(radius*math.cos(t)*.84,radius*(math.sin(t)+.86)+offset)
            end
            for j=0,23 do
                hoop:drawSegment(point(j),point(j+1),width,Dora.Color(color))
            end
        end
        rim(radius*.29,0xff503016,0)
        rim(radius*.19,0xffd89532,0)
        rim(radius*.065,0xfff3ce76,radius*.085)
        hoop:drawDot(Dora.Vec2(0,0),radius*.27,Dora.Color(0xff9e622d))
        hoop:drawDot(Dora.Vec2(0,radius*.10),radius*.13,Dora.Color(0xffffdf87))
        rings[i]=hoop
    end
    return function(step,gait)
        for i,hoop in ipairs(rings) do
            hoop.angle=gait*(9+2*i)*math.sin(step*math.pi*2-.24*i)
        end
    end
end
