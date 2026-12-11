local D,V=Dora,Dora.Vec2
local base="Game/assets/images/"
local villagers="characters/villagers/"
local paired={[2]="chen-asang",[3]="chen-father",[8]="town-resident",[9]="shelter-child",[12]="coast-fisher",[14]="wang-xiaoqi",[4]="wang-pei",[5]="wang-de",[6]="wang-shugao",[10]="town-sentry",[13]="child-mother"}
return function(parent,x,y,id,speaking,still,initialFacing)
    local file,w,h,cols,frames,height,foot,step
    if paired[id] then
        file=villagers..paired[id]..(speaking and "-talk.png" or "-watch.png")
        w,h,cols,frames,height,foot=320,320,4,16,id==9 and 64 or id==2 and 78 or 90,10
    elseif id==1 then
        file="characters/chen/movement.png"
        w,h,cols,frames,height,foot=256,216,8,32,94,8
    elseif id==7 or id==11 then
        file="characters/raider/hd/"..(id==7 and "boss" or "saber").."/0.png"
        w,h,cols,frames,height,foot=384,320,8,16,88,12
    elseif id==8 or id==12 then
        file=villagers..(id==12 and "villager-2.png" or "villager-1.png");height=75
    elseif id==9 then
        file="story/special-4.png";height=57
    else
        file="story/"..(speaking and "speak-" or "pose-")..id..".png";height=76
    end
    local sprite=assert(D.Sprite(base..file),file)
    local scale=id==11 and height/192 or height/(h or sprite.height)
    sprite.anchor=V(.5,foot and foot/h or 0)
    local actor=D.Node()
    actor.position=V(x,y);actor:addTo(parent);sprite:addTo(actor)
    sprite.scaleX,sprite.scaleY=(initialFacing or 1)*scale,scale
    local age=0
    step=id==1 and .10 or speaking and .17 or .20
    local function animate(dt)
        age=age+dt
        if frames then
            local f=math.floor(age/step)%frames
            sprite.textureRect=D.Rect(f%cols*w,f//cols*h,w,h)
            sprite.size=D.Size(w,h)
        else
            sprite.scaleY=scale*(1+.009*math.sin(age*(speaking and 3 or 2)+id))
        end
        return false
    end
    local walkFile=paired[id] and villagers..paired[id].."-walk.png"
    if id==1 then walkFile="characters/chen/story-walk.png" end
    if id==7 or id==11 then walkFile="characters/raider/"..(id==7 and "boss" or "saber").."-walk.png" end
    local walkSprite,walking,phase=nil,false,0
    local facing=initialFacing or 1
    local function move(distance,totalDistance)
        if not walkFile then return end
        if math.abs(distance)<.001 then
            if walking then
                walking=false
                walkSprite.visible=false
                sprite.visible=true
                sprite.anchor=V(.5,foot/h)
                sprite.scaleX,sprite.scaleY=facing*scale,scale
                animate(0)
            end
            return
        end
        if not walkSprite then
            walkSprite=assert(D.Sprite(base..walkFile),walkFile);walkSprite:addTo(actor)
        end
        if not walking then sprite.visible=false;walkSprite.visible=true;walking=true;phase=0 end
        local stride=(id==1 and 112*.96*scale or height*.52)
        phase=totalDistance and (totalDistance/stride)%1 or (phase+math.abs(distance)/stride)%1
        facing=distance<0 and -1 or 1
        if id==1 then
            local f=math.floor(phase*16)
            walkSprite.textureRect=D.Rect(f%cols*w,f//cols*h,w,h)
            walkSprite.size=D.Size(w,h)
            walkSprite.anchor=V(.5,foot/h)
            walkSprite.scaleX,walkSprite.scaleY=facing*scale,scale
            return
        end
        local f=math.floor(phase*16)
        walkSprite.textureRect=D.Rect(f%4*320,f//4*320,320,320)
        walkSprite.size=D.Size(320,320)
        walkSprite.anchor=V(.5,10/320)
        local walkScale=height/320
        if id==11 then walkScale=height/252 elseif id==7 then walkScale=scale*192/284 end
        walkSprite.scaleX,walkSprite.scaleY=distance<0 and -walkScale or walkScale,walkScale
    end
    animate(0)
    if not still then sprite:schedule(function(dt) if not walking then animate(dt) end return false end) end
    local work
    local function pose(frame,dir)
        if not work then
            local file=id==1 and "characters/chen/salt-work-motion.png" or villagers.."asang-salt-work-motion.png"
            work=assert(D.Sprite(base..file));work:addTo(actor);work.anchor=V(.5,10/448)
        end
        sprite.visible=false
        if walkSprite then walkSprite.visible=false end
        work.textureRect=D.Rect((math.floor(frame*4+.5)%8)*240,(math.floor(frame*4+.5)//8)*280,240,280)
        work.size=D.Size(240,280)
        work.scaleY=height/(365*280/448);work.scaleX=dir*work.scaleY
    end
    local acting
    local function act(row,phase,dir)
        if id==2 and row==4 then
            if not acting then
                acting=assert(D.Sprite(base.."story/asang-gunwale.png"))
                acting.anchor=V(.73,3/240);acting:addTo(actor)
            end
            sprite.visible=false
            if walkSprite then walkSprite.visible=false end
            acting.textureRect=D.Rect(math.min(3,math.floor(phase*4))*240,0,240,240)
            acting.size=D.Size(240,240)
            acting.scaleX=height*.87/220;acting.scaleY=acting.scaleX
            return
        end
        if id~=1 then return end
        if not acting then
            acting=assert(D.Sprite(base.."characters/chen/story-performance.png"))
            acting:addTo(actor);acting.anchor=V(.5,8/312)
            acting.scaleY=scale*196/300
        end
        sprite.visible=false
        if walkSprite then walkSprite.visible=false end
        acting.textureRect=D.Rect(math.min(3,math.floor(phase*4))*256,row*312,256,312)
        acting.size=D.Size(256,312);acting.scaleX=dir*acting.scaleY
    end
    return actor,move,pose,act
end
