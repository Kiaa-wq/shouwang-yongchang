local D,V=Dora,Dora.Vec2
local function travel(t,start,duration)
    return math.max(0,math.min(1,(t-start)/duration))
end
-- The moving mat occupies the footprint of the painted door on the shed plate.

local function curtain(parent)
    local x,y,w,h=514,232,69,148
    local function patch(sourceX,order)
        local n=assert(D.Sprite("Game/assets/images/story/salt-shed.png"))
        local sw,sh=n.width/960,n.height/540
        n.textureRect=D.Rect(sourceX*sw,(540-y-h)*sh,w*sw,h*sh)
        n.size=D.Size(w,h)
        n.anchor=V(0,1)
        n.position=V(x,y+h)
        n.order=order
        n:addTo(parent)
        return n
    end
    patch(143,-3)
    local mat=patch(x,-1)
    return function(lift) mat.scaleY=1-.86*lift end
end
return function(layer,people,page,line,chat,reply,scaleState)
    if page>4 then return end
    local weigh=require("Game.salt-steelyard")(layer,scaleState)
    local carry=page==2 and chat==3
    local raised=page>=3
    local lift=curtain(layer)
    local sack=D.DrawNode()
    sack:addTo(layer)
    sack:drawPolygon({V(-10,2),V(-9,10),V(-5,16),V(-6,20),V(5,20),V(4,16),V(10,9),V(10,2),V(6,0),V(-7,0)},D.Color(0xffab8056))
    sack:drawSegment(V(-5,16),V(4,16),1,D.Color(0xff60442e))
    sack:drawSegment(V(-5,4),V(-3,12),.65,D.Color(0xffd4ac7a))
    sack:drawSegment(V(7,3),V(4,11),.55,D.Color(0xff785638))
    sack.visible=false
    local father=people[3].n
    father.visible=raised
    local function pose(person,frame,x,dir)
        person.n.position=V(x,person.y)
        person.pose(frame,dir)
    end
    local function play(t,dt)
        local load=0
        if page==1 and line==1 then weigh(load,dt);return end
        local boy,girl=0,0
        local bx,gx=307,343
        local face=-1
        if page==1 then
            if line==2 then girl=2*travel(t,0,.8)*(1-travel(t,.9,.45)) end
            if line==4 then
                boy=math.min(4,t/.34)
                girl=math.min(3,t/.51)
                load=.54*travel(t,.63,.32)*(1-travel(t,1.1,.35))
                if t>=1.38 then boy=4 end
            end
        elseif page==2 and not carry then
            boy=4;girl=3
            if chat>0 then
                local step=chat==2 and 3 or math.min(3,t/.29)
                boy=(reply==1 and 4 or 0)+step
                girl=reply==1 and 3 or 2
                if reply==2 then load=.85*(chat==2 and 1 or travel(t,.57,.33)) end
            end
        elseif carry or raised then
            if raised then t=5.4 end
            if t<.96 then boy=math.min(3,t/.24);girl=2
            elseif t<2.2 then
                boy=8+math.min(2,(t-.96)/.40)
                girl=4+math.min(3,(t-.96)/.30)
            else
                local run=travel(t,2.2,1.85)
                face=1;gx=gx+run*171
                girl=run<1 and (8+.5-.5*math.cos(run*10*math.pi)) or (9+2*travel(t,4.05,.59))
                boy=11;bx=bx+travel(t,2.44,2.95)*174
            end
            load=((reply==2 and .85 or 0)+ (reply==2 and .15 or 1)*travel(t,.45,.4))*(1-travel(t,1.05,.48))
            local opening=travel(t,4.05,.65)
            lift(opening)
            father.visible=opening>.15
            father.opacity=travel(opening,.15,.7)
        end
        local placement=page==1 and line==2 and travel(t,0,.85) or 1
        local onScale=not raised and (not carry or t<1.05)
        local px,py=weigh(load+(onScale and .15*placement or 0),dt)
        sack.visible=onScale
        if onScale then
            local u=placement*placement*(3-2*placement)
            sack.position=V((gx-6)*(1-u)+px*u,(people[2].y+46)*(1-u)+py*u+4*math.sin(u*math.pi))
        end
        pose(people[1],boy,bx,1);pose(people[2],girl,gx,face)
    end
    play(0)
    return play,page==1 and line==2 and 1.35 or carry and 5.4 or page==1 and line==4 and 1.8 or chat==1 and 1.1 or 0
end
