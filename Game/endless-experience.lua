local D,V=Dora,Dora.Vec2
local UI=require("Game.endless-card-view")
local X={}
local left,right=-99,63
local track=right-left
local jadeX,jadeY=-155.5,2.5
local flashTime,gainTime=.58,.36

-- Two bevels describe the same pointed channel at every fill level.
local function bevel(ink,x,y,w,h,tint)
    if w<=0 then return end
    local cut=math.min(w/2,h/2)
    ink:drawPolygon({V(x,y+h/2),V(x+cut,y),V(x+w-cut,y),V(x+w,y+h/2),
        V(x+w-cut,y+h),V(x+cut,y+h)},D.Color(tint))
end

local function glint(ink,x,y,r)
    ink:drawPolygon({V(x-r,y),V(x-r*.22,y+r*.22),V(x,y+r*1.4),V(x+r*.22,y+r*.22),
        V(x+r,y),V(x+r*.22,y-r*.22),V(x,y-r*1.4),V(x-r*.22,y-r*.22)},D.Color(0xffffedb5))
end

local function fit(n,width)
    local scale=math.min(.5,width/math.max(1,n.width))
    n.scaleX,n.scaleY=scale,scale
end

function X.new(layer)
    local root=D.Node();root.position=V(480,508);root:addTo(layer,125)
    local frame=assert(D.Sprite("Game/assets/images/ui/endless/experience/jade-swallow.png"))
    frame.anchor=V(.5,.655);frame.scaleX=400/frame.width;frame.scaleY=frame.scaleX;frame:addTo(root)
    local base=D.DrawNode();base:addTo(root)
    bevel(base,left-1,-4.2,track+2,8.4,0xffaa8750)
    bevel(base,left,-3.2,track,6.4,0xff322b23)
    local fill=D.DrawNode();fill:addTo(root)
    local etching=D.DrawNode();etching:addTo(root)
    for i=1,3 do
        local x=left+i*track/4
        etching:drawSegment(V(x,-2.7),V(x+.8,-.8),.55,D.Color(0xff8a6835))
    end
    local fx=D.DrawNode();fx:addTo(root)
    local kind=UI.label(root,UI.font.body,8,jadeX,jadeY+7,0xe9cb8c);kind.text="Lv."
    local lv=UI.label(root,UI.font.body,17,jadeX,jadeY-4,0xffedbb)
    local title=UI.label(root,UI.font.title,12,-118,0,0xf6ddb0);title.text="经验"
    local points=UI.label(root,UI.font.body,12,99,0,0xffeac2)
    local self={node=root}
    function self:update(g,dt,screen,boss)
        local belowBoss=boss and not screen
        root.y=belowBoss and 465 or 508
        root.scaleX,root.scaleY=belowBoss and .84 or 1,belowBoss and .84 or 1
        root.visible=not screen or screen=="upgrade" or screen=="martial"
        local needed=g:need()
        local target=math.min(1,math.max(0,g.xp/needed))
        local fresh=self.owner~=g
        if fresh then
            self.owner=g;self.amount=target;self.flash=0;self.gain=0
        elseif self.level~=g.level then
            self.amount=0;self.flash=flashTime;self.gain=0
        elseif g.xp>self.xp then self.gain=gainTime end
        if fresh or self.level~=g.level or self.xp~=g.xp then
            lv.text=tostring(g.level);fit(lv,26)
            points.text=("%d / %d"):format(g.xp,needed);fit(points,66)
            self.level,self.xp=g.level,g.xp
        end
        self.amount=self.amount+(target-self.amount)*(1-math.exp(-12*dt))
        if math.abs(self.amount-target)<.0005 then self.amount=target end
        local width=math.floor(track*self.amount+.5)
        if width~=self.width then
            self.width=width;fill:clear()
            bevel(fill,left,-3,width,6,0xffb47929)
            bevel(fill,left,-1.4,width,4.2,0xffefb849)
            bevel(fill,left+.4,1,math.max(0,width-.8),1.2,0xffffe9a7)
        end

        self.flash=math.max(0,self.flash-dt)
        self.gain=math.max(0,self.gain-dt)
        fx.visible=self.flash>0 or self.gain>0
        if not fx.visible then return end
        fx:clear()
        if self.flash>0 then
            local t=1-self.flash/flashTime
            local head=left+track*t
            fx.opacity=math.sin(math.pi*t)^.55
            fx:drawSegment(V(math.max(left,head-24),0),V(head,0),1.8,D.Color(0xfff6c467))
            glint(fx,head,0,3.6)
            -- Glints trace the carved jade rim, leaving the level numeral visible.
            for i=0,1 do
                local angle=(t*.72+i)*math.pi
                glint(fx,jadeX+21*math.cos(angle),jadeY+21*math.sin(angle),2.7)
            end
            for i=1,4 do
                glint(fx,math.max(left,head-i*8),math.sin(t*5+i)*3,1.1)
            end
        elseif width>0 then
            local t=1-self.gain/gainTime
            fx.opacity=1-t
            glint(fx,left+width,0,2.6)
        end
    end
    return self
end
return X
