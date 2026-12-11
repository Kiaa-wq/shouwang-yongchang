local startingHealth=require("Game.combat-balance").health
local D,V=Dora,Dora.Vec2
local book=require("Game.endless-page-turn")
local Skin=require("Game.endless-ui-skin")
local chats=require("Game.story-chats")

return function(act,done,session,fromWestPatrol,regroup)
    local function saveTown()
        require("Game.save-slots").write(session,regroup and "battle" or "town",session.page)
    end
    if act==1 and not regroup then
        local market=session.market or {}
        session.market=market
        if market.patrolEarned==nil then
            if session.newTownTutorial or market.coins==nil then
                market.coins,market.packSlots,market.patrolEarned=30,1,0
            else
                -- Keep existing purchases and visits when resuming a pre-tutorial save.
                local visits=session.townVisits or {}
                local visitedShop=visits[3] or visits[8] or visits[10]
                market.packSlots=(next(visits) or market.ranged or market.coins<30) and 2 or 1
                market.patrolEarned=visitedShop and 45 or 0
            end
            session.newTownTutorial=nil
            saveTown()
        end
    end
    local tutorial=act==1 and not regroup and session.market and session.market.patrolEarned~=nil
    local bag=require("Game.market-goods").ensure(session)
    local row=regroup and {[12]="乡兵",[13]="先在镇上歇歇，补给齐了，我带你回去。",[14]="走，回战场。"} or chats[act]
    local root=D.Node()
    root.size=D.Size(960,540)
    require("Game.scene-music").play("town")
    root:addTo(D.Director.entry)
    root.touchEnabled,root.keyboardEnabled=true,true
    local west,east=-936,2064
    local world=D.Node();world:addTo(root)
    local half=(east-west)/2
    for i=0,1 do
        local bg=D.Sprite("Game/assets/images/scenes/market-detail-"..i..".png")
        bg.anchor=V(0,0)
        bg.position=V(west+i*half,0)
        bg.scaleX,bg.scaleY=half/bg.width,540/bg.height
        bg:addTo(world)
    end
    local fromEast=act%2==0
    local hero={x=fromWestPatrol and west+86 or fromEast and east-60 or west+60,dir=fromEast and -1 or 1,
        held={},grounded=true,state="idle",alt=0,vy=0,t=0,w=0}
    local actors=D.Node();actors.y=-62;actors.order=4;actors:addTo(world)
    local art=require("Game.hero-art")
    local drawHero=art.renderer(actors,function() end,{gear={},quiver=D.Node(),stringInk=D.DrawNode(),heldAmmo={}})
    local function cel(node,index,columns)
        node.textureRect=D.Rect(index%columns*256,index//columns*216,256,216)
        node.size=D.Size(256,216)
    end
    drawHero(hero,0)
    local isOfficer=act==2 or act==6
    local roles={0,0,0,1,0,0,0,0,0,2}
    local folder="Game/assets/images/characters/villagers/"
    local isSentry=row[12]=="乡兵" or row[12]=="守门乡兵"
    local isWangPei=row[12]=="王沛"
    local posePrefix=({["乡兵"]="town-sentry",["守门乡兵"]="town-sentry",["王沛"]="wang-pei",["王德"]="wang-de",["王叔杲"]="wang-shugao",["孩子的母亲"]="child-mother",["修墙百姓"]="town-resident",["孩子"]="shelter-child"})[row[12]]
    local watchStep=isWangPei and .22 or .20
    local talkStep=isWangPei and .18 or .17
    local questX=row[12]=="王叔杲" and -140 or isWangPei and -384 or isSentry and (act==5 and east-100 or 1670) or row[12]=="王德" and 1075 or row[12]=="孩子的母亲" and 1710 or 780
    local questY=row[12]=="王叔杲" and 89 or isWangPei and 91 or isSentry and 59 or 71
    local npc=D.Sprite(folder..(posePrefix and posePrefix..(posePrefix=="wang-de" and "-reading.png" or "-watch.png") or isOfficer and "wang-de-escort.png" or "villager-"..roles[act]..".png"))
    npc.anchor=V(.5,0)
    local size=88/npc.height
    if isOfficer and not posePrefix then cel(npc,0,4);size=.5;npc.anchor=V(.5,8/216) end
    npc.position=V(questX,questY);npc.scaleX,npc.scaleY=size,size;npc:addTo(world)
    local questTalk
    if posePrefix then
        questTalk=D.Sprite(folder..posePrefix.."-talk.png")
        questTalk:addTo(world)
        for _,pose in ipairs({npc,questTalk}) do
            pose.textureRect=D.Rect(0,0,320,320)
            pose.size=D.Size(320,320)
            pose.anchor=V(.5,10/320)
            pose.position=V(questX,questY)
            local scale=row[12]=="孩子" and .23 or .33
            pose.scaleX,pose.scaleY=-scale,scale
        end
        questTalk.visible=false
    end
    local watchTime,talkTime=0,0
    local function cameraX() return math.max(west,math.min(east-960,hero.x-480)) end
    world.x=-cameraX()
    local idle=0
    local inventoryLayer=D.Node();inventoryLayer:addTo(root);inventoryLayer.order=100
    local lastVitals=session.townVitals or {hp=startingHealth,maxhp=startingHealth,poise=0}
    local vitals={hp=lastVitals.hp,maxhp=lastVitals.maxhp,poise=lastVitals.poise}
    local view=require("Game.dialogue-view").new(root,"Game/assets/fonts/sarasa-mono-sc-regular.ttf")
    view.body.textWidth=710
    local dialog,label,speaker,say=view.node,view.label,view.speaker,view.body
    dialog.order=20
    local dialogX,dialogScale=view.x,view.scale
    local hint=label(800,31,14);hint.color3=D.Color3(0xe7d0a4)
    local slip=require("Game.dialogue-slip")
    local slips,pressed={},nil
    local choiceY=24
    local selected=1
    local function focusChoice(i)
        selected=i
        for j,n in ipairs(slips) do n.opacity=j==i and 1 or .55 end
    end
    local function choiceAt(x,y)
        y=y-choiceY
        if y<0 or y>slip.height then return end
        local inset=6*math.abs(2*y/slip.height-1)
        for i,n in ipairs(slips) do
            if n.visible and x>=n.x+inset and x<=n.x+slip.width-inset then return i end
        end
    end
    local state,answer=0,0
    local stalls={
        {x=185,id=3,name="铁匠铺 · 陈师傅",offer="长枪、刀、弓、火铳，各有各的用处。挑一件，我替你看看用料。",action="翻看兵谱"},
        {x=455,id=8,name="酒楼 · 掌柜",offer="今日的黄鱼刚下船。趁热吃，还是包些干粮上路？",action="看看食单"},
        {x=684,id=10,name="杂货铺 · 店小二",offer="客官要备些什么？铁料、木料、麻线，都标好了价。",action="挑选货物"},
    }
    local gateGuard={x=west+178,name="西门乡兵",range=72,y=152}
    local guardPoses={}
    for _,pose in ipairs({"watch","talk"}) do
        local node=require("Game.story-actor")(world,gateGuard.x,54,10,pose=="talk")
        node.order=3
        node.visible=pose=="watch"
        guardPoses[pose]=node
    end
    local function nearGuard() return math.abs(hero.x-gateGuard.x)<gateGuard.range end
    local mapNpcs={gateGuard,{x=questX,name=row[12],range=82,y=npc.y+105}}
    for _,stall in ipairs(stalls) do
        mapNpcs[#mapNpcs+1]={x=stall.x,name=stall.name:match("· (.+)$"),range=72,headX=stall==stalls[1] and 216 or stall.x,y=stall==stalls[1] and 180 or 169}
    end
    local hud=require("Game.hud")(root,nil,nil,true)
    hud.layer.order=10
    hud.setMap("Game/assets/images/scenes/market-panorama.jpg",west,east-west,mapNpcs)
    local inventory=require("Game.inventory")(inventoryLayer)
    inventory.refresh(bag)
    local seals={"关","事","锻","食","货"}
    local streetBar=D.Node();streetBar:addTo(hud.layer)
    Skin.sign(streetBar,270,6,420,24)
    local streetText=Skin.label(streetBar,"",480,18,13,0xf4d6a1)
    local signs={}
    for i,resident in ipairs(mapNpcs) do
        local tag=D.Node();tag.position=V(resident.headX or resident.x,resident.y+12);tag:addTo(world,9)
        local ink=D.DrawNode();ink:addTo(tag)
        local function stroke(points,color)
            local vertices={}
            for j=1,#points,2 do vertices[#vertices+1]=V(points[j],points[j+1]) end
            ink:drawPolygon(vertices,D.Color(color))
        end
        -- Overlapping brush loads leave translucent edges and broken dry tips.
        stroke({-70,-4,-52,-11,17,-10,60,-6,72,1,44,7,-13,11,-55,9},0x702b3833)
        stroke({-67,4,-55,-7,-31,-9,34,-7,64,-1,52,5,21,9,-28,9},0xee222e29)
        stroke({-56,-7,-34,-11,37,-8,57,-5,19,-6,-16,-7},0xb83f4b40)
        for j=1,5 do
            local y=j*2-8
            ink:drawSegment(V(-68+j%3*3,y),V(-45,y+2),.4,D.Color(0xaa344037))
            ink:drawSegment(V(45,y+2),V(61+(j*7)%12,y+4),.35,D.Color(0xa8485146))
        end
        Skin.plate(tag,-52,-6.5,13,13,0xff9c4934)
        Skin.label(tag,seals[i],-45.5,0,10,0xffe5bb,true)
        Skin.label(tag,resident.name,7,1,16,0xffedc9,true)
        local prompt=D.Node();prompt:addTo(tag)
        Skin.plate(prompt,-31,-23,62,12,0xe52a332d)
        Skin.label(prompt,"〔 F 交谈 〕",0,-17,11,0xffefd3)
        prompt.visible=false
        signs[resident]={tag=tag,prompt=prompt}
    end
    session.townVisits=session.townVisits or {}
    local visited=session.townVisits
    local function remainingVisits()
        local n=0
        for _,stall in ipairs(stalls) do
            if not visited[stall.id] then n=n+1 end
        end
        return n
    end
    local function townGoal()
        if bag.packSlots==1 then return "按 Tab 打开背包，花30文开第二格" end
        if bag.patrolEarned<45 then return "找西门乡兵，出城挣赏钱 "..math.floor(bag.patrolEarned).."/45" end
        if remainingVisits()>0 then
            for _,stall in ipairs(stalls) do
                if not visited[stall.id] then return "拜访"..stall.name:match("^([^ ]+)").."　"..(3-remainingVisits()).."/3" end
            end
        end
        return "去右侧港口，与乡兵交谈"
    end
    local shop
    local function talkingTo(stall)
        return shop==stall and (state==5 or state==7)
    end
    for index,stall in ipairs(stalls) do
        local trader=D.Sprite("Game/assets/images/characters/villagers/market-traders.png")
        local width=math.floor(trader.width/3)
        local height=trader.height
        trader.textureRect=D.Rect((index-1)*width,0,width,height)
        trader.size=D.Size(width,height)
        trader.anchor=V(.5,0)
        trader.position=V(stall.x,65)
        local scale=93/height
        trader.scaleX,trader.scaleY=scale,scale
        trader:addTo(world)
        if index==1 then
            -- Background anvil top at (290,487) in the 1672 x 941 painting.
            local floorY=71
            local shadow=D.Sprite("Game/assets/images/characters/villagers/smith-ground-shadow.png")
            -- Keep the shoe contact shadow to the left of the stump.
            local shoeShadowWidth=38
            shadow.textureRect=D.Rect(0,0,shoeShadowWidth,shadow.height)
            shadow.size=D.Size(shoeShadowWidth,shadow.height)
            shadow.anchor=V(0,.5)
            shadow.position=V(167,floorY)
            shadow.scaleX,shadow.scaleY=.86,.7
            shadow:addTo(world)
            trader.order=1
            local work=D.Sprite("Game/assets/images/characters/villagers/smith-forging-swing.png")
            work.anchor=V(0,1)
            work.scaleX,work.scaleY=.34,.36
            work.position=V(223-165*.34,floorY+310*.36)
            work:addTo(world)
            local function frame(n)
                work.textureRect=D.Rect((n%4)*320,math.floor(n/4)*320,320,320)
                work.size=D.Size(320,320)
            end
            frame(0)
            local front=D.Sprite("Game/assets/images/scenes/market-anvil-current.png")
            front.anchor=V(0,1)
            front.scaleX,front.scaleY=3000/2172,540/396
            front.position=V(west+819*front.scaleX,(551-460)*front.scaleY)
            front.order=2
            front:addTo(world)

            trader.visible=false
            local idle=D.Sprite("Game/assets/images/characters/villagers/smith-talk-idle.png")
            idle.anchor=work.anchor
            idle.position=work.position
            idle.scaleX,idle.scaleY=work.scaleX,work.scaleY
            idle:addTo(world)
            idle.visible=false
            local elapsed,idleTime=0,0
            work:schedule(function(dt)
                local talking=talkingTo(stall)
                if talking then
                    local n=math.floor(idleTime/.20)%16
                    idle.textureRect=D.Rect((n%4)*320,math.floor(n/4)*320,320,320)
                    idle.size=D.Size(320,320)
                    idleTime=(idleTime+dt)%3.2
                else
                    idleTime=0
                    elapsed=(elapsed+dt)%1.28
                    frame(math.floor(elapsed/.08)%16)
                end
                idle.visible=talking
                work.opacity=talking and 0 or 1
                return false
            end)
        else
            local prefix=index==2 and "innkeeper" or "clerk"
            trader.visible=false
            local function merchantSprite(name)
                local node=D.Sprite(folder..name)
                node.textureRect=D.Rect(0,0,320,320)
                node.size=D.Size(320,320)
                node.anchor=V(.5,10/320)
                node.position=trader.position
                node.scaleX,node.scaleY=.33,.33
                node:addTo(world)
                return node
            end
            local work=merchantSprite(prefix.."-work.png")
            local talk=merchantSprite(prefix.."-talk.png")
            talk.visible=false
            local workTime,talkTime=0,0
            trader:schedule(function(dt)
                local speaking=talkingTo(stall)
                local n
                if speaking then
                    n=math.floor(talkTime/.19)%16
                    talkTime=(talkTime+dt)%3.04
                else
                    n=math.floor(workTime/.14)%16
                    workTime=(workTime+dt)%2.24
                    talkTime=0
                end
                local node=speaking and talk or work
                node.textureRect=D.Rect((n%4)*320,math.floor(n/4)*320,320,320)
                talk.visible=speaking
                work.visible=not speaking
                return false
            end)
        end
    end
    local status=label(716,111,14);status.color3=D.Color3(0xe7d0a4)
    local counter=require("Game.market-shop")(root,bag)
    local face,shownState,fullText,count,elapsed,shown
    local function reveal(n)
        if state==5 and n==count and not visited[shop.id] then visited[shop.id]=true;saveTown() end
        shown=n
        view.write(fullText,n)
        for _,n in ipairs(slips) do n.visible=shown==count end
        hint.visible=shown==count
    end
    local dialogBaseY=dialog.y
    local function draw()
        if shownState==state then return end
        for _,n in ipairs(slips) do n:removeFromParent() end
        slips,pressed={},nil
        guardPoses.watch.visible=state~=8
        guardPoses.talk.visible=state==8
        local choiceLift=act==7 and (state==1 or state==2 or state==3) and 402 or 0
        choiceY=24+choiceLift
        dialog.y=dialogBaseY+choiceLift
        shownState=state
        dialog.visible=state~=0 and state~=7
        if state==0 or state==7 then return end
        if face then face:removeFromParent() end
        local name,path
        local merchant=state==5
        if state==8 then
            name=gateGuard.name;path=folder.."town-sentry-portrait.png"
        elseif merchant then
            name=shop.name:match("· (.+)$")
            path=folder.."market-traders.png"
        elseif state==2 then
            name="陈石头";path="Game/assets/images/characters/chen/portrait.png"
        elseif isSentry then
            name=row[12];path=folder.."town-sentry-portrait.png"
        else
            name=row[12]
            local key=posePrefix.."-face"
            path="Game/assets/images/story/"..key..".png"
        end
        face=D.Sprite(path)
        if merchant then
            local index=shop==stalls[1] and 0 or shop==stalls[2] and 1 or 2
            local side=math.floor(face.height*.31)
            face.textureRect=D.Rect(math.floor(face.width*(index+.5)/3-side/2),0,side,side)
            face.size=D.Size(side,side)
        end
        if state==8 or (isSentry and not merchant and state~=2) then
            face.textureRect=D.Rect(300,70,410,410)
            face.size=D.Size(410,410)
        end
        face.scaleX,face.scaleY=108/face.width,108/face.height
        face.position=V(104,77);face:addTo(dialog)
        require("Game.typewriter").play(speaker,name.."：")
        status.text=merchant and ("银钱 %d 文"):format(bag.coins) or ""
        hint.text=""
        if state==8 then
            fullText=tutorial and bag.patrolEarned<45 and "西门外有倭寇，每击退一人得五文。挣足四十五文，按 X 回城。" or "是否出西城门？城外倭寇渐多，每击退一人得五文。"
            slips={slip.new(root,259,choiceY,"出城迎敌"),slip.new(root,503,choiceY,"留在城中")}
            focusChoice(2)
            for _,n in ipairs(slips) do n.order=dialog.order+1 end
        elseif state==5 or state==1 then
            local leads={[3]="值夜的乡兵？刚去东头换班了。你找他有急事？",[8]="天快黑了。拿上这盏灯，去仓门下找人。",[10]="你往右瞧，仓门下站着的就是。快去，我把门板上了。"}
            fullText=state==5 and (act==1 and not visited[shop.id] and leads[shop.id] or shop.offer) or row[13]
            slips={slip.new(root,259,choiceY,state==5 and shop.action or (regroup and "重返战场" or act==1 and "领路去盐滩" or act==3 and "我跟你去接人" or act==4 and "托她打听妹妹" or act==6 and "提灯随船接人" or act==7 and "指出落水的河弯" or act==9 and "带孩子看基石" or row[15] and "打听阿桑的下落" or row[14])),
                slip.new(root,503,choiceY,state==5 and "告辞" or act==7 and "稍后再来看图" or "先歇一会儿")}
            focusChoice(1)
            for _,n in ipairs(slips) do n.order=dialog.order+1 end
        elseif state==9 then fullText=row[15];hint.text="点击或回车确认"
        elseif state==2 then fullText=row[14];hint.text="点击或回车确认"
        else fullText="好，我在这儿等你。";hint.text="点击或回车收起" end
        count=utf8.len(fullText);elapsed=0;reveal(0)
    end
    local function beginInteraction(nextState)
        state=nextState;draw()
    end
    local exitHint=label(851,111,14)
    exitHint.color3=D.Color3(0xffddaa);exitHint.text="Esc  退出互动"
    local guide=D.Node();guide:addTo(root,19)
    local showTasks=Skin.taskGuide(guide,tutorial and 235 or nil)
    local finishing=false
    local finishTime=0
    local objective=regroup and "整备后找港口乡兵重返战场" or act==5 and "去最右侧码头，与乡兵打听阿桑" or act==1 and "去找右侧港口的乡兵" or ("与"..row[12].."交谈")
    local lastTasks
    local function updateGuide(dt)
        if finishing then finishTime=finishTime+dt end
        if tutorial then
            local body=(finishing and "已完成 · " or "")..townGoal()
            if body~=lastTasks then showTasks("初入永昌",body);lastTasks=body end
            return
        end
        local lines={finishing and "已完成 · "..objective or objective}
        local left=remainingVisits()
        if left>0 then lines[#lines+1]="访城中三家店主　"..(3-left).."/3" end
        if not visited.west and not regroup then lines[#lines+1]="与西门乡兵交谈　0/1" end
        local body=table.concat(lines,"\n")
        if body~=lastTasks then showTasks("返镇任务",body);lastTasks=body end
    end
    local function input(k,x,y)
        if book.busy() then return end
        if (k=="escape" or k=="esc") and state~=0 and state~=4 then
            if state==7 then counter.input("escape") end
            state=0;draw()
            return
        end
        if state==7 then
            if counter.input(k,x,y) then state=0;draw() end
            if k=="return" or k=="enter" or k=="tap" or k=="u" or k=="b" then saveTown() end
            inventory.refresh(bag)
            return
        end
        if (state==1 or state==5 or state==8) and k=="tap" and shown==count then
            local i=choiceAt(x,y)
            if pressed then focusChoice(selected) end
            local selected=i and i==pressed
            pressed=nil
            if not selected then return end
            k=tostring(i)
        end
        if state~=0 and k=="tap" then
            x,y=(x-dialogX)/dialogScale,(y-4)/dialogScale
        end
        if state~=0 and k=="tap" and (x<26 or x>934 or y<12 or y>140) then return end
        if state~=0 and shown and shown<count then
            if k=="tap" or k=="return" or k=="space" or k=="1" or k=="2" then reveal(count) end
            return
        end
        if state==1 or state==5 or state==8 then
            if k=="a" or k=="d" then focusChoice(k=="a" and 1 or 2);return end
            if k=="return" or k=="enter" then k=tostring(selected) end
        end
        if state==4 then return end
        if state==8 then
            if k=="1" then
                if require("Game.tide-transition").busy() then return end
                state=4;require("Game.tide-transition").play(function()
                root:removeFromParent()
                require("Game.main").start("patrol",function()
                    if tutorial and bag.patrolEarned>=45 then bag.tutorialReturned=true end
                    saveTown()
                    require("Game.story-town")(act,done,session,true)
                end,session)
                end)
                return
            elseif k=="2" then state=0 end
        elseif state==5 then
            if k=="1" then
                state=7;counter.open(shop==stalls[1] and "forge" or shop==stalls[2] and "inn" or "supplies")
            elseif k=="2" or k=="escape" then state=0 end
        elseif state==0 then
            if k~="f" or not hero.grounded or hero.state~="idle" then return end
            if not regroup and nearGuard() then
                if tutorial and bag.packSlots==1 then return end
                if not visited.west then visited.west=true;saveTown() end
                beginInteraction(8);return end
            for _,stall in ipairs(stalls) do
                if math.abs(hero.x-stall.x)<72 then
                    if tutorial and (bag.packSlots==1 or bag.patrolEarned<45) then return end
                    shop=stall;beginInteraction(5);return
                end
            end
            if math.abs(hero.x-questX)<82 and (not tutorial or bag.packSlots==2 and bag.patrolEarned>=45 and remainingVisits()==0) then beginInteraction(1);return end
        elseif state==1 then
            if k=="1" then state=2
            elseif k=="2" then state=3 end
        elseif k=="return" or k=="space" or k=="tap" then
            if state==2 and row[15] then state=9;draw();return end
            if state==2 or state==9 then state=4;finishing=true;dialog.visible=false;return end
            state=0
        end
        draw()
    end
    local sprint=require("Game.sprint")
    local mover=hero
    local preview,raiders=nil,require("Game.raider-runtime")
    local actions={weaponId=hero.w,targetIndex=1}
    actions.weapon=function() end
    actions.target=function(target)
        if preview then preview:removeFromParent();preview=nil end
        local x=math.max(west+40,math.min(east-40,hero.x+hero.dir*135))
        if target.kind then
            local enemy=raiders.spawn(actors,target.kind,x)
            enemy.dir=x>hero.x and -1 or 1;raiders.draw(enemy)
            preview=enemy.sprite
        elseif target.dummy then
            preview=D.Node();preview.position=V(x,90);preview:addTo(actors)
            local y=0
            for _,part in ipairs({"stand","body","head"}) do
                local n=D.Sprite("Game/assets/images/training/dummy-"..part..".png")
                n.anchor=V(.5,0);n.y=y;n.scaleX,n.scaleY=.4,.4;n:addTo(preview);y=y+n.height*.4
            end
        end
    end
    require("Game.training-scenes").track(root,false,actions)
    local handledEsc=false
    local held=mover.held
    root:slot("KeyDown",function(k)
        k=k:lower()
        if book.busy() or hud.open() then return end
        if state==0 and (k=="escape" or k=="esc") and inventory.open() then handledEsc=true end
        if state==0 and inventory.key(k,bag,function(food)
            vitals.hp=math.min(vitals.maxhp,vitals.hp+food.hp)
            session.townVitals=vitals
        end) then
            if k=="e" or k=="q" or k=="2" then saveTown() end
            return
        end
        if state~=0 and (k=="a" or k=="d") then
            if state==7 then input(k)
            elseif state==1 or state==5 or state==8 then
                if shown<count then reveal(count) end
                focusChoice(k=="a" and 1 or 2)
            end
            return
        end
        if state~=0 or held[k] then return end
        sprint.press(mover,k);held[k]=true
        if hero.grounded and hero.state=="idle" then
            if k=="space" then
                hero.grounded=false;hero.vy=420;hero.airTime=0
                hero.jumpForward=held.a or held.d or held.left or held.right
            elseif k:find("shift",1,true) then hero.state="dodge";hero.t=0 end
        end
    end)
    root:slot("KeyUp",function(k)
        k=k:lower();sprint.release(mover,k);held[k]=nil
        if book.busy() then return end
        if k=="escape" or k=="esc" then
            if handledEsc then handledEsc=false;return end
            if hud.open() or state==0 then hud.toggle();hud.paintMenu();return end
        end
        if hud.open() then hud.key(k);hud.paintMenu();return end
        if not inventory.open() and k~="a" and k~="d" then input(k) end
    end)
    root:slot("TapBegan",function(t)
        if (state==1 or state==5 or state==8) and shown==count then
            pressed=choiceAt(t.location.x,t.location.y)
            if pressed then slips[pressed].opacity=.78 end
        end
    end)
    root:slot("TapEnded",function(t) if not hud.open() then input("tap",t.location.x,t.location.y) end end)
    draw()
    root:schedule(function(dt)
        streetBar.visible=state==0 and not inventory.open() and not hud.open()
        local scale=math.min(D.View.size.width/960,D.View.size.height/540)
        root.scaleX,root.scaleY=scale,scale
        if hud.open() then return false end
        if state~=0 and shown<count then
            elapsed=elapsed+dt
            local n=math.min(count,math.floor(elapsed*24))
            if n>shown then reveal(n) end
        end
        local axis=not inventory.open() and state==0 and (((held.d or held.right) and 1 or 0)-((held.a or held.left) and 1 or 0)) or 0
        local running=axis~=0 and hero.runDir==axis
        hero.t=hero.t+dt
        local speed=axis*(running and 291.1 or 120)
        if hero.state=="dodge" then
            speed=hero.dir*(hero.t<.24 and sprint.dodgeSpeed or 0)
            if hero.t>=.40 then hero.state="idle" end
        elseif axis~=0 then hero.dir=axis end
        if not hero.grounded then
            hero.airTime=hero.airTime+dt;hero.vy=hero.vy-1000*dt
            hero.alt=math.max(0,hero.alt+hero.vy*dt)
            if hero.alt==0 and hero.vy<0 then hero.grounded=true;hero.vy=0 end
        end
        local oldX=hero.x
        hero.x=math.max(west+28,math.min(east-28,hero.x+speed*dt))
        art.advance(hero,math.abs(hero.x-oldX),running)
        idle=idle+dt
        drawHero(hero,idle)
        guide.visible=(state~=7 and (state~=4 or finishing)) and not inventory.open()
        exitHint.visible=state~=4
        if guide.visible then updateGuide(dt) end
        if finishing and finishTime>=1.1 and not require("Game.tide-transition").busy() then
            require("Game.tide-transition").play(function() root:removeFromParent();done() end);return true end
        if posePrefix then
            local speaking=(state>=1 and state<=3) or state==9
            local pose,n
            if speaking then
                pose,n=questTalk,math.floor(talkTime/talkStep)%16
                talkTime=(talkTime+dt)%(16*talkStep)
            else
                pose,n=npc,math.floor(watchTime/watchStep)%16
                watchTime=(watchTime+dt)%(16*watchStep)
                talkTime=0
            end
            pose.textureRect=D.Rect(n%4*320,n//4*320,320,320)
            npc.visible=not speaking
            questTalk.visible=speaking
        else
            npc.scaleY=size*(1+.009*math.sin(idle*2))
        end
        local closest,distance
        if state==0 then
            for _,resident in ipairs(mapNpcs) do
                local d=math.abs(hero.x-resident.x)
                if d<resident.range and (not distance or d<distance) then closest,distance=resident,d end
            end
        end
        if streetBar.visible then
            local canTalk=closest and hero.grounded and hero.state=="idle" and not (regroup and closest==gateGuard)
            local controls=canTalk and ("F 交谈 · "..closest.name) or "A/D 行走　·　空格 跳跃"
            local message=controls.."　·　Tab 行囊　·　Esc 菜单"
            if streetText.text~=message then streetText.text=message end
        end
        for resident,sign in pairs(signs) do
            sign.tag.visible=state==0 and not inventory.open()
            sign.prompt.visible=resident==closest and not (regroup and resident==gateGuard)
        end
        world.x=-cameraX()
        vitals.x=hero.x;hud.layer.visible=state==0
        hud.render(vitals,bag.coins,"城镇",nil,"","",cameraX(),nil,nil,false)
        return false
    end)
end
