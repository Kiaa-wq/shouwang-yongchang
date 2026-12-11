local D,V=Dora,Dora.Vec2
return function(hud)
    local node=D.Node();node.y=261;node:addTo(hud.layer)
    local function cut(layer,x,y,w,h,tip,color)
        layer:drawPolygon({V(x,y),V(x+w,y+h),V(x+w+tip,y+h+4),V(x+tip,y+5)},D.Color(color))
    end
    local function label(x,y,size,color)
        local n=D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",size*2,false)
        n.scaleX,n.scaleY=.5,.5;n.position=V(x,y);n.color3=D.Color3(color);n:addTo(node);return n
    end
    local dragon=assert(D.Sprite("Game/assets/images/ui/combo-dragon.png"))
    dragon.scaleX,dragon.scaleY=175/dragon.width,175/dragon.width
    dragon.position=V(0,4);dragon:addTo(node)
    local sparks=D.DrawNode();sparks:addTo(node)
    local echo=label(-17,4,49,0x39291f)
    local number=label(-17,4,49,0xffe6ac)
    local seal=D.DrawNode();seal:addTo(node)
    seal:drawPolygon({V(19,-13),V(46,-10),V(50,24),V(23,21)},D.Color(0xff963f30))
    label(34,13,15,0xffe3bf).text="伤";label(32,-2,15,0xffe3bf).text="害"
    local fuse=D.DrawNode();fuse.position=V(-69,-30);fuse:addTo(node)
    cut(fuse,0,0,121,8,6,0xffffc76b)
    local damage,age,heat=0,0,0
    local function reset() damage=0;node.visible=false end
    local function paint()
        local view=D.View.size
        local scale=math.min(view.width/960,view.height/540)
        if scale>0 then node.x=480+view.width/(2*scale)-175/2-8 end
        node.visible=not hud.open();node.opacity=math.min(1,(2-age)/.24)
        local kick=math.max(0,1-age/.24)^2
        number.scaleX=.5+kick*(.09+.2*heat);number.scaleY=.5+kick*(.16+.2*heat)
        echo.scaleX,echo.scaleY=number.scaleX,number.scaleY
        echo.opacity=.72;echo.x=number.x+1;echo.y=number.y-1.5
        fuse.scaleX=1-age/2
        local tier=damage>=24 and 3 or damage>=12 and 2 or 1
        sparks:clear()
        local t=math.min(1,age/(.36+tier*.09))
        if t<1 then
            sparks.opacity=(1-t)^1.3
            for i=1,7+tier*3+math.floor(heat*12) do
                local a=i*2.39996+damage*.72
                local dx,dy=math.cos(a),math.sin(a)
                local r=16+(1-(1-t)^2)*(22+(i%5)*7+tier*3+math.floor(heat*12))
                local x,y=-24+dx*r*1.32,5+dy*r*.85-13*t*t
                local length=3+(i%4)*2+heat*10
                sparks:drawSegment(V(x,y),V(x+dx*length,y+dy*length),.65+(i%3)*.25,D.Color(i%3==0 and 0xffff7843 or 0xffffd890))
            end
        end
    end
    reset()
    node:schedule(function(dt)
        if damage>0 then
            age=age+dt
            if age>=2 then reset() else paint() end
        end
        return false
    end)
    return {reset=reset,hit=function(amount)
        if amount<=0 then return end
        damage=damage+amount
        age,heat=0,damage/(damage+14)
        number.text=tostring(math.floor(damage+0.5));echo.text=number.text
        number.color3=D.Color3(damage>=24 and 0xffffefc4 or damage>=12 and 0xffffac60 or 0xffffdd9a)
        paint()
    end}
end
