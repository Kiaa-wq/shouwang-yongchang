local D,V=Dora,Dora.Vec2
local base="Game/assets/images/story/warehouse-"
local function ease(t,a,b)
    local u=math.max(0,math.min(1,(t-a)/(b-a)))
    return u*u*(3-2*u)
end
return function(layer,bg,line)
    local function image(name,order)
        local n=assert(D.Sprite(base..name))
        n.order=order;n:addTo(layer)
        return n
    end
    bg.order=-5
    local rose,gold=image("rose.jpg",-4),image("gold.jpg",-3)
    local sun=D.DrawNode();sun.order=-2;sun:addTo(layer)
    local desk=image("table.png",1)
    local ledgers={image("ledger.png",2),image("ledger.png",2)}
    ledgers[2].color3=D.Color3(0xdcc8a9)
    local function actorSheet(name)
        local n=assert(D.Sprite("Game/assets/images/story/register-"..name..".png"))
        n:addTo(layer);n.anchor=V(.5,5/240);return n
    end
    local son=line>=4 and line<=9 and actorSheet((line==4 or line==6) and "look" or "press")
    local father=(line==7 or line==8) and actorSheet("scribe")
    local seal=line==9 and D.DrawNode()
    if seal then seal:addTo(layer);seal.order=3 end
    local function show(n,person,frame,height,z)
        person.n.visible=false
        n.textureRect=D.Rect(frame*256,0,256,240);n.size=D.Size(256,240)
        n.position=person.n.position;n.scaleX=height*z/220;n.scaleY=n.scaleX
    end
    return function(clock,t,people)
        for _,n in ipairs({rose,gold}) do
            n.position=bg.position;n.scaleX=bg.scaleX;n.scaleY=bg.scaleY
        end
        rose.opacity=ease(clock,0,6);gold.opacity=ease(clock,5,14)
        local z=bg.width*bg.scaleX/960
        local function point(x,y)return V(bg.x+(x-480)*z,bg.y+(y-270)*z) end
        -- Clip the rising disk at the sea horizon.
        local horizon=253
        local cy=horizon-9+32*ease(clock,2,14)
        sun:clear()
        local points={}
        for i=0,64 do
            local a=i*math.pi/32
            points[#points+1]=point(733+8*math.cos(a),math.max(horizon,cy+8*math.sin(a)))
        end
        if cy+8>horizon then sun:drawPolygon(points,D.Color(0xffffd29a)) end
        local y=people[1].y
        local function place(n,x,h,w,height)
            n.position=point(x,y+h);n.scaleX=w*z/n.width;n.scaleY=height*z/n.height
        end
        place(desk,419,18,139,38)
        for i,n in ipairs(ledgers) do
            local u=line<3 and 0 or line>3 and 1 or ease(t,(i-1)*1.25+1.65,(i-1)*1.25+4.25)
            place(n,(i==1 and 433 or 458)-51*u,37+(i-1)*3,25,10)
        end
        if line==3 then
            people[3].n.angle=-5-3*math.sin(math.pi*ease(t,1.6,5.6))
        end
        if son then
            local frame=line==7 and 1 or line==8 and 0 or math.min(3,math.floor(ease(t,.2,2.1)*4))
            show(son,people[1],frame,85,z)
        end
        if father then
            local frame=line==8 and math.min(3,math.floor(t/.5)) or (t<2 and math.floor(t/.32)%3 or 2)
            show(father,people[3],frame,80,z)
        end
        if seal and t>=1.15 then
            seal:clear();seal:drawDot(point(388,y+38),1.5*z,D.Color(0xff923b2b))
        end
    end
end
