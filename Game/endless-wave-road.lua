-- A five-encounter itinerary. Flags mark the end of each wave; the seal marks actual progress.
local D,V,C=Dora,Dora.Vec2,Dora.Color
local Skin=require("Game.endless-ui-skin")
local Waves=require("Game.endless-waves")
local Difficulty=require("Game.endless-difficulty")
local Road={};Road.__index=Road
local first,step=18,75
local function poly(ink,points,color)
    local v={}
    for i=1,#points,2 do v[#v+1]=V(points[i],points[i+1]) end
    ink:drawPolygon(v,C(color))
end
local function line(ink,x,y,x2,y2,r,color)
    ink:drawSegment(V(x,y),V(x2,y2),r,C(color))
end
local function text(parent,x,y,size,color,anchor,title)
    local n=Skin.label(parent,"",x,y,size,color,title)
    n.anchor=V(anchor,.5);return n
end
function Road.new(parent)
    local root=D.Node();root.position=V(274,8);root:addTo(parent)
    local self=setmetatable({root=root,markers={}},Road)
    Skin.image(root,"Game/assets/images/ui/endless/wave-road/jianghu-scroll.png",206,37,424,73)
    self.wave=text(root,17,52,17,0x642f21,0,true)
    self.location=text(root,108,52,12,0x443c30,0,false)
    self.goal=text(root,394,52,13,0x603227,1,false)
    local ink=D.DrawNode();ink:addTo(root)
    line(ink,18,41,393,41,.35,0x806b593d)
    line(ink,first,16,first+5*step,16,2.1,0xffede1c3)
    line(ink,first,16,first+5*step,16,1.2,0xff6b6252)
    self.fill=D.DrawNode();self.fill:addTo(root)
    for i=1,5 do
        local x=first+i*step
        local seal=D.DrawNode();seal:addTo(root)
        local hot=i==5
        local border=hot and 0xff8a3729 or 0xff70664d
        line(seal,x,16,x,25,.65,border)
        seal:drawDot(V(x,16),2.3,D.Color(border))
        poly(seal,{x-10,24,x+8,24.5,x+9,37,x-9,36.5},border)
        if not hot then poly(seal,{x-8.5,25.4,x+6.8,26,x+7.2,35.4,x-7.8,35},0xffefe2c3) end
        self.markers[i]=text(root,x-.5,30.7,11,0x453b2e,.5,false)
    end
    -- A cinnabar junk travels along an ink river between the five post seals.
    self.pin=D.DrawNode();self.pin:addTo(root)
    poly(self.pin,{-8,18,-4,13,4,13,9,19,4,17,-3,17},0xff642e20)
    poly(self.pin,{-4,18,1,18,0,27},0xffa13d2e)
    line(self.pin,1,18,1,27,.5,0xff493626)
    self.traits=text(root,206,82,12,0xffe3b3,.5,false)
    self.traitBack=Skin.plate(root,47,73,318,18,0xde293730)
    self.traitBack.order=-1
    return self
end
function Road:update(run,foes)
    local plan=run.plan
    local wave=run.wave
    local stageStart=wave-(wave-1)%5
    if self.plan~=plan then
        self.plan=plan
        self.wave.text=("第 %d 波"):format(wave)
        self.location.text=plan.map.name.." · "..Difficulty.threat(wave)
        for i,n in ipairs(self.markers) do
            local w=stageStart+i-1
            n.text=tostring(w)
            n.color3=D.Color3(i==5 and 0xffefd1 or w==wave and 0x9f3425 or 0x453b2e)
        end
    end
    local boss=run.boss
    local fraction,value
    if plan.seconds then
        local seconds=run.timeLeft or plan.seconds
        fraction=1-seconds/plan.seconds
        value=("生存 · %d 秒"):format(math.ceil(seconds))
    elseif plan.kind=="boss" then
        fraction=boss and boss.maxhp>0 and 1-boss.hp/boss.maxhp or 0
        local state=boss and boss.endlessBoss
        value=state and ("首领 · %d 阶"):format(state.phase) or "首领战"
    else
        local remaining=math.max(0,#plan.group-run.index+1)
        for _,enemy in ipairs(foes) do if enemy.hp>0 then remaining=remaining+1 end end
        fraction=1-remaining/math.max(1,#plan.group)
        value=("%s · 余 %d"):format(Waves.labels[plan.kind],remaining)
    end
    if value~=self.lastGoal then self.lastGoal=value;self.goal.text=value end
    local distance=math.floor((wave-stageStart+math.max(0,math.min(1,fraction)))*step+.5)
    if self.distance~=distance then
        self.distance=distance;self.fill:clear()
        if distance>0 then
            line(self.fill,first,16,first+distance,16,2,0xff734732)
            line(self.fill,first,17,first+distance,17,1,0xffb65536)
        end
        self.pin.x=first+distance
    end
    local state=boss and boss.endlessBoss
    if state~=self.bossState then
        self.bossState=state;self.traits.text=state and table.concat(state.names," · ") or ""
    end
    self.traits.visible=state~=nil and #state.names>0
    self.traitBack.visible=self.traits.visible
end
return Road
