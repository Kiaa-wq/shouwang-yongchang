local D = Dora
local HeroArt = {}
local tips=require("Game.spear-tips")
local muzzles=require("Game.weapon-muzzles")
function HeroArt.spearClip(m)
    return m.air and "air" or m.sweepTrail and "sweep" or m.lunge and "lunge"
        or m.rising and "lift" or m.press and "slam" or m.name=="上刺" and "rising"
        or m.name=="绕身横扫" and "waist-turn" or m.name=="下刺" and "press" or "thrust"
end
-- Relative to the standing character, measured without the weapon silhouette.
-- Apply one multiplier per sequence to keep its gait and airborne poses intact.
local modelScale={

    ["handgonne/dodge"]=.96,
    ["handgonne/run"]=.915,
    ["dadao/air"]=1.07,
    ["dadao/hop"]=1.07,
    ["dadao/run"]=.94,
    ["dadao/special"]=.85,
}
local spearPoseScale={

}
local function spearScale(clip,cel)
    if clip=="lunge" then return .94 end
    local scales=spearPoseScale[clip]
    return scales and scales[cel] or 1
end
local spearAtlasScale=.5
HeroArt.lungeScale=spearAtlasScale*spearScale("lunge")
function HeroArt.spearEnd(actor, phase)
    local clip=HeroArt.spearClip(actor.move)
    local track=tips[clip]
    local index=math.max(1,math.min(#track,1+math.floor(phase*#track)))
    local tip=track[index]
    local scale=spearScale(clip,index)*(modelScale["spear/"..clip] or 1)
    return tip[1]*scale,tip[2]*scale+(actor.alt or 0),tip[3]
end
function HeroArt.spearFlash(actor,phase,ink)
    local m=actor.move
    if m.iceDragon or m.name=="绕身横扫" then return end
    local start,finish=m.tailStart or m.start,m.tailEnd or m.contact+.17
    if phase<=start or phase>=finish then return end
    local x,y,slope=HeroArt.spearEnd(actor,phase)
    local pulse=math.sin(math.pi*(phase-start)/(finish-start))
    local norm=math.sqrt(1+slope*slope)
    local function point(back,offset)
        return D.Vec2(actor.x+actor.dir*(x-(back-offset*slope)/norm),
            90+y+(back*slope+offset)/norm)
    end
    for _,side in ipairs({-1,1}) do
        local tip,bend=point(1,0),point(11,side*3*pulse)
        ink:drawPolygon({tip,bend,point(26,side*2*pulse)},D.Color(0x98eca653))
        ink:drawSegment(tip,bend,.55,D.Color(0xfffcebc0))
    end
end
function HeroArt.attackAvailable(weapon)
    return weapon==0 or weapon==1 or weapon==3 or weapon==4 or weapon==6
end
local art = "Game/assets/images/characters/chen/"
local width, height, columns = 256, 216, 8
local run = {first=48,count=12,stride=177.5}

local function setCel(atlas, index)
    if atlas.index==index then return end
    atlas.sprite.textureRect=D.Rect(index%atlas.columns*atlas.width,index//atlas.columns*atlas.height,
        atlas.width,atlas.height)
    atlas.sprite.size=atlas.size
    atlas.index=index
end
-- Contact spans on the soles, in pixels from the left of each walk cell.
local walkContacts = {
    {86,99,135,141}, {120,146}, {107,134}, {96,123},
    {87,110}, {87,103}, {80,92}, {77,91,136,138},
    {71,82,125,150}, {108,135}, {98,125}, {94,121},
    {86,113}, {90,117}, {95,108}, {89,102,134,138}
}


function HeroArt.advance(actor, distance, running)
    actor.frameMoving = distance > .0001
    local stride=(actor.w==0 or actor.dropped) and 142 or (running and run.stride/1.05 or run.stride)
    actor.framePhase = ((actor.framePhase or 0) + distance / stride) % 1
end

local function reactionFrame(actor)
    if actor.state == "down" then
        local t = actor.fallTime or 0
        if t < .11 then return 2 end
        if t < .29 then return 8 end
        if t < .51 then return 9 end
        if t < .74 then return 10 end
        return 11
    end
    if actor.state == "hurt" then
        local t = actor.t
        if actor.crashT then
            if t < .14 then return 5 end
            if t < .47 then return 6 end
            if t < .74 then return 7 end
        else
            if t < .075 then return 1 end
            if t < .20 then return 2 end
            if t < .28 then return 1 end
        end
        return 3
    end
end

function HeroArt.groundShadow(draw, actor, y, walkFrame)
    local x = actor.x
    if not walkFrame then
        draw(x - 17, y, x + 17, y, 2.5, 0x66363231)
        return
    end
    draw(x - 17, y, x + 17, y, 2, 0x24363231)
    local contact = walkContacts[walkFrame]
    local scale = .5 * actor.dir
    for i = 1, #contact, 2 do
        local from = x + (contact[i] - width / 2) * scale
        local to = x + (contact[i + 1] - width / 2) * scale
        draw(from, y - .35, to, y - .35, 1.4, 0x79363231)
    end
end

local function jumpFrame(actor)
    if actor.grounded then
        local progress=1-actor.land/(actor.landDuration or .16)
        return 12+math.min(3,math.max(0,math.floor(progress*4)))
    end
    local takeoff=actor.takeoff or 540
    local flight=((actor.airTime or 0)*1000)/(2*math.max(1,takeoff))
    return math.min(11,math.max(0,math.floor(flight*12)))
end

-- The station uses the same unarmed stride, takeoff and landing cels as combat.
function HeroArt.townWalker(parent)
    local root=D.Node();root:addTo(parent,5)
    local clips={}
    local last
    local function draw(actor,distance)
        HeroArt.advance(actor,math.abs(distance),false)
        local name,index="standing/unarmed",0
        if not actor.grounded or actor.land>0 then
            name=actor.jumpForward and "jump-forward" or "jump-up"
            index=jumpFrame(actor)
        elseif actor.frameMoving then
            name="movement";index=run.first+math.floor(actor.framePhase*run.count)
        end
        local clip=clips[name]
        if not clip then
            local idle=name=="standing/unarmed"
            local w,h=idle and 320 or width,idle and 240 or height
            local sprite=assert(D.Sprite(art..name..".png"));sprite:addTo(root)
            sprite.anchor=D.Vec2(.5,8/h)
            clip={sprite=sprite,width=w,height=h,size=D.Size(w,h),columns=idle and 1 or columns}
            clips[name]=clip
        end
        if last~=clip and last then last.sprite.visible=false end
        last=clip;setCel(clip,index);clip.sprite.visible=true
        clip.sprite.scaleX,clip.sprite.scaleY=.45*actor.dir,.45
        root.position=D.Vec2(actor.x,68+actor.alt)
    end
    return draw
end

function HeroArt.renderer(parent, updateWeaponPose, props)
    local function loadAtlas(name, w, h, cols, scale, foot)
        return {name=name,width=w,height=h,columns=cols,scale=scale,size=D.Size(w,h),foot=foot}
    end
    local function materialize(atlas, existingLayer)
        local sprite=assert(D.Sprite(art..atlas.name..".png"),atlas.name)
        sprite.anchor=D.Vec2(atlas.anchorX or .5,atlas.foot/atlas.height)
        local layer=existingLayer or D.Node()
        if not existingLayer then layer:addTo(parent) end
        sprite:addTo(layer);atlas.sprite=sprite
    end
    local movement=loadAtlas("movement",width,height,columns,.5,8)
    local spear={}
    for _,clip in ipairs({"idle","run","thrust","waist-turn","rising","press","lift","slam","lunge","sweep","air","hop","leap","dodge","hurt"}) do
        spear[clip]=loadAtlas("spear/"..clip,512,384,4,spearAtlasScale,8)
    end
    local dirs={[1]="bow",[4]="dadao",[6]="handgonne"}
    local standing={}
    local inkCut=loadAtlas("dadao/ink-cut",512,384,2,.38,8)
    for id,name in pairs({[0]="unarmed",[3]="spear",[1]="bow",[4]="dadao",[6]="handgonne"}) do
        standing[id]=loadAtlas("standing/"..name,320,id==3 and 320 or 240,1,.5,8)
    end
    local weapons={[3]=spear}
    local function getClip(id,clip)
        local clips=weapons[id] or {}
        weapons[id]=clips
        if not clips[clip] then clips[clip]=loadAtlas(dirs[id].."/"..clip,512,384,4,.5,8) end
        return clips[clip]
    end
    local punch=loadAtlas("punch",width,height,columns,.5,8)
    local punchRun=loadAtlas("punch-run",width,height,columns,.5,8)
    local punchAir=loadAtlas("punch-air",width,height,columns,.5,8)
    local hurt=loadAtlas("hurt-unarmed",width,height,columns,.5,8)
    local death=loadAtlas("death-unarmed",320,height,columns,.5,8)
    death.anchorX=130/320
    local jumpUp=loadAtlas("jump-up",width,height,columns,.5,8)
    local jumpForward=loadAtlas("jump-forward",width,height,columns,.5,8)
    local front=loadAtlas("reactions",300,height,4,.5,8)
    local rear=loadAtlas("reactions-rear",300,height,4,.5,8)
    local dodge=loadAtlas("dodge",width,height,columns,.5,8)
    local extra={}
    for _,key in ipairs({"upper","lower","stride","rear"}) do
        local tall=key=="upper" or key=="lower" or key=="rear"
        extra[key]=loadAtlas("unarmed-"..key,tall and 320 or width,tall and 320 or height,4,.5,8)
    end
    local opener=loadAtlas("dadao/combo-effects/combo-1-selected",640,416,4,.5,40)
    opener.anchorX=.4
    local sunSlash=loadAtlas("dadao/combo-effects/lieyang-pojun",600,330,4,.5,59)
    sunSlash.anchorX=48/600
    local runCut=require("Game.run-cut-fx")()
    local runTwo=require("Game.run-cut-fx")(true)
    local airFrost=require("Game.spear-air-frost")()
    local lungeFrost=require("Game.spear-lunge-frost")(parent)
    local cold=require("Game.cold-spear")()
    local echoPool={}
    local function spearEchoes(actor,source)
        local event=actor.state=="light" and actor.hit and actor.hit.martial
        local lanes=event and event.visualTime==actor.t and event.visualLanes
        local count=0
        if source and lanes then
            local cell=source.textureRect
            local scale=source.scaleX*event.scale
            local origin=actor.x+(source.x-actor.x)*event.scale
            local anchor=source.anchor.x*source.width
            for _,lane in ipairs(lanes) do
                local a=anchor+(lane.ax-origin)/scale
                local b=anchor+(lane.bx-origin)/scale
                local left=math.max(0,math.floor(math.min(a,b)))
                local right=math.min(source.width,math.ceil(math.max(a,b)))
                if right>left then
                    count=count+1
                    local s=echoPool[count]
                    if s and s.texture~=source.texture then s:removeFromParent();s=nil end
                    if not s then
                        s=D.Sprite(source.texture);s:addTo(source.parent);s.tag="martial-spear-edge"
                        echoPool[count]=s
                    end
                    s.textureRect=D.Rect(cell.x+left,cell.y,right-left,source.height)
                    s.size=D.Size(right-left,source.height)
                    s.anchor=D.Vec2(0,source.anchor.y)
                    s.scaleX,s.scaleY=scale,source.scaleY
                    s.position=D.Vec2(origin+(left-anchor)*scale,source.y+lane.offset)
                    s.order=source.order-1;s.opacity=.85;s.visible=true
                end
            end
        end
        for i=count+1,#echoPool do echoPool[i].visible=false end
    end
    local chargeCut=require("Game.charge-cut")()
    local chargePalette=require("Game.charge-cut-palette")
    local groundRift=loadAtlas("dadao/air-ground-rift",512,224,4,.5,25)
    local airSlash,riftTime,riftHits,riftOwner
    local visible
    local echoes={}
    local echoAtlases,echoTimes={},{}
    local lastEchoTime,lastEchoX,echoSlot
    return function(actor,clock)
        local slashFrame
        local index=reactionFrame(actor)
        local atlas,walkFrame,muzzle,flipHeight
        local armed=actor.w==3 or dirs[actor.w]
        if actor.w==1 and actor.state=="down" and not actor.dropped then
            atlas=getClip(1,"death")
            index=math.min(15,math.floor((actor.fallTime or 0)*16/1.12))
        elseif armed and not actor.dropped and actor.state=="hurt" and not actor.crashT then
            atlas=getClip(actor.w,"hurt")
            local count=(actor.w==1 or actor.w==6) and 16 or 8
            index=math.min(count-1,math.floor(actor.t*count/.44))
        elseif armed and not actor.dropped and not index then
            local clip,phase="idle",0
            local m=actor.move
            
            if actor.w~=3 and (actor.state=="light" or actor.state=="special" or actor.state=="brace") then
                clip=actor.weaponAction or "attack"
                if actor.state=="special" or actor.state=="brace" then clip="special" end
                if actor.w==4 and actor.state=="special" and m and m.spin then clip="ink-cut" end
                if actor.w==4 and m and m.air then clip="air" end
                
                local duration=m and m.time or (actor.shotDuration or .8)
                phase=actor.t/duration
                -- The muzzle and recoil enter on the release cel, even during a long reload.
                if (actor.w==1) and (clip=="attack" or clip=="lunge" or clip=="air") then
                    local release=actor.shotWind
                    local contact=actor.w==1 and clip=="attack" and 7/16 or .5
                    if actor.t<release then phase=contact*actor.t/release
                    else phase=contact+(1-contact)*(actor.t-release)/(duration-release) end
                elseif actor.w==6 and (clip=="attack" or clip=="lunge" or clip=="air") then
                    local release=actor.shotWind
                    local contact=clip=="attack" and .375 or .5
                    if actor.t<release then phase=contact*actor.t/release
                    else phase=contact+(1-contact)*(actor.t-release)/(duration-release) end
                elseif actor.w==4 and (clip=="attack" or clip=="lunge") then
                    -- Hold the wind-up, then read the diagonal cut in a short burst.
                    if phase<.32 then phase=phase*.78
                    elseif phase<.46 then phase=.25+(phase-.32)*2.68
                    else phase=.625+(phase-.46)*.375/.54 end
                end
            elseif m then
                clip,phase=HeroArt.spearClip(m),actor.t/m.time
            elseif actor.state=="dodge" then
                clip,phase="dodge",actor.t/.40
            elseif not actor.grounded or (actor.land or 0)>0 then
                clip=actor.jumpForward and "leap" or "hop"
                phase=actor.grounded and (1-actor.land/(actor.landDuration or .16)*.24)
                    or math.min(.74,(actor.airTime or 0)/.9)
            elseif actor.frameMoving then
                clip,phase="run",actor.framePhase or 0
            end
            local ranged=actor.w==1 or actor.w==6
            local sixteen=clip=="idle" or clip=="run" or ranged
                or actor.w==3 and (clip=="air" or clip=="lift" or clip=="sweep" or clip=="thrust" or clip=="rising" or clip=="press")
                or actor.w==4 and (clip=="dodge" or clip=="attack" or clip=="diagonal")
            local count=clip=="waist-turn" and 12 or sixteen and 16 or 8
            if (actor.w==1 or actor.w==3 or actor.w==4 or actor.w==6) and clip=="run" then count=12 end
            
            if actor.w==4 and actor.state=="light" and clip=="attack" then
                clip=actor.combo==2 and "combo-2" or "combo-1"
            end
            if actor.w==4 and clip=="air" and m and m.air then clip="air-black-gold" end
            atlas=clip=="idle" and standing[actor.w] or (clip=="ink-cut" and inkCut or getClip(actor.w,clip))
            if actor.w==4 and actor.state=="light" and actor.grounded and not actor.resumeRun then
                if clip=="combo-1" then atlas=opener
                elseif clip=="combo-2" or (clip=="diagonal" and actor.combo==2) then
                    atlas=getClip(4,"combo-2")
                    slashFrame=math.max(0,math.min(31,math.floor(phase*32)))
                end
            end
            index=clip=="idle" and 0 or math.max(0,math.min(count-1,math.floor(phase*count)))
            if actor.w==3 and (clip=="hop" or clip=="leap") then index=jumpFrame(actor) end
            if clip=="ink-cut" then index=phase<.44 and 0 or 1 end
            local track=dirs[actor.w] and muzzles[dirs[actor.w].."/"..clip]
            muzzle=track and track[index+1]
            local ratio=modelScale[atlas.name]
            if muzzle and ratio then
                muzzle={128+(muzzle[1]-128)*ratio,208+(muzzle[2]-208)*ratio,muzzle[3]}
            end
            if clip=="special" and (actor.w==1 or actor.w==6) then
                flipHeight=30*math.sin(math.pi*math.max(0,math.min(1,(phase-.21)/.62)))
            end
        elseif (actor.w==0 or actor.w==1) and actor.state=="down" then
            atlas=death
            local t=actor.fallTime or 0
            index=0
            for _,threshold in ipairs({.10,.23,.38,.65,.77,.88,.98}) do
                if t>=threshold then index=index+1 end
            end
        elseif actor.w==0 and actor.state=="hurt" then
            atlas=hurt
            index=math.min(7,math.floor(actor.t*8/(actor.crashT and .9 or .44)))
        elseif actor.w==0 and actor.state=="light" then
            atlas=actor.punchKind=="air" and punchAir or actor.punchKind=="run" and punchRun or extra[actor.punchKind] or punch
            local count=(atlas==punchAir or atlas==punchRun) and 8 or 16
            index=math.min(count-1,math.floor(actor.t*count/.64))
        elseif index then
            atlas=(actor.impactSide or -1)>0 and rear or front
        elseif actor.state=="dodge" then
            atlas=dodge
            index=math.min(7,math.floor(actor.t/.40*8))
        elseif actor.w==0 and (not actor.grounded or (actor.land or 0)>0) then
            atlas=actor.jumpForward and jumpForward or jumpUp
            index=jumpFrame(actor)
        end
        if not atlas then
            atlas=movement
            local moving=actor.state=="idle" and actor.grounded and (actor.land or 0)<=0
                and actor.frameMoving
            if moving then
                index=run.first+math.floor((actor.framePhase or 0)*run.count)
            else
                atlas,index=standing[0],0
            end
        end

        -- Weapon timing and dropped props still use the scene's equipment logic.
        updateWeaponPose(actor,true,walkFrame,nil,muzzle)
        if visible and visible~=atlas then visible.sprite.visible=false end
        if not atlas.sprite then materialize(atlas) end
        setCel(atlas,index)
        local sprite=atlas.sprite
        sprite.position=D.Vec2(actor.x,90+(actor.alt or 0)+(flipHeight or 0))
        local scale=atlas.scale*(modelScale[atlas.name] or 1)
        if actor.w==3 then
            if actor.move then scale=scale*spearScale(HeroArt.spearClip(actor.move),index+1) end

        end
        sprite.scaleX,sprite.scaleY=actor.dir*scale,scale
        sprite.visible=true
        local function contact(key,cel,node)
            if props.bladeContact and actor.w==4 and actor.move then
                props.bladeContact(key,cel,node,actor.hit,actor.state=="special" and 5 or 4)
            end
        end
        if atlas==opener then contact("opener",index,sprite)
        elseif atlas.name=="dadao/air-black-gold" then contact("air",index,sprite) end
        runTwo(sprite,actor.resumeRun and actor.grounded and atlas.name=="dadao/combo-2" and index or nil,clock,contact)
        runCut(sprite,actor.resumeRun and actor.grounded and atlas.name=="dadao/combo-1" and index or nil,clock,contact)
        local airEdge=airFrost(actor,sprite,index,clock,atlas.name=="spear/air" and actor.move and actor.move.air,props.spearContact)
        lungeFrost(sprite,actor.w==3 and actor.move and actor.move.iceDragon and atlas.name=="spear/lunge" and index or nil,actor,clock)
        local edge=cold(actor,sprite,index,props.spearContact)
        spearEchoes(actor,edge or airEdge)
        chargeCut(sprite,atlas==inkCut and actor.t/actor.move.time,contact)
        if slashFrame then
            if not sunSlash.sprite then materialize(sunSlash,sprite.parent) end
            local effect=sunSlash.sprite
            setCel(sunSlash,slashFrame)
            effect.position=sprite.position
            effect.scaleX,effect.scaleY=sprite.scaleX,sprite.scaleY
            effect.order=sprite.order-1
            effect.visible=true
            contact("second",slashFrame,effect)
        elseif sunSlash.sprite then sunSlash.sprite.visible=false end
        if actor.grounded and airSlash and riftOwner==actor then
            riftHits=airSlash
            if not groundRift.sprite then materialize(groundRift) end
            local effect=groundRift.sprite
            effect.position=D.Vec2(actor.x+actor.dir*52,90)
            effect.scaleX,effect.scaleY=actor.dir*.5,.5
            effect.order=sprite.order-1
            riftTime=clock
        end
        airSlash=not actor.grounded and atlas.name=="dadao/air-black-gold" and index>=2 and actor.hit
        if airSlash then riftOwner=actor end
        if riftTime then
            local frame=math.floor(math.max(0,clock-riftTime)*24)
            groundRift.sprite.visible=frame<20
            if frame<20 then
                setCel(groundRift,frame)
                if props.bladeContact and riftOwner==actor then props.bladeContact("rift",frame,groundRift.sprite,riftHits,4) end
            else riftTime=nil end
        end
        -- Sample the moving portion of the heavy blade U slash.
        local slashing=atlas==inkCut and actor.move and actor.t/actor.move.time<.76 and actor.t/actor.move.time>=.12
        if slashing and (not lastEchoTime or (actor.t-lastEchoTime>=.045 and math.abs(actor.x-lastEchoX)>=15)) then
            lastEchoTime=actor.t
            lastEchoX=actor.x
            echoSlot=(echoSlot or 0)%3+1
            local slot=echoSlot
            local echo=echoes[slot]
            if echoAtlases[slot]~=atlas then
                if echo then echo:removeFromParent() end
                echo=D.Sprite(art.."dadao/"..chargePalette.echo..".png")
                echoAtlases[slot]=atlas
                echo:addTo(sprite.parent)
                echoes[slot]=echo
            end
            echo.textureRect=sprite.textureRect
            echo.size=atlas.size
            echo.anchor=sprite.anchor
            echo.position=sprite.position
            echo.scaleX,echo.scaleY=sprite.scaleX,sprite.scaleY
            echo.color3=D.Color3(chargePalette.tint)
            echo.order=sprite.order-1
            echoTimes[slot]=clock
        elseif not slashing then
            lastEchoTime=nil
        end
        for slot,echo in pairs(echoes) do
            local age=clock-echoTimes[slot]
            echo.visible=echoAtlases[slot]==atlas and age>=0 and age<.13
            if echo.visible then echo.opacity=.63*(1-age/.13) end
        end
        visible=atlas

        local weapon=props.gear[actor.w]
        if weapon and (not actor.dropped or actor.w==1 and actor.state=="down") then weapon.visible=false end
        props.quiver.visible=false
        props.stringInk:clear()
        for _, ammo in ipairs(props.heldAmmo) do ammo.visible=false end
        -- The running bow cels illustrate the nocked arrow during the draw.
        if actor.w==1 and actor.state=="light" and actor.weaponAction~="air" and actor.weaponAction~="attack" and actor.weaponAction~="lunge" and muzzle and not actor.sounded then
            local arrow=props.heldAmmo[1]
            arrow.anchor=D.Vec2(.95,.5)
            arrow.scaleX=43/arrow.width
            arrow.scaleY=arrow.scaleX*actor.dir
            local tilt=actor.weaponAction=="air" and 0 or muzzle[3] or 0
            arrow.angle=actor.dir==1 and tilt or 180-tilt
            arrow.position=D.Vec2(actor.x+actor.dir*(muzzle[1]-128)*.5,
                90+(actor.alt or 0)+(208-muzzle[2])*.5)
            arrow.order=1
            arrow.visible=true
        end
        return sprite,index
    end
end

return HeroArt
