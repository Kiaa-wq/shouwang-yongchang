-- Hand props are painted in actor-local coordinates, with feet at (0,0).
local D,V=Dora,Dora.Vec2
local M={}
local umber,wood,paper,brass=0xff49352b,0xff96734c,0xffe0cba0,0xffc49655
local function prop(parent,kind)
    local n=D.DrawNode();n:addTo(parent)
    local function seg(x,y,u,v,w,c)n:drawSegment(V(x,y),V(u,v),w,D.Color(c))end
    local function shape(c,...)
        local xy={...};local pts={}
        for i=1,#xy,2 do pts[#pts+1]=V(xy[i],xy[i+1]) end
        n:drawPolygon(pts,D.Color(c))
    end
    if kind=="book" or kind=="map" then
        shape(umber,-17,-7,0,-9,18,-5,16,9,0,5,-16,9)
        shape(paper,-16,-5,0,-7,16,-4,15,8,0,4,-15,8)
        for j=-3,4,3 do seg(-12,j,-3,j-1,.45,wood);seg(3,j,12,j+2,.45,wood) end
    elseif kind=="lamp" then
        local lamp=assert(D.Sprite("Game/assets/images/story/chen-hand-lantern.png"))
        lamp.anchor=V(.5,1);lamp.scaleX=22/lamp.height;lamp.scaleY=lamp.scaleX;lamp:addTo(n)
    elseif kind=="beans" then
        for i=1,4 do n:drawDot(V(i*2-5,-i%3),1.4,D.Color(wood)) end
    elseif kind=="net" then
        for j=0,4 do seg(-10+4*j,0,-7+4*j,-15,.6,wood);seg(-10,-3*j,8,-3*j-2,.6,wood) end
    elseif kind=="cart" or kind=="litter" or kind=="boat" then
        shape(wood,-42,-5,27,-8,42,1,-41,3)
        seg(-51,2,53,4,1.7,umber)
        if kind=="cart" then
            for j=0,11 do local a,b=j*math.pi/6,(j+1)*math.pi/6
                seg(-19+10*math.cos(a),-11+10*math.sin(a),-19+10*math.cos(b),-11+10*math.sin(b),1.4,umber) end
        elseif kind=="litter" then shape(paper,-26,4,-18,10,14,9,26,4) end
    elseif kind=="bowl" then shape(0xffb6c1b4,-10,2,-4,-5,3,-6,9,1,4,0,2,3)
    elseif kind=="cloth" then shape(wood,-9,3,-2,7,9,5,6,-7,0,-4,-7,-6)
    elseif kind=="shoe" then shape(wood,-11,-3,-7,2,2,0,9,4,11,-2,5,-5)
    elseif kind=="stone" then shape(0xff928778,-10,2,-4,7,8,5,11,-3,-7,-5)
    elseif kind=="staff" then
        local stick=assert(D.Sprite("Game/assets/images/story/training-stick.png"))
        stick:addTo(n);stick.scaleX,stick.scaleY=3.5/stick.width,62/stick.height
    elseif kind=="spear" then seg(-4,-28,5,33,1.3,wood)
        if kind=="spear" then shape(brass,3,30,7,43,8,30) end
    end
    return n
end
local poses={cart=0,litter=0,reach=1,bowl=1,lamp=1,boat=1,staff=1,spear=1,
    book=2,map=2,stone=3,net=3,cloth=3,shoe=3,beans=3}
function M.rescue(layer,people,line)
    local cart=assert(D.Sprite("Game/assets/images/story/shore-cart.png"))
    cart:addTo(layer);cart.anchor=V(0,.53)
    cart.scaleX=115/cart.width;cart.scaleY=cart.scaleX
    return function(t)
        local father,girl,boy=people[3].n,people[2],people[1]
        local lift=line<2 and 0 or line==2 and .22*math.min(1,t/.8) or line==3 and .22+.78*math.min(1,t/1.2) or 1
        father.angle=-21*(1-lift)
        father.scaleY=father.scaleY*(.59+.41*lift)
        cart.position=V(father.x-57,father.y+31+lift*6)
        cart.angle=12-16*lift
        if line==2 or line==3 then
            girl.pose(5+lift,1)
            girl.n.angle=-12*(1-lift)
            if line==3 then boy.act(0,math.min(1,t/1.2),1) end
        end
    end
end
function M.new(person,kind,partner,partnerMove)
    local item=prop(person.n,kind)
    return function(t,amount)
        if math.abs(person.lastX-person.x)>2 then item.visible=false;return end
        item.visible=true
        person.actionStart=person.actionStart or t
        local u=math.min(1,(t-person.actionStart)/1.3);
        local facing=partner and (partner.lastX>=person.lastX and 1 or -1) or (person.x<550 and 1 or -1)
        if person.act then person.act(poses[kind] or 1,u,facing) end
        if partner and math.abs(partner.lastX-partner.x)<2 then
            local v=math.min(1,math.max(0,(u-.12)/.88))
            if partner.act then partner.act(partnerMove=="lift" and 0 or 1,v,-facing) end
            if partnerMove=="fall" then
                partner.n.angle=63*v;partner.n.y=partner.n.y-14*v
            elseif partnerMove=="lift" then
                partner.n.angle=-9*math.sin(v*math.pi);partner.n.y=partner.n.y+6*v
            elseif partnerMove=="carry" then
                partner.n.y=partner.n.y+24*v;partner.n.angle=-14*v
            else partner.n.angle=-6*math.sin(v*math.pi) end
        end
        local reach=math.sin(u*math.pi)*amount
        local low=kind=="stone" or kind=="cart" or kind=="shoe"
        person.n.angle=(low and 13 or 5)*reach
        person.n.scaleY=person.n.scaleY*(1-(low and .13 or .045)*reach)
        local level=low and 16 or kind=="boat" and 11 or kind=="lamp" and 61 or 43
        local hand=facing*(13+7*reach)
        if partner and partnerMove=="pass" then
            local target=(partner.n.x-person.n.x)/person.n.scaleX-10*facing
            hand=hand+(target-hand)*u
        end
        item.position=V(hand,level+(low and -6 or 5)*reach)
        item.angle=(kind=="map" or kind=="book") and 15*reach or -5*reach
    end
end
return M
