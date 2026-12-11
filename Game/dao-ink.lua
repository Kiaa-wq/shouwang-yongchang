local M={}
local distance=155

local function active(p,motion)
    return p.w==4 and p.state=="special" and p.move==motion.skills[4]
end

function M.advance(p,dt,b,motion,clamp)
    if not active(p,motion) then return end
    local function travel(time)
        local u=clamp((time/p.move.time-.21)/.44,0,1)
        return distance*u*u*(3-2*u)
    end
    if not p.inkTime or p.t<=p.inkTime or p.t<=dt then
        p.inkStart=p.x
        p.inkEnd=clamp(p.x+p.dir*distance,b[1],b[2])
    end
    p.inkTime=p.t
    p.x=clamp(p.x+p.dir*(travel(p.t)-travel(p.t-dt)),b[1],b[2])
end

function M.draw(p,ink,motion,V,C)
    ink:clear()
    if not active(p,motion) then p.inkTime=nil;return end
    if not p.inkTime then return end
    local progress=p.t/p.move.time
    local span=p.inkEnd-p.inkStart
    local dir=p.dir
    local function fade(v) return math.max(0,math.min(1,v)) end
    local function tint(rgb,alpha) return C(math.floor(255*fade(alpha))*0x1000000+rgb) end
    local phase=(progress-.15)/.58
    if phase>0 and phase<1 then
        local reveal=fade(phase*2.8)
        local strength=fade(phase*9)*fade((1-phase)*4)
        local function point(u,r)
            local angle=math.pi*(1.04-u*1.10)
            return V(p.x+dir*(-12+math.cos(angle)*(79+r)),101+(p.alt or 0)+math.sin(angle)*(67+r))
        end
        for band=0,3 do
            for i=0,35 do
                local u=i/36
                if u>=reveal then break end
                local v=math.min(reveal,(i+1)/36)
                if v-u>.002 and (band==1 or (i+band*7)%11~=0) then
                    local function edge(t)
                        local radius=band*4+1.4*math.sin(t*78+band)
                        local width=(band==1 and 9 or 3.3)*(.15+math.sin(math.pi*t)^.65)
                        return point(t,radius),point(t,radius+width)
                    end
                    local a,b=edge(u)
                    local c,d=edge(v)
                    local color=tint(band==3 and 0x282330 or 0x100e16,strength*(band==3 and .74 or .95))
                    ink:drawPolygon({a,b,d},color)
                    ink:drawPolygon({a,d,c},color)
                end
            end
        end
    end
    -- Dry-brush strokes overlap through the pose change, then peel off behind the blade.
    local cover=fade((progress-.18)/.14)*fade((.71-progress)/.18)
    if cover>0 then
        for i=0,23 do
            local h=i/23
            local belly=math.sin(math.pi*h)
            local jitter=math.sin(i*17.3)
            local y=94+h*65+(p.alt or 0)
            local rear=p.x-dir*(12+belly*65+14*jitter)*cover
            local front=p.x+dir*(10+belly*47+7*jitter)*cover
            local thick=(2.4+2.7*belly)*cover
            if thick>.18 then
                local color=tint(i%7==0 and 0x362e37 or 0x15131b,cover*.97)
                local mid=(rear+front)*.5
                local a,b=V(rear,y-6),V(mid,y+thick)
                local c,d=V(front,y+3),V(mid,y-thick)
                ink:drawPolygon({a,b,d},color)
                ink:drawPolygon({b,c,d},color)
            end
        end
    end
    for i=0,24 do
        local born=.18+i/24*.49
        local age=(progress-born)/.32
        if age>0 and age<.97 then
            local u=fade((born-.21)/.44)
            local x=p.inkStart+span*u*u*(3-2*u)-dir*(6+age*(14+i%5*3))
            local dust=i%3==0
            local y=92+(dust and 2 or 14+i*13%38)+age*(dust and 9 or 19)
            local length=(dust and 18 or 10+i%7)*(1-age*.6)
            local height=(dust and 5 or 2.8)*(1-age)
            local color=tint(dust and 0xcaa062 or 0x211c26,fade(age*12)*(1-age)*(dust and .77 or .88))
            ink:drawPolygon({V(x-dir*length,y),V(x-dir*length*.38,y+height),V(x,y+height*.4)},color)
        end
    end
end
return M

