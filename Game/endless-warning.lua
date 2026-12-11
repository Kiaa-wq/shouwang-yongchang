local D,V=Dora,Dora.Vec2
local Warning={}
Warning.__index=Warning

local styles={
    normal={text="敌人即将来袭！",cloth=0xff832d25,light=0xffae4731,scale=1,seconds=1},
    elite={text="精英即将来袭！",cloth=0xff622643,light=0xff943e68,scale=1.04,seconds=1.15},
    boss={text="首领来袭！",cloth=0xff641f25,light=0xffab3327,scale=1.16,seconds=1.6},
    special={text="特殊波次开始！",cloth=0xff384565,light=0xff526a87,scale=1,seconds=1.1},
    stage={text="新阶段开始！",cloth=0xff695025,light=0xff997641,scale=1.05,seconds=1.2},
}
function Warning.duration(kind) return styles[kind].seconds end

local ink,gold,brass=0xff38211c,0xffffd580,0xffb28048
local function rect(n,x,y,w,h,color)
    n:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},D.Color(color))
end

-- Horizontal courses form squared-off, notched cloth and a raised brass rim.
local function paintFlag(n,style)
    n:clear()
    for _,side in ipairs({-1,1}) do
        local function trim(x,y,w,h,color)
            rect(n,side==1 and x or -x-w,y,w,h,color)
        end
        for row=0,7 do
            local width=18+math.abs(4-row)*2
            trim(78,-14+row*3,width,3,ink)
            trim(78,-13+row*3,width-2,3,row==0 and brass or style.cloth)
        end
        trim(82,7,19,2,gold)
        trim(84,-13,6,6,brass)
        trim(91,-5,2,7,style.light)
    end
    rect(n,-83,-16,166,32,ink)
    rect(n,-86,-12,172,24,ink)
    rect(n,-82,-14,164,28,brass)
    rect(n,-84,-11,168,22,brass)
    rect(n,-81,-12,162,24,style.cloth)
    rect(n,-82,-10,164,20,style.cloth)
    rect(n,-78,10,156,2,style.light)
    rect(n,-78,13,156,1,gold)
    rect(n,-76,-11,152,2,0xff58272a)
    for _,x in ipairs({-76,74}) do rect(n,x,-1,3,3,gold) end

    -- Crossed blades are drawn once per style, in two-pixel steps.
    for pass=1,2 do
        for _,side in ipairs({-1,1}) do
            for i=-3,5 do
                local x,y=side*i*2,19+i*2
                if pass==1 then rect(n,x-2,y-2,6,6,ink)
                else rect(n,x-1,y-1,4,3,i<0 and brass or 0xffffebbe) end
            end
            if pass==2 then rect(n,side*-3-3,16,7,2,gold) end
        end
    end
    rect(n,-4,-18,8,3,ink)
    rect(n,-2,-19,4,3,gold)
end

local function paintRing(n)
    local rim={}
    for i=0,23 do
        local a=i*math.pi/12
        rim[#rim+1]=V(33*math.cos(a),7*math.sin(a))
    end
    n:drawPolygon(rim,D.Color(0x997e211a))
    for i,p in ipairs(rim) do
        local q=rim[i%#rim+1]
        n:drawSegment(p,q,2.2,D.Color(0xff662d22))
        n:drawSegment(p,q,1.1,D.Color(0xfffa8043))
        if i%3~=0 then n:drawSegment(p*.77,q*.77,.7,D.Color(0xffffae58)) end
    end
end

function Warning.new(world,hud)
    local self=setmetatable({},Warning)
    local flag=D.Node();flag.position=V(480,408);flag.passOpacity=true;flag:addTo(hud,45)
    self.flag=flag
    self.plate=D.DrawNode();self.plate:addTo(flag)
    for i=1,2 do
        local label=assert(D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",42,false))
        label.scaleX,label.scaleY=.5,.5
        label.color3=D.Color3(i==1 and 0x44221c or 0xffe5a3)
        label.position=V(i==1 and 1 or 0,i==1 and -2 or -1)
        label:addTo(flag,i)
        if i==1 then self.shadow=label else self.caption=label end
    end
    local ground=D.Node();ground.passOpacity=true;ground:addTo(world,24)
    self.ground=ground
    local ring=D.DrawNode();ring:addTo(ground);paintRing(ring)
    self.glints=D.DrawNode();self.glints:addTo(ground,1)
    self:hide()
    return self
end

function Warning:hide()
    self.flag.visible=false
    self.ground.visible=false
end

-- The caller owns the countdown. Events such as a stage change can omit x.
function Warning:render(kind,remaining,x,y)
    if not kind or remaining<=0 then self:hide();return end
    local style=styles[kind]
    if self.kind~=kind then
        self.kind=kind;paintFlag(self.plate,style)
        self.caption.text=style.text;self.shadow.text=style.text
    end
    local elapsed=math.max(0,style.seconds-remaining)
    local progress=math.min(1,elapsed/style.seconds)
    self.flag.visible=true
    local scale=style.scale*(elapsed<.12 and (.84+.20*elapsed/.12)
        or 1+.04*math.max(0,1-(elapsed-.12)/.10))
    self.flag.scaleX,self.flag.scaleY=scale,scale
    self.flag.opacity=math.min(1,.35+elapsed/.09,remaining/.18)
    self.ground.visible=x~=nil
    if not x then return end
    self.ground.position=V(x,y or 90)
    self.ground.opacity=.55+.45*progress
    local frame=math.floor(progress*24)
    if self.frame==frame then return end
    self.frame=frame
    local n=self.glints;n:clear()
    for i=0,3 do
        local a=(i/4+frame/56)*2*math.pi
        rect(n,math.floor(33*math.cos(a))-2,math.floor(7*math.sin(a))-1,4,2,gold)
        local rise=(frame+i*6)%16
        rect(n,-22+i*14,5+rise,2,2,0xffffa04f)
    end
    rect(n,-3,-1,6,2,frame%6<3 and gold or 0xffdd6634)
end
return Warning
