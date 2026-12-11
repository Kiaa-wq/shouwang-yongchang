return function(root)
    local D=Dora
    local ink=D.DrawNode();ink:addTo(root)
    local marks,last,side={}
    local api={}
    function api.reset()
        marks={};last=nil;ink:clear()
    end
    function api.contact(x,dir,time)
        if last and x and side==dir then
            local distance=math.abs(x-last)
            if distance<2 then return end
            if distance<28 then
                marks[#marks+1]={last,x,time}
            end
        end
        last=x;side=dir
    end
    function api.drag(actor,x,time,fx)
        if not x or math.abs(actor.vx or 0)<=20 then
            api.contact(nil)
            actor.scrapeX=nil
            return
        end
        api.contact(x,actor.dir,time)
        if not actor.scrapeX then actor.scrapeX=actor.x;return end
        if math.abs(actor.x-actor.scrapeX)<10 then return end
        actor.scrapeX=actor.x
        local direction=actor.vx>0 and -1 or 1
        for j=1,3 do
            local lifetime=.25+.035*j
            fx[#fx+1]={dust=true,x=x+direction*j,y=92,vx=direction*(29+10*j),
                vy=48+9*j,life=lifetime,duration=lifetime,base=90,radius=3.2+1.25*j}
        end
        for j=1,2 do
            fx[#fx+1]={soil=true,x=x,y=92,vx=direction*(32+13*j),
                vy=47+11*j,life=.21+.02*j,radius=1.2+.5*j}
        end
    end
    function api.render(time)
        ink:clear()
        for i=#marks,1,-1 do
            local m=marks[i]
            local age=time-m[3]
            if age>=2 then table.remove(marks,i)
            else
                local fade=math.min(1,(2-age)/1.65)
                local y=90+.45*math.sin(m[1]*.18)
                local endY=90+.45*math.sin(m[2]*.18)
                local function stroke(offset,width,rgb,alpha)
                    ink:drawSegment(D.Vec2(m[1],y+offset),D.Vec2(m[2],endY+offset),
                        width,D.Color(rgb+math.floor(alpha*fade)*0x1000000))
                end
                stroke(0,1.45,0x342b25,234)
                stroke(1.15,.54,0xffdaa4,212)
            end
        end
    end
    return api
end
