local sprites={}
Dora={
    Sprite=function(path)
        local file=assert(io.open(path,"rb"),path); file:close()
        assert(path:find("/characters/chen/",1,true))
        local sprite={path=path,addTo=function() end}
        sprites[#sprites+1]=sprite
        return sprite
    end,
    Vec2=function(x,y) return {x=x,y=y} end,
    Size=function(w,h) return {width=w,height=h} end,
    Rect=function(x,y,w,h) return {x=x,y=y,width=w,height=h} end,
}
local art=require("Game.hero-art")
local gear={{},{},{},{},{},{}}
local quiver,ammo={},{}
local draw=art.renderer({},function(actor)
    if gear[actor.w] then gear[actor.w].visible=true end
    quiver.visible=true
    ammo.visible=true
end,{gear=gear,quiver=quiver,heldAmmo={ammo},stringInk={clear=function() end}})

local function check(actor,name,index,width,height,columns)
    draw(actor,0)
    local visible
    for _,sprite in ipairs(sprites) do
        if sprite.visible then
            assert(not visible)
            visible=sprite
        end
    end
    assert(visible and visible.path:sub(-#name)==name)
    assert(visible.textureRect.x==index%columns*width and visible.textureRect.y==index//columns*height)
    assert(visible.scaleX*actor.dir>0)
    assert(not quiver.visible and not ammo.visible)
    if gear[actor.w] then assert(gear[actor.w].visible==(actor.dropped~=nil)) end
end

local directories={[1]="bow",[3]="spear",[4]="dadao",[6]="handgonne"}
for _,weapon in ipairs({0,1,3,4,6}) do
    for _,dir in ipairs({-1,1}) do
        local actor={x=100,dir=dir,grounded=true,w=weapon,state="idle",t=0}
        local function pose(clip,frame,unarmed,base)
            if weapon==0 then check(actor,unarmed..".png",(base or 0)+frame,256,216,8)
            else check(actor,directories[weapon].."/"..clip..".png",frame,512,384,4) end
        end
        pose("idle",0,"movement")
        actor.state="light";actor.move={time=.8}
        pose(weapon==3 and "thrust" or "attack",0,"punch")
        actor.state="idle";actor.move=nil;actor.frameMoving=true
        for _,start in ipairs({32,40}) do
            actor.runDir=start==40 and dir or nil
            for i=0,7 do
                actor.framePhase=(i+.25)/8
                pose(start==40 and "run" or "walk",i,"movement",start)
            end
        end
        actor.grounded=false
        pose("hop",0,"jump-up")
        actor.jumpForward=true
        pose("leap",0,"jump-forward")
        actor.grounded=true;actor.state="dodge";actor.t=.21
        pose("dodge",4,"dodge")
        actor.state="guard";actor.guardBlend=1
        pose("guard",4,"guard-unarmed")
        actor.state="down";actor.fallTime=.8
        if weapon==0 then check(actor,"death-unarmed.png",5,320,216,8)
        else
            check(actor,"reactions.png",11,300,216,4)
            actor.impactSide=1;actor.dropped={}
            check(actor,"reactions-rear.png",11,300,216,4)
        end
    end
end
print("Six equipment states passed pose, gait, facing and knockdown checks")
