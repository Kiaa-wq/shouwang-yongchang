local D, V = Dora, Dora.Vec2
local data = require("Game.story-data")
local blocking=require("Game.story-blocking")
local M = {}
local base = "Game/assets/images/story/"
local names = {"陈石头","陈阿桑","陈老爹","王沛","王德","王叔杲","赤目","百姓","孩子","乡兵","敌兵","渔民","母亲","王小七"}
function M.show(first,last,onDone,options)
    require("Game.scene-music").play("ordinary")
    options=options or {choices={},outcomes={}}
    local plans={{"东门外闸","东门内闸"},{"北侧垛口","南侧垛口"},{"上游水栅","下游水栅"}}
    local root=D.Node()
    root.size=D.Size(960,540)
    root:addTo(D.Director.entry)
    local menu=require("Game.hud")(root,nil,true)
    require("Game.training-scenes").track(root)
    root.touchEnabled=true
    root.keyboardEnabled=true
    local speech,fullSpeech,printed
    local page,line=first,1
    local age,held,ended,skipUsed=0,nil,false,false
    local openingGate,spaceArmed=false,false
    local layer,hint,curtain,sceneArt,stage
    local pressed
    local tide,titleTime
    local transition=require("Game.tide-transition")
    local function startTide(switch,heavy)
        if tide or transition.busy() then return end
        tide=true
        held,pressed=nil,nil
        transition.play(switch,function() tide=false end,heavy)
    end
    local strideDistance={0,0,0}
    local destinations={307,343,386}
    local entrances={-134,-96,-58}
    local delay,inserts=0,{}
    local openingPageShown
    local people={}
    local gate,dragY=0,nil
    local card=false
    local stopped={[9]=3,[18]=3,[27]=3,[30]=2,[33]=3,[37]=5}
    local chatPages={[2]=1,[10]=2,[13]=3,[17]=4,[20]=5,[28]=6,[33]=7,[34]=8,[41]=9,[45]=10}
    local reply,chatLine=nil,0
    local function chat()
        local index=chatPages[page]
        local beat=data.pages[page].choiceLine
        return (not beat or beat==line) and index and require("Game.story-chats")[index]
    end
    local function label(parent,x,y,size,value,color)
        local n=D.Label("Game/assets/fonts/sarasa-mono-sc-regular.ttf",size)
        n.anchor=V(0,.5)
        n.position=V(x,y)
        n.text=value
        n.color3=D.Color3(color or 0xf6ecd9)
        n:addTo(parent)
        return n
    end
    local function rect(x,y,w,h,color)
        local n=D.DrawNode()
        n:addTo(layer)
        n:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},D.Color(color))
    end
    local function sprite(file,x,y,w,h)
        local n=D.Sprite(file)
        if n then
            n.position=V(x,y)
            n.scaleX,n.scaleY=w/n.width,h/n.height
            n:addTo(layer)
        end
        return n
    end
    local choiceX={259,503}
    local slip=require("Game.dialogue-slip")
    local choiceY,choiceW,choiceH=24,slip.width,slip.height
    local slips={}
    local selected=1
    local function focusChoice(i)
        selected=i
        for j,n in ipairs(slips) do n.opacity=j==i and 1 or .58 end
    end
    local function choiceAt(pt)
        if not pt then return end
        local y=pt.y-choiceY
        if y<0 or y>choiceH then return end
        local inset=6*math.abs(2*y/choiceH-1)
        for i,x in ipairs(choiceX) do
            if pt.x>=x+inset and pt.x<=x+choiceW-inset then return i end
        end
    end
    -- Foot lines on the walkable foreground of each 960 x 540 story plate.
    local ground={84,168,72,91,139,82,94,100,82,64,70,79,72,82,70}
    local sceneTime=0
    local scaleState={x=0,v=0}
    local warehouse
    local skiff
    local perform
    local saltAction,actionDuration
    local previousPanel
    local lastScene
    local winterFade
    local winterShots,fallSprite
    local function draw()
        if layer then layer:removeFromParent() end
        layer=D.Node()
        layer:addTo(root)
        slips,pressed={},nil
        age=0
        inserts={}
        delay=page==1 and line==1 and 1.4 or 0
        local previous=people
        people={}
        require("Game.save-slots").write(options,"story",page)
        local comic=page==31 or page==32
        local topDialogue=(page>=19 and page<=22) or (page>=29 and page<=39 and not comic)
        choiceY=topDialogue and 426 or 24
        local p=data.pages[page]
        local l=p.lines[line]
        local row=chat()

        if row then
            if chatLine==0 then l={speaker=row[3],text=row[4]}
            elseif chatLine==1 then l={speaker="陈石头",text=row[reply==1 and 6 or 9]}
            elseif chatLine==2 then l={speaker=row[3],text=row[reply==1 and 7 or 10]} end
        end
        local s=tonumber(p.scene:match("%d+")) or (page==33 and 2 or 13)
        local backdrop="scene-"..s
        local background=page<=4 and base.."salt-shed.png" or p.act==1 and base.."prologue-saltworks.png" or page==10 and base.."warehouse-blue.jpg" or base..backdrop..".jpg"
        local insideShelter=page==16 or page==17
        if p.scene=="S06" then background=base..(insideShelter and "fallen-shelter.jpg" or "puzhou-shelters.jpg") end
        if p.act~=1 then rect(0,0,960,110,0xff202528) end
        winterShots,fallSprite,winterFade=nil,nil,nil
        if page==21 or page==22 then background=base.."scene-8.jpg" end
        if p.scene=="S10" then background=base..(page==28 and line>=2 and "meitou-hall.jpg" or "meitou-landing.jpg") end
        if page==18 then background=base.."search-path.jpg" end
        if page>=29 and page<=32 then background=base.."jinao-ferry.jpg" end
        if page==38 or page==39 then background=base.."east-gate-wall-watch.jpg" end
        if page==37 then background=base..(line==1 and "gate-building.png" or "gate-complete.png") end
        if page==33 then background=base.."fisher-room.jpg" end
        if comic or p.act==10 then
            sceneArt=nil
        else
            sceneArt=sprite(background,480,270,960,540)
        end
        if page>=19 and page<=22 then
            local desk=sprite(base.."warehouse-table.png",717,111,140,43)
            desk.order=1
            local ledger=sprite(base.."warehouse-ledger.png",710,134,25,10)
            ledger.order=2
        end
        if p.scene=="S06" and not insideShelter then
            -- Keep the road above the dialogue and extend only the painted foreground to the frame edge.
            local lift,strip=54,58
            sceneArt.y=270+lift
            local foreground=sprite(background,480,(strip+lift)/2,960,strip+lift)
            local w,h=foreground.width,foreground.height
            local crop=math.floor(h*strip/540+.5)
            if page==15 then foreground.order=-2 end
            foreground.textureRect=D.Rect(0,h-crop,w,crop)
            foreground.size=D.Size(w,crop)
            foreground.scaleY=(strip+lift)/crop
        end
        warehouse=nil
        if page==10 then
            warehouse=require("Game.warehouse-register")(layer,sceneArt,line)
        end
        if page<=4 then sceneArt.order=-4 end
        
        skiff=nil
        if page>=7 and page<=9 then
            skiff=sprite(base.."shore-skiff.png",800,165,160,34)
        end
        local speakingX
        local count=0
        for i,name in ipairs(names) do
            if p.act==10 then break end
            local cast=(p.cast.." "..p.shot.." "..l.speaker):gsub("孩子的母亲","母亲"):gsub("乡人","百姓"):gsub("乡亲","百姓")
            if (p.act==1 and i<=3) or (page==6 and line>=4 and i==2) or (page>=19 and page<=20 and i==13) or (cast:find(name,1,true) and not (page==7 and i==11 and line<4)) then
                count=count+1
                local x=175+(count-1)*math.min(135,620/4)
                x=blocking.x(page,line,i,x)
                if p.act==1 then x=destinations[i] or x end
                local y=page<=4 and 177 or p.act==1 and 168 or ground[s] or 90
                local prior=lastScene==background and previous[i]
                local startX=prior and prior.lastX or (count%2==1 and -45-count*6 or 1005+count*6)
                if p.act==1 and entrances[i] then startX=math.min(x,entrances[i]+strideDistance[i]) end
                if page==11 and line<=2 then
                    -- Wang De leads, followed by Shitou and his father.
                    local gap=({[5]=0,[1]=65,[3]=130})[i]
                    x=434-gap
                    startX=prior and prior.page==11 and prior.lastX or -35-gap
                end
                if page>=6 and page<=9 and i==10 then startX=x end
                if page==6 and i==2 and not prior then startX=-40 end
                if page==7 and i==11 and not prior then startX=-48 end
                if page==7 and i==3 and not prior then startX=x end
                if page==15 then
                    local destinationsByLine={{270,328,-120},{430,486,408},{430,486,408},{746,550,408}}
                    local slot=i==1 and 1 or i==4 and 2 or 3
                    x=destinationsByLine[line][slot]
                    startX=prior and prior.page==15 and prior.lastX or -70+(slot==2 and 44 or slot==3 and -46 or 0)
                end
                if page==13 or page==14 or page==18 or insideShelter then startX=x end
                if page==14 and i==5 and line>=3 then
                    x=people[1].x+48
                    startX=line==3 and (prior and prior.lastX or startX) or x
                end
                if page==10 and not prior then startX=x end
                if page==21 or page==22 then
                    x=({[1]=635,[3]=580,[13]=745})[i] or x
                    y=100
                    startX=prior and prior.lastX or x
                end
                if p.scene=="S10" then x=({[1]=350,[8]=470,[4]=650,[5]=695})[i] or x;y=155;startX=x end
                if (page==19 or page==20) then
                    if i==13 then x,y=745,100 end
                    startX=x
                end
                if page<=4 and i==3 then x,y,startX=549,177,549 end
                if p.scene=="S12" then
                    x=({[3]=315,[10]=640})[i] or x
                    y=ground[12]
                    startX=x
                end
                if page==33 then x=({[1]=300,[3]=464,[12]=390,[6]=670})[i] or x;y=121;startX=x end
                if page>=29 and page<=32 then
                    x=({[1]=495,[5]=335,[8]=448})[i] or x
                    y=223
                    startX=x
                    if i==8 and page==29 then startX=345 end
                    if i==8 and page==30 and line==1 then startX,x=448,286 end
                    if i==8 and page==30 and line>1 then startX,x=286,286 end
                end
                if page==38 or page==39 then
                    x=({[1]=338,[3]=495,[10]=212})[i] or x
                    y=68;startX=x
                end
                local actor,move,pose,act=require("Game.story-actor")(layer,startX,y,i,l.speaker:find(name,1,true)~=nil or (i==8 and l.speaker:find("乡人",1,true)~=nil) or (i==8 and l.speaker:find("乡亲",1,true)~=nil),true,((page==19 or page==20) and i==3 or page==14 and i==5 and line>=3) and -1 or 1)
                if page<=4 and i==3 then actor.order=-2 end
                people[i]={n=actor,move=move,pose=pose,act=act,distance=prior and prior.distance or 0,x=x,y=y,startX=startX,lastX=startX,elapsed=lastScene==background and previous[i] and previous[i].page==page and previous[i].elapsed or 0,page=page}
                if l.speaker:find(name,1,true) then speakingX=x end
            end
        end
        if p.act~=10 and lastScene==background and not (page>=29 and page<=32) then
            for i,old in pairs(previous) do
                if not people[i] and old.lastX>-95 and old.lastX<1055 then
                    local actor,move=require("Game.story-actor")(layer,old.lastX,old.y,i,false)
                    people[i]={n=actor,move=move,x=old.lastX<480 and -100 or 1060,y=old.y,
                        startX=old.lastX,lastX=old.lastX,elapsed=0,page=page}
                end
            end
        end
        perform=nil
        local beat=p.lines[line]
        local who=beat.performer
        local gesture=beat.gesture
        if row and chatLine==1 and p.act>1 and page~=33 then
            local choices={{},{"book","book"},{"shoe","staff"},{"bowl","reach"},{"cloth","cloth"},
                {"litter","reach"},{"reach","net"},{"map","lamp"},{"reach","stone"},{"book","map"}}
            who=1;gesture=choices[p.act][reply]
        end
        if page==19 or page==20 then
            local fatherTurn=page==19 and line==4
            if fatherTurn or page==20 or line>=5 then
                local person=people[fatherTurn and 3 or 1]
                person.n.visible=false
                local sequence=fatherTurn and {1,2,3} or page==20 and
                    (chatLine>0 and reply==1 and {5,6} or {5}) or
                    line==5 and {1,2} or line==6 and {2,3} or {3,4,5}
                local heights=fatherTurn and {72,69,68} or {68,58,58,73,81,81}
                local frames={}
                for j,index in ipairs(sequence) do
                    local prefix=fatherTurn and "father-pan-" or "shitou-ash-"
                    local n=assert(D.Sprite(base..prefix..index..".png"))
                    n.anchor=V(fatherTurn and .74 or .32,0)
                    n.scaleX,n.scaleY=heights[index]/n.height,heights[index]/n.height
                    n:addTo(layer)
                    frames[j]=n
                end
                local ash=D.DrawNode()
                ash:addTo(layer)
                perform=function(t)
                    local step=math.min(#frames,1+math.floor(t/.42))
                    for j,n in ipairs(frames) do
                        n.position=person.n.position
                        n.visible=j==step
                    end
                    ash:clear()
                    if page==19 and line==6 then
                        for k=1,12 do
                            local age=t-.18-k*.025
                            if age>=0 and age<.44 then
                                ash:drawDot(V(person.n.x+27+math.sin(k)*3,person.n.y+8-age*age*42),.6+k%2*.3,D.Color(0xff544c42))
                            end
                        end
                    end
                end
                perform(0)
            end
        elseif page==28 then
            local hall=line>=2
            for _,id in ipairs({4,8}) do if people[id] then people[id].n.visible=false end end
            local boy,wang=people[1],people[5]
            if not hall then
                wang.n.visible=false
                local group=sprite(base.."meitou-bearers-0.png",410,196,108,82)
                local followers=sprite(base.."meitou-followers.png",550,196,88,82)
                perform=function(t)
                    local u=chatLine>=2 and 1 or chatLine==1 and math.min(1,t/.9) or 0
                    local dest=reply==1 and 475 or 366
                    boy.n.position=V(484+(dest-484)*u,141+14*u)
                    group.x=442-18*u;followers.x=560-18*u
                    if chatLine==1 and u<1 then boy.move(-1,(484-dest)*u) end
                end
            else
                boy.n.visible=false;wang.n.visible=false
                local function actor(file,height)
                    local n=assert(D.Sprite(file));n:addTo(layer)
                    n.anchor=V(.5,.015);n.scaleX,n.scaleY=height/256,height/256
                    return n
                end
                local function frame(n,i,size)
                    n.textureRect=D.Rect(i%4*size,i//4*size,size,size)
                    n.size=D.Size(size,size)
                end
                local hero=actor(base.."hall-shitou.png",154)
                local officer=actor(base.."hall-wang.png",160)
                local walk=actor("Game/assets/images/characters/villagers/wang-de-walk.png",160)
                walk.scaleX,walk.scaleY=160/310,160/310
                walk.anchor=V(.5,10/320)
                local ge=sprite(base.."meitou-ge.png",415,216,112,29)
                perform=function(t)
                    local clock=line==2 and 0 or line==3 and t or 4
                    local lay=math.min(1,clock/1.35)
                    local stride=math.min(1,math.max(0,(clock-1.8)/2))
                    local wx=452+154*stride
                    local moving=stride>0 and stride<1
                    walk.visible=moving;officer.visible=not moving
                    frame(officer,clock<1.55 and math.min(3,math.floor(lay*4)) or 5,256)
                    frame(walk,math.floor(stride*32)%16,320)
                    officer.position=V(wx,147);walk.position=officer.position
                    ge.position=V(426-7*lay,237-75*lay);ge.angle=-5*(1-lay)
                    local u=line<4 and 0 or line==4 and math.min(1,t/1.15) or 1
                    local pose=line<4 and 0 or line==4 and math.floor(4*u) or line==5 and 6 or 7
                    frame(hero,pose,256)
                    hero.position=V(735-56*u,146)
                end
            end
            perform(0)
        elseif p.scene=="S10" and page<=27 then
            local function poses(name,first,last,height)
                local frames={}
                for i=first,last do
                    local n=assert(D.Sprite(base.."meitou-"..name.."-"..i..".png"))
                    n.anchor=V(.5,0);n.scaleX,n.scaleY=height/n.height,height/n.height
                    n:addTo(layer);n.visible=false
                    frames[i]=n
                end
                return function(index,x,y,order)
                    for i,n in pairs(frames) do
                        n.visible=i==index
                        n.position=V(x,y);n.order=order or 2
                    end
                end
            end
            if page>=24 then
                local boy=people[1]
                local hand=poses("register",0,2,82)
                local witness=page==24 and line==2 and poses("register",3,5,78)
                local boat,carry,bend
                if page>=25 then
                    boat=sprite(base.."shore-skiff.png",0,0,235,44)
                    boat.order=3
                    carry=poses("bearers",0,5,82)
                    for _,id in ipairs({4,5}) do if people[id] then people[id].n.visible=false end end
                    if page==26 and line==2 then bend=true end
                end
                local followers=page==27 and sprite(base.."meitou-followers.png",0,198,88,82)
                perform=function(t)
                    local stow=page==26 and line==1
                    local holding=page<=25 or stow and t<1.05
                    boy.n.visible=not holding
                    hand(holding and (stow and math.min(2,math.floor(t/.35)) or 0) or -1,350,155)
                    if witness then
                        people[8].n.visible=false
                        witness(t<1.2 and 3+math.floor(t/.23)%2 or 5,470,155)
                    end
                    if boat then
                        local u=page==25 and math.min(1,t/2.2) or 1
                        local landing=page==25 and math.min(1,math.max(0,(t-2.35)/1.8)) or 1
                        local bx=1010-270*u
                        boat.position=V(bx,195-20*u)
                        local steps=page==27 and (line==1 and math.min(t,1.3) or 1.3+math.min(t,1.7)) or 0
                        local x=bx-142*landing-steps*52
                        if followers then followers.x=x+118 end
                        local y=boat.y+3-23*landing
                        local walking=landing>0 and landing<1 or steps>0 and steps<3
                        carry(bend and (t<.35 and 0 or t<.72 and 4 or t<1 and 0 or t<1.4 and 4 or 5) or walking and math.floor(t/.19)%4 or 0,x,y,landing==0 and 2 or 4)

                        if page>=26 then
                            local progress=stow and math.min(1,math.max(0,(t-1.05)/1.6)) or 1
                            local hx=350+166*progress
                            local aside=page==27 and line==2 and math.min(1,t/.75) or 0
                            boy.n.position=V(hx-32*aside,155-14*aside)
                            if aside>0 and aside<1 then boy.move(-1,aside*36) end
                            if stow then boy.move(progress>0 and progress<1 and 1 or 0,166*progress) end
                        end
                    end
                end
                perform(0)
            end
        elseif page==21 or page==22 then
            perform=nil
        elseif page==13 then
            local boy,wang=people[1],people[5]
            if reply~=2 or chatLine==0 then
                local grip=assert(D.Sprite(base.."shitou-gripping-staff.png"))
                grip.anchor=V(.5,0)
                grip.scaleX,grip.scaleY=82/grip.height,82/grip.height
                grip:addTo(layer)
                boy.n.visible=false
                grip.position=boy.n.position
                perform=function(t)
                    grip.position=boy.n.position
                    grip.angle=reply==1 and chatLine>0 and 4*math.min(1,t/.45) or 0
                end
            else
                local staff=sprite(base.."training-stick.png",0,0,4,65)
                perform=function(t)
                    local handing=reply==2 and chatLine>0
                    local u=handing and (chatLine>=2 and 1 or math.min(1,t/1.25)) or 0
                    boy.act(1,handing and u or .4,1)
                    local grip=boy.n.x+13
                    staff.x=grip+(wang.n.x-13-grip)*u
                    staff.y=boy.n.y+40
                    staff.angle=12+27*math.sin(math.pi*u)
                end
            end
        elseif page==14 then
            local wang,boy=people[5],people[1]
            local pose=sprite(base.."wang-de-sandals.png",0,0,1024,512)
            pose.anchor=V(.5,.02)
            pose.scaleX,pose.scaleY=.34,.34
            wang.n.visible=line>=3
            pose.visible=line<=2
            local lacePose
            if line==4 then
                lacePose=sprite(base.."shitou-spare-lace.png",0,0,1024,512)
                lacePose.anchor=V(.5,.02)
                lacePose.scaleX,lacePose.scaleY=.32,.32
                boy.n.visible=false
            end
            local shoes={}
            for i=1,4 do shoes[i]=sprite(base.."mud-sandal.png",0,0,16,7) end
            perform=function(t)
                local f=line==1 and 0 or line>2 and 7 or math.min(7,math.floor(t/.55))
                pose.textureRect=D.Rect(f%4*256,f//4*256,256,256)
                pose.size=D.Size(256,256)
                pose.position=wang.n.position
                local u=line>2 and 1 or line==2 and math.max(0,math.min(1,(t-2.9)/.85)) or 0
                for j,shoe in ipairs(shoes) do
                    local spare=j>2
                    local x=wang.n.x-(spare and 35 or 10)+(j%2)*7
                    shoe.x=spare and x+(boy.n.x+12+(j%2)*7-x)*u or x
                    shoe.y=wang.n.y+3+(j%2)*2+(line==1 and 12*math.max(0,1-t/.55) or 0)
                    shoe.visible=spare or f<(j==1 and 2 or 4)
                    if lacePose and spare then
                        local lift=math.min(1,math.max(0,(t-.35)/.95))
                        local tuck=math.min(1,math.max(0,(t-1.55)/1.1))
                        local side=j-3
                        shoe.x=boy.n.x+12+(1-side)*7+7*lift-(24+side*2)*tuck
                        shoe.y=boy.n.y+3+(1-side)*2+28*lift+3*tuck
                        shoe.angle=lift*(62+side*15)
                    end
                end
                if lacePose then
                    local frame=0
                    for _,at in ipairs({.35,.75,1.15,1.75,2.2,2.7,3.25}) do
                        if t>=at then frame=frame+1 end
                    end
                    lacePose.textureRect=D.Rect(frame%4*256,frame//4*256,256,256)
                    lacePose.size=D.Size(256,256)
                    lacePose.position=boy.n.position
                end
                if line==2 and u>.65 then boy.act(0,math.min(1,(u-.65)/.35),1) end
            end
            perform(0)
        elseif page==11 and line>=4 then
            local boy,wang=people[1],people[5]
            boy.n.visible=false
            wang.n.visible=false
            local pair=sprite(base.."staff-handoff.png",0,0,1536,1024)
            pair.anchor=V(.5,.04)
            perform=function(t)
                local frame=line==5 and 5 or math.min(5,math.floor(t/.55))
                pair.textureRect=D.Rect(frame%3*512,frame//3*512,512,512)
                pair.size=D.Size(512,512)
                pair.position=V((boy.n.x+wang.n.x)/2,boy.n.y)
                pair.scaleX,pair.scaleY=.194*boy.n.scaleX,.194*boy.n.scaleY
            end
            perform(0)
        elseif page==18 then
            local carry=sprite(base.."search-carry.png",0,0,1280,640)
            local reunion=sprite(base.."search-reunion.png",0,0,1280,320)
            people[1].n.visible=false
            people[9].n.visible=false
            perform=function(t)
                local u=line<3 and 0 or line>3 and 1 or math.min(1,t/6)
                local camera=660*(1-u)
                sceneArt.scaleX=1620/sceneArt.width
                sceneArt.position=V(810-camera,270)
                local x=1350-1030*u-camera
                local joined=line>=4
                local mother,wang=people[13].n,people[4].n
                mother.visible=not joined and 263-camera>=-30
                wang.visible=184-camera>=-30
                mother.position=V(263-camera,142)
                wang.position=V(184-camera,142)
                mother.scaleX,mother.scaleY=1,1
                wang.scaleX,wang.scaleY=1,1
                carry.visible=not joined
                reunion.visible=joined
                local node=joined and reunion or carry
                local frame=line==1 and math.min(2,math.floor(t/.65))
                    or line==2 and math.min(5,3+math.floor(t/.8))
                    or line==3 and (u<1 and 6+math.floor(t/.32)%2 or 5)
                    or line==4 and math.min(3,math.floor(t/.8)) or 3
                node.textureRect=D.Rect(frame%4*320,frame//4*320,320,320)
                node.size=D.Size(320,320)
                node.anchor=V(.5,0)
                node.scaleX,node.scaleY=.28,.28
                node.position=V(joined and 303 or x,142)
            end
            perform(0)
        elseif insideShelter then
            people[1].n.visible=false
            people[9].n.visible=false
            local pair=sprite(base.."shelter-rescue.png",493,139,1024,256)
            -- Align the painted soles, allowing for transparent pixels under each pair.
            pair.anchor=V(.5,walking and .015 or .04)
            perform=function(t)
                local frame=page==17 and 3 or line==1 and math.floor(t/1.1)%2
                    or line==2 and math.min(2,1+math.floor(t/.8))
                    or line==3 and 2 or math.min(3,2+math.floor(t/.75))
                pair.textureRect=D.Rect(frame*256,0,256,256)
                pair.size=D.Size(256,256)
                pair.scaleX,pair.scaleY=.43,.43
            end
            perform(0)
        elseif page==15 then
            local groups={}
            for j=1,3 do
                groups[j]=sprite(base.."puzhou-runners.png",0,0,1024,256)
                groups[j].order=-1
                groups[j].anchor=V(.5,0)
            end
            sceneArt.order=-3
            local mother=people[13]
            local point=sprite(base.."puzhou-mother.png",0,0,1024,256)
            point.anchor=V(.5,0)
            local function frame(n,index,scale)
                n.textureRect=D.Rect(index*256,0,256,256)
                n.size=D.Size(256,256)
                n.scaleX,n.scaleY=scale,scale
            end
            perform=function(t)
                for j,n in ipairs(groups) do
                    frame(n,math.floor(sceneTime*7+j)%4,.32+j*.018)
                    n.position=V(-125+((sceneTime*(85+j*7)+j*255)%1230),156+j*5)
                end
                local tap=line==2 and t>=3.35
                point.visible=line>=3 or tap
                mother.n.visible=line==2 and not tap
                point.position=mother.n.position
                local pose=tap and (t<3.65 and 2 or 1) or line==4 and 3 or math.min(3,1+math.floor(t/.45))
                frame(point,pose,(90*289/320)/250)
                if tap then point.x=point.x+3*math.sin(math.pi*math.min(1,(t-3.35)/.3)) end
                if tap and t>=3.65 then people[1].n.scaleX=math.abs(people[1].n.scaleX)*(1-2*math.min(1,(t-3.65)/.2)) end
                if line==3 then people[1].n.scaleX=-math.abs(people[1].n.scaleX) end
                if line==4 then
                    local u=math.max(0,math.min(1,(people[1].lastX-635)/111))
                    people[1].n.y=people[1].n.y+64*u
                    people[1].n.opacity=math.min(1,(1-u)*5)
                end
            end
            perform(0)
        elseif page==12 or (page==11 and line<=3) or page==10 or page==7 and line==4 or page==8 or page==9 then
            perform=nil
        elseif page==7 and line<=3 then
            perform=require("Game.story-performance").rescue(layer,people,line)
        elseif page==38 or page==39 then
            local father=people[3]
            local lamp=assert(D.Sprite(base.."chen-hand-lantern.png"))
            lamp.anchor=V(.5,1);lamp.scaleX=26/lamp.height;lamp.scaleY=lamp.scaleX;lamp:addTo(layer)
            local cart,poses={},{}
            for i=1,2 do
                local n=assert(D.Sprite(base.."salt-driver-"..i..".png"))
                n.anchor=V(.5,0);n.scaleY=83/n.height;n.scaleX=-n.scaleY;n:addTo(layer,1);cart[i]=n
            end
            do
                people[1].n.visible=false
                for i=1,3 do
                    local n=assert(D.Sprite(base.."gate-look-"..i..".png"))
                    n.anchor=V(550/900,0);n.scaleY=84/n.height;n.scaleX=n.scaleY;n.position=V(489,310);n:addTo(layer);poses[i]=n
                end
            end
            perform=function(t)
                local start=page==38 and (line==1 and 820 or 730) or (line==1 and 565 or 425)
                local stop=page==38 and (line==1 and 730 or 565) or (line==1 and 425 or 145)
                local u=math.min(1,t/2.8)
                local cx=start+(stop-start)*u
                father.n.position=V(cx-65,68)
                lamp.position=V(cx-77,123+math.sin(t*3)*1.4)
                for i,n in ipairs(cart) do n.position=V(cx,66);n.visible=i==(u<1 and math.floor(t*4)%2+1 or 1) end
                for i,n in ipairs(poses) do n.visible=i==(page==38 and (line==1 and 1 or 2) or line==1 and 2 or 3) end
            end
            perform(0)
        elseif page==33 and line==5 then
            local hero=people[1]
            hero.n.visible=false
            local hands=assert(D.Sprite(base.."shitou-open-beans.png"))
            hands.anchor=V(88/192,3/256)
            hands.position=V(hero.x,hero.y)
            hands.scaleX,hands.scaleY=.34,.34
            hands:addTo(layer)
            perform=function(t)
                local frame=math.min(3,math.floor(t/.55))
                hands.textureRect=D.Rect(frame*192,0,192,256)
                hands.size=D.Size(192,256)
            end
            perform(0)
        elseif p.act==10 then
            perform=require("Game.epilogue-comic")(layer,beat.panel,previousPanel==beat.panel)
            previousPanel=beat.panel
            perform(0)
        elseif comic then
            perform=require("Game.ferry-comic")(layer,page,p.lines,line)
            perform(0)
        elseif page==29 then
            local pairsArt={}
            for i=1,6 do pairsArt[i]=sprite(base.."ferry-support-"..i..".png",402,265,86,86) end
            people[1].n.visible=false
            local poses={}
            for i=1,8 do
                local n=sprite(base.."ferry-tally-"..i..".png",495,262,78,78)
                poses[i]=n
            end
            perform=function(t)
                local u=math.min(1,math.max(0,(t-.65)/2.15))
                local x=402+69*u*u*(3-2*u)
                local phase=t<.45 and 1 or t<.95 and 2 or t<1.58 and 3 or t<2.45 and 4 or t<3.15 and 5 or 6
                for i,n in ipairs(pairsArt) do
                    n.x=x
                    n.visible=t<3.75 and i==phase
                end
                people[8].n.visible=t>=3.75
                local tally=math.min(8,5+math.floor(math.max(0,t-3.75)/.55))
                for i,n in ipairs(poses) do n.visible=t>=3.75 and i==tally end
            end
            perform(0)
        elseif who and people[who] and (p.scene~="S12" or (who~=1 and who~=6)) then
            local other=beat.partner
            if row and chatLine==1 then
                local listener=({nil,3,5,9,3,8,12,6,10,9})[p.act]
                other=listener
            end
            perform=require("Game.story-performance").new(people[who],gesture or "reach",
                other and people[other],beat.partnerMove)
        end
        if lastScene~=background then sceneTime=0 end
        lastScene=background
        saltAction,actionDuration=require("Game.salt-shed-action")(layer,people,page,line,chatLine,reply,scaleState)
        if p.scene=="S12" then
            local walking=page==34 and line==3
            local pair=assert(D.Sprite(base..(walking and "gate-support-walk-clean.png" or "gate-survey-clear-clean.png")))
            local w,h=math.floor(pair.width/(walking and 2 or 4)),math.floor(pair.height/(walking and 1 or 2))
            pair.anchor=V(.5,0)
            pair:addTo(layer,2)
            for _,id in ipairs({1,6}) do people[id].n.visible=false end
            local function survey(t)
                local moving=page==34 and line==3
                local u=moving and math.min(1,t/5.5) or 0
                local frame=7
                if page==34 then
                    if line==1 then frame=t<.45 and 0 or 1
                    elseif line==2 then frame=1
                    elseif moving then frame=math.floor(t*4)%2
                    elseif line==4 then frame=t<.25 and 1 or 4
                    elseif line==5 then frame=t<.25 and 4 or 5
                    else frame=chatLine==0 and 5 or 6 end
                elseif page==35 then frame=6 end
                pair.textureRect=D.Rect(frame%4*w,frame//4*h,w,h)
                pair.size=D.Size(90*w/h,90)
                pair.position=V(page==34 and line<=3 and 175+u*305 or 480,ground[12])
            end
            survey(0)
            saltAction=survey
            actionDuration=page==34 and (line==3 and 5.5 or .6) or nil
        end
        if page==38 or page==39 then actionDuration=2.8 end
        if page==29 then actionDuration=5.95 end
        if comic or p.act==10 then actionDuration=.45 end
        if page==33 and line==5 then actionDuration=2.6 end
        if page==30 and line==1 then actionDuration=3 end
        if page==27 then actionDuration=line==1 and 1.3 or 1.7 end
        if page==28 and line==1 and chatLine==1 then actionDuration=.9 end
        if page==28 and line==3 then actionDuration=3.85 end
        if page==28 and line==4 then actionDuration=1.2 end
        if page==25 then actionDuration=4.3 end
        if page==26 and line==1 then actionDuration=2.8 end
        if page==24 and line==2 then actionDuration=1.6 end
        if page==26 and line==2 then actionDuration=2 end
        if page==21 and line==1 then actionDuration=3 end
        if page==19 and line>=4 then actionDuration=1.5 end
        if page==14 and line==2 then actionDuration=4.4 end
        if page==14 and line==3 then
            delay=math.abs(people[5].startX-people[5].x)/44+.15
            actionDuration=delay+.25
        end
        if page==14 and line==4 then actionDuration=3.8 end
        if page==18 then actionDuration=({1.8,2.3,6,3.1,.1})[line] end
        if page==15 then actionDuration=({6,4.1,2.4,4.5})[line] end
        if page==11 and line==1 then actionDuration=6 end
        if page==11 and line==4 then actionDuration=3.1 end
        if page==10 and line>=7 and line<=9 then actionDuration=2.4 end
        if page==10 and line<=5 then actionDuration=({2.6,1.8,5.8,2.2,2.2})[line] end
        if page==6 and line==4 then actionDuration=2.15 end
        if page==6 and line==5 then actionDuration=3.9 end
        if page==7 then actionDuration=line==4 and 4.9 or line==1 and 2.6 or 1.3 end
        if page==8 then actionDuration=line==1 and 1.75 or line==4 and 3.2 or 1.1 end
        stage=p.act~=10 and page~=38 and page~=39 and p.scene~="S12" and (page<29 or page>33) and p.scene~="S10" and p.act~=1 and require("Game.story-staging").new(page,layer)
        if page==4 and line==3 then
            for i=1,3 do inserts[i]=sprite(base.."hand-insert-"..i..".jpg",480,270,960,540);inserts[i].visible=i==1 end
        end
        if page==12 then
            winterShots={}
            for j=line==2 and 3 or 1,3 do
                local shot=sprite(base.."winter-yard-"..j..".jpg",480,270,960,540)
                shot.opacity=(line==1 and j==1 or line==2 and j==3) and 1 or 0
                winterShots[j]=shot
            end
            if line==1 then actionDuration=5.4 else
                winterShots[4]=sprite(base.."old-post-memory.jpg",480,270,960,540)
                winterShots[4].opacity=0
                actionDuration=.65
            end
        elseif page==11 and line==3 then
            fallSprite=sprite(base.."shitou-fall-rise.png",0,0,1024,512)
            fallSprite.anchor=V(.5,0)
            fallSprite.scaleX,fallSprite.scaleY=.32,.32
            fallSprite.textureRect=D.Rect(0,0,256,256)
            fallSprite.size=D.Size(256,256)
            fallSprite.position=people[1].n.position
            people[1].n.visible=false
            actionDuration=3.5
        end
        if page==13 and chatLine==0 then
            winterFade=sprite(base.."old-post-memory.jpg",480,270,960,540)
            delay=.9
        end
        speech=require("Game.dialogue-view").new(layer,"Game/assets/fonts/sarasa-mono-sc-regular.ttf")
        if topDialogue then speech.node.y=406 end
        require("Game.typewriter").play(speech.speaker,(l.speaker~="" and l.speaker or "旁白").."：")
        require("Game.dialogue-view").portrait(speech,l.speaker)
        fullSpeech=l.text
        if page==35 then
            fullSpeech=({"先定东门闸的位置。乡亲从河边进堡，你准备在哪里接应？","再选城墙上的望点。守门人要从这里看见河边的灯。","最后选水栅的位置。夜里来船，要有人在那里照应。"})[#options.choices+1] or l.text
        end
        if utf8.len(fullSpeech)>30 then
            local split=utf8.offset(fullSpeech,31)
            fullSpeech=fullSpeech:sub(1,split-1).."\n"..fullSpeech:sub(split)
        end
        printed=0;speech.write(fullSpeech,0)
        if page==35 and #options.choices<3 then
            local step=#options.choices+1
            for i,choice in ipairs(plans[step]) do
                local x=200+(i-1)*320
                sprite(base.."plan-"..((step-1)*2+i)..".jpg",x+130,310,260,152)
                slips[i]=slip.new(layer,x+23,194,choice)
            end

        end
        speech.node.visible=#inserts==0 and delay==0
        hint=nil
        if row and chatLine==0 then
            slips={slip.new(layer,choiceX[1],choiceY,row[5]),slip.new(layer,choiceX[2],choiceY,row[8])}
        end
        if row and chatLine==0 then for _,button in ipairs(slips) do button.visible=delay==0 end end
        if warehouse then warehouse(sceneTime,0,people) end
        focusChoice(1)
        curtain=nil
        if line==1 and openingPageShown~=page and ((page==first and page~=5) or page==data.acts[p.act].first) then
            openingPageShown=page
            curtain=require("Game.chapter-print")(layer,data.acts[p.act].title,p.act,page==1)
            curtain.order=15
            openingGate=page==1;titleTime=0

        end
    end
    local function advance()
        if printed<utf8.len(fullSpeech) then printed=utf8.len(fullSpeech);speech.write(fullSpeech,printed);return end
        if page==1 and line==1 and strideDistance[1]<destinations[1]-entrances[1] then return end
        if ended or (actionDuration and age<actionDuration) or age<(stopped[page] or 0) then return end
        if chat() and chatLine<3 then
            if chatLine>0 then
                chatLine=chatLine+1
                if chatLine==3 and data.pages[page].choiceLine then advance() else draw() end
            end
            return
        end
        local message=data.pages[page].nextCue:match("^字卡：(.-)%s*→")
        if message and not card and line==#data.pages[page].lines then
            card=true
            require("Game.chapter-print")(layer,message,data.pages[page].act)
            return
        end
        if card and not tide then
            startTide(advance,page==last and line==#data.pages[page].lines and ({B=true,D=true,E=true,F=true,H=true})[data.pages[page].battle])
            return
        end
        local nextPage=data.pages[page+1]
        if not tide and line==#data.pages[page].lines and
            (page==last or nextPage and nextPage.scene~=data.pages[page].scene) then
            startTide(advance,page==last and line==#data.pages[page].lines and ({B=true,D=true,E=true,F=true,H=true})[data.pages[page].battle])
            return
        end
        card=false
        if line<#data.pages[page].lines then line=line+1;chatLine=0;reply=nil
        elseif page<last then reply=nil;chatLine=0;page=page+1;line=1
        else ended=true;root:removeFromParent();onDone();return end
        draw()
    end
    local function choose(i)
        options.choices[#options.choices+1]=i
        if #options.choices==3 then advance() else draw() end
    end
    local function choosing() return page==35 and #options.choices<3 end
    local function down(touch)
        if tide or curtain or age<delay or (#inserts>0 and age<1.4) then return end
        if chat() and chatLine==0 then
            pressed=choiceAt(touch and touch.location)
            if pressed then slips[pressed].opacity=.78 end
        end
        if not held then held=0;skipUsed=false end
    end
    local function up(touch)
        if held==nil then return end
        held=nil
        dragY=nil
        if not skipUsed then
            if chat() and chatLine==0 then
                local i=choiceAt(touch and touch.location)
                if pressed then focusChoice(selected) end
                if i and i==pressed then reply=i;chatLine=1;draw() end
                pressed=nil
            elseif choosing() then
                local pt=touch and touch.location
                if pt and pt.y>=170 and pt.y<=386 then
                    if pt.x>=200 and pt.x<=460 then choose(1)
                    elseif pt.x>=520 and pt.x<=780 then choose(2) end
                end
            else advance() end
        end
    end
    root:slot("TapBegan",function(t) if not menu.open() then down(t) end end)
    root:slot("TapMoved",function(touch)
        if not menu.open() and dragY then gate=math.max(gate,math.min(1,(dragY-touch.location.y)/112)) end
    end)
    root:slot("TapEnded",function(t) if not menu.open() then up(t) end end)
    local turning=false
    root:slot("KeyDown",function(k)
        if menu.open() then return end
        k=k:lower()
        if tide then return end
        if openingGate then
            if k=="space" then spaceArmed=true end
            return
        end
        if not curtain and age>=delay and (choosing() or chat() and chatLine==0) then
            if k=="a" or k=="d" then focusChoice(k=="a" and 1 or 2);return end
            if k=="return" or k=="enter" then return end
        end
        if k=="space" or k=="return" or k=="enter" then down() end
    end)
    root:slot("KeyUp",function(k)
        k=k:lower()
        if k=="escape" or k=="esc" then menu.toggle();menu.paintMenu();return end
        if menu.open() then menu.key(k);menu.paintMenu();return end
        if tide then return end
        if openingGate then
            if k=="space" and spaceArmed then
                openingGate,spaceArmed=false,false
                startTide(function() curtain:removeFromParent();curtain=nil end)
                age=0
            end
            return
        end
        if curtain or age<delay then return end
        if choosing() or chat() and chatLine==0 then
            if k=="return" or k=="enter" then k=tostring(selected) end
        end
        if k=="down" then turning=false end
        if chat() and chatLine==0 and (k=="1" or k=="2") then
            reply=tonumber(k);chatLine=1;draw()
        elseif choosing() and (k=="1" or k=="2") then choose(tonumber(k))
        elseif k=="space" or k=="return" or k=="enter" then up() end
    end)
    draw()
    root:schedule(function(dt)
        local scale=math.min(D.View.size.width/960,D.View.size.height/540)
        root.scaleX,root.scaleY=scale,scale
        if menu.open() then return false end
        if tide or transition.busy() then return false end
        if openingGate then return false end
        if curtain then
            titleTime=titleTime+dt
            if titleTime>=1.15 then startTide(function() curtain:removeFromParent();curtain=nil end) end
            return false
        end
        age=age+dt
        sceneTime=sceneTime+dt
        speech.node.visible=#inserts==0 and age>=delay
        if chat() and chatLine==0 then for _,button in ipairs(slips) do button.visible=speech.node.visible end end
        for i,n in ipairs(inserts) do
            n.visible=i==(age<.55 and 1 or age<.90 and 2 or 3)
            local zoom=1+.035*math.min(age,1.5)
            n.scaleX,n.scaleY=960/n.width*zoom,540/n.height*zoom
        end
        printed=math.max(printed,math.min(utf8.len(fullSpeech),math.floor((age-delay)*24)))
        speech.write(fullSpeech,printed)
        if card then return false end
        if turning then gate=math.min(1,gate+dt*1.5) end
        if stage then stage(age,gate) end
        -- The night courtyard uses the full painted frame from the chapter reveal onward.
        if sceneArt and page~=38 and page~=39 and data.pages[page].scene~="S12" and (page<29 or page>33) and data.pages[page].scene~="S10" and page~=19 and page~=20 and page~=21 and page~=22 and page~=18 and data.pages[page].act~=1 and data.pages[page].scene~="S05" and data.pages[page].scene~="S06" then
            local zoom=1+math.min(sceneTime,8)*.002
            local shift=math.min(sceneTime,5)
            sceneArt.position=V(480,270)
            if page==33 then sceneArt.position=V(480,263+shift*3);zoom=1.08
            elseif page==16 then sceneArt.position=V(494-shift*6,270);zoom=1.06
            elseif page==37 or page==38 then sceneArt.position=V(480,279-shift*3);zoom=1.05 end
            -- Frame the walkable strip above the dialogue overlay.
            local _,subject=next(people)
            if subject and page~=33 then sceneArt.y=sceneArt.y+math.max(0,164-subject.y) end
            sceneArt.scaleX,sceneArt.scaleY=960/sceneArt.width*zoom,540/sceneArt.height*zoom
        end
        for i,person in pairs(people) do
            local x,y=person.x,person.y
            person.elapsed=person.elapsed+(curtain and 0 or dt)
            local travel=person.elapsed
            local reunion=page==6 and line==5
            local function ease(start,duration)
                local u=math.max(0,math.min(1,(age-start)/duration))
                return u*u*(3-2*u)
            end
            if reunion and i==1 then
                x=person.startX+(246-person.startX)*ease(.45,.85)
            elseif reunion and i==2 then
                x=230+4*ease(1.3,.35)-20*ease(2.9,.85)
                y=y+16*(ease(1.5,.55)-ease(2.85,.8))
            end
            if page==10 and line==3 and i==3 then
                local u=ease(0,3.8)
                x=474-63*(u-.75*math.sin(8*math.pi*u)/(8*math.pi))
            end
            local shore=page>=7 and page<=9
            local tide=page==9 and 1 or page==8 and (line>4 and 1 or line==4 and ease(0,3.2) or 0) or 0
            local depth=1-.72*tide
            local boatX,waterRise=816-56*tide,108*tide
            local aboard=shore and page>=8 and (i==2 or i==11)
            local rush=page==7 and line==4
            if rush then
                local approach=ease(0,2.1)
                local escape=ease(2.45,2.25)
                if i==11 then x=-48+499*approach+385*escape
                elseif i==2 then x=470+285*escape end
                if i==2 or i==11 then y=y+17*ease(4.2,.5) end
            elseif aboard then
                x=boatX+(i==2 and -61 or 20)*depth
                y=y+13+waterRise+4*depth
            end
            if page==29 and i==8 then x=448 end
            if page==30 and line==1 and i==8 then x=448-162*ease(0,2.8) end
            local delta=x-person.lastX
            local speed=page==21 and 82 or page==15 and i==13 and 170 or page==15 and 74 or (page==11 and line<=2) and 38 or (page==14 and line==3 and i==5) and 44 or rush and 420 or 220
            if not aboard then x=person.lastX+math.max(-speed*dt,math.min(speed*dt,delta)) end
            if data.pages[page].act==1 and entrances[i] and not (page<=4 and i==3) then
                local speed=page<=4 and 46 or 31
                strideDistance[i]=math.min(person.x-entrances[i],strideDistance[i]+(curtain and 0 or dt*speed))
                x=entrances[i]+strideDistance[i]
            end
            person.distance=(person.distance or 0)+math.abs(x-person.lastX)
            person.move(aboard and 0 or x-person.lastX,data.pages[page].act==1 and strideDistance[i] or person.distance)
            person.lastX=x
            if sceneArt and data.pages[page].act~=1 then
                local zoom=sceneArt.width*sceneArt.scaleX/960
                local size=zoom*(aboard and depth or 1)
                person.n.scaleX,person.n.scaleY=size,size
                x=sceneArt.x+(x-480)*zoom
                y=sceneArt.y+(y-270)*zoom
            end
            if skiff and i==1 then
                local z=sceneArt.width*sceneArt.scaleX/960
                skiff.position=V(sceneArt.x+(boatX-480)*z,sceneArt.y+(person.y+13+waterRise-270)*z)
                skiff.scaleX,skiff.scaleY=160*z*depth/skiff.width,34*z*depth/skiff.height
            end
            if page==8 and i==2 and line>=2 then person.act(4,ease(0,1),-1) end
            if page==8 and i==1 and line>=2 and line<=3 then person.act(1,ease(0,1),1) end
            if reunion and i==1 then
                if age<.45 then person.n.scaleX=person.n.scaleX*(1-2*ease(.06,.28))
                elseif age>=1.28 and age<3.7 then
                    person.act(1,math.min(.97,ease(1.28,.5))*(1-ease(3.2,.5)),-1)
                    person.n.angle=7*(ease(1.28,.22)-ease(1.55,.45))
                elseif age>=3.7 then
                    person.n.angle=0
                    person.act(1,0,-1)
                end
            end
            person.n.position=V(x,y)
        end
        if winterShots and line==1 then
            winterShots[2].opacity=math.max(0,math.min(1,(age-1.65)/.5))
            winterShots[3].opacity=math.max(0,math.min(1,(age-3.55)/.5))
        end
        if winterShots and winterShots[4] then winterShots[4].opacity=math.min(1,age/.6) end
        if winterFade then winterFade.opacity=math.max(0,1-age/.9) end
        if fallSprite then
            local frame=0
            for _,at in ipairs({.2,.38,.57,1.35,1.85,2.45,3.05}) do
                if age>=at then frame=frame+1 end
            end
            fallSprite.textureRect=D.Rect(frame%4*256,frame//4*256,256,256)
            fallSprite.position=people[1].n.position
        end
        if warehouse then warehouse(sceneTime,age,people) end
        if perform then perform(age,reply==2 and .65 or 1) end
        if saltAction then saltAction(age,dt) end
        if #inserts>0 and age>=1.6 then
            for _,n in ipairs(inserts) do n.visible=false end
            inserts={}
            speech.node.visible=true
        end


        if hint then hint.opacity=math.min(1,math.max(0,(age-8)*2)) end
        return ended
    end)
    return root
end
return M
