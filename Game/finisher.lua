local D,V=Dora,Dora.Vec2
local F={}
function F.stop()
    if F.node then F.node:removeFromParent();F.node=nil end
end
function F.start(world,player,enemy,weapon)
    if F.node then return end
    local n=D.Node()
    n:addTo(world,10000)
    F.node=n
    local function sprite(name,order)
        local s=assert(D.Sprite("Game/assets/images/characters/finisher/"..name..".png"))
        s:addTo(n,order)
        return s
    end
    local black=D.DrawNode();black:addTo(n)
    local death=sprite(enemy.kind,1)
    local kind=({[0]="unarmed",[1]="bow",[3]="spear",[6]="handgonne"})[weapon]
    local hero=sprite(kind and kind.."-hit" or "hero",2)
    local stand=sprite(kind and kind.."-stand" or "stand",2)
    local light=D.DrawNode();light:addTo(n,3)
    local function cel(s,k,cols,w,h)
        s.textureRect=D.Rect(k%cols*w,k//cols*h,w,h)
        s.size=D.Size(w,h)
    end
    F.time=0
    F.frame=function(dt)
        F.time=F.time+dt
        local t=F.time
        local size=D.View.size
        local scale=math.min(size.width/960,size.height/540)
        local function quad(draw,x,y,w,h,color)
            draw:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},D.Color(color))
        end
        black:clear()
        quad(black,player.x-2*size.width/scale,-size.height/scale,4*size.width/scale,3*size.height/scale,0xff000000)
        local k=math.max(0,math.min(15,math.floor((t-.4)/.1)))
        cel(death,k,8,384,320)
        death.anchor=V(.5,6/160);death.position=V(enemy.x,90+(enemy.leapHeight or 0))
        death.scaleX=.5*enemy.dir;death.scaleY=.5
        if kind=="unarmed" then cel(hero,math.min(7,4+math.floor(t*3)),8,256,216)
        else cel(hero,math.min(15,9+math.floor(math.max(0,t-1.8)/.18)),4,512,384) end
        if not kind then cel(stand,0,4,512,384) end
        for _,s in ipairs({hero,stand}) do
            s.anchor=V(.5,8/s.height);s.position=V(player.x,90+(player.alt or 0));s.scaleX=.5*player.dir;s.scaleY=.5
        end
        hero.visible=t<2.85;stand.visible=not hero.visible
        light.position=V(enemy.x,145);light.scaleX=player.dir*.5;light.scaleY=.5
        light:clear()
        local fade=math.min(1,math.max(0,(t-.21)/.68))
        if fade<1 and not kind then
            light:drawPolygon({V(-247+184*fade,82-63*fade),V(0,0),V(182-106*fade,-65+37*fade),V(0,-4)},D.Color(math.floor(255*(1-fade))*0x1000000+0xffffff))
        end
        local opacity=math.min(1,math.max(0,(3.65-t)/.8))
        black.opacity=opacity;hero.opacity=opacity;stand.opacity=opacity;death.opacity=opacity
        if t>=3.65 then F.stop() end
    end
    F.frame(0)
end
return F
