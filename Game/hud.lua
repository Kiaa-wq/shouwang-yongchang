return function(parent,training,menuOnly,endless)
    local D,V,C=Dora,Dora.Vec2,Dora.Color
    local Focus=require("Game.focus")
    local trainingFont="Game/assets/fonts/sarasa-mono-sc-regular.ttf"
    local layer=D.Node();layer:addTo(parent);layer.order=100
    local status=D.Node();status:addTo(layer)
    local target=status
    local function draw(parentNode) local n=D.DrawNode();n:addTo(parentNode or target);return n end
    local function rect(node,x,y,w,h,color)
        if w>0 then node:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},C(color)) end
    end
    local function label(x,y,size,text,control,font,parentNode)
        local l=D.Label(font or "Game/assets/fonts/LXGWWenKai-Regular.ttf",size);l:addTo(parentNode or target)
        l.anchor=V(0,.5);l.position=V(x,y);l.text=text;return l
    end
    local function image(path,x,y,w,h,parentNode)
        local s=D.Sprite(path);s:addTo(parentNode or target);s.position=V(x,y);s.scaleX=w/s.width;s.scaleY=h/s.height
        return s
    end
    local function originalStatus()
        local panel=draw()
        panel:drawPolygon({V(43,531),V(218,531),V(209,509),V(43,509)},C(0xf0203232))
        panel:drawSegment(V(48,530),V(215,530),.5,C(0xffa28659))
        panel:drawPolygon({V(43,509),V(205,509),V(195,488),V(43,488)},C(0xe426302e))
        image("Game/assets/images/ui/hud-portrait-bezel.png",43,506,55,55)
        image("Game/assets/images/characters/chen/portrait.png",43,506,33,33)
        local ring=draw()
        local lastHealth
        local function arc(node,radius,fraction,width,color)
            local steps=math.ceil(fraction*80)
            local prev=V(43,506+radius)
            for i=1,steps do
                local angle=2*math.pi*fraction*i/steps
                local point=V(43+radius*math.sin(angle),506+radius*math.cos(angle))
                node:drawSegment(prev,point,width,C(color))
                prev=point
            end
        end
        local function paintHealth(fraction)
            if fraction==lastHealth then return end
            lastHealth=fraction
            ring:clear()
            arc(ring,21,1,2.9,0xff392e2b)
            arc(ring,21,fraction,2.55,fraction<=.25 and 0xffff553e or 0xffdc6249)
            arc(ring,22.7,fraction,.55,0xffffb383)
        end
        local gaugeX,gaugeY,gaugeWidth=94,488,94
        rect(panel,gaugeX,gaugeY,gaugeWidth,4,0xff877458)
        rect(panel,gaugeX+1,gaugeY+.8,gaugeWidth-2,2.4,0xff292e2b)
        local poiseFill=draw()
        local armorDuration=require("Game.player-poise").duration
        local armorLabel=label(170,500,11,"霸体",false,trainingFont)
        armorLabel.color3=D.Color3(0xffdc84);armorLabel.visible=false
        local lastStep,lastArmored
        local targetHealth,startHealth,elapsed,duration,delay,owner
        ring:schedule(function(dt)
            if not duration then return false end
            elapsed=elapsed+dt
            local t=math.max(0,math.min(1,(elapsed-delay)/duration))
            paintHealth(startHealth+(targetHealth-startHealth)*t*t*(3-2*t))
            if t==1 then paintHealth(targetHealth);duration=nil end
            return false
        end)
        local numerals="Game/assets/fonts/controls-song.ttf"
        label(76,519,14,"陈石头",false,"Game/assets/fonts/LXGWWenKai-Regular.ttf").color3=D.Color3(0xffebce)
        local money=label(188,520,14,"",false,numerals)
        money.anchor=V(1,.5);money.color3=D.Color3(0xf2d3a2)
        local hpText,maxText
        label(192,520,10,"文",false,trainingFont).color3=D.Color3(0xd9bd96)
        label(77,500,10,"气血",false,trainingFont).color3=D.Color3(0xdcc8aa)
        hpText=label(103,500,14,"",false,numerals);hpText.color3=D.Color3(0xffeed6)
        maxText=label(137,500,11,"",false,numerals);maxText.color3=D.Color3(0xddc9ac)
        local stamina=require("Game.stamina")
        panel:drawPolygon({V(67,487),V(194,487),V(187,473),V(67,473)},C(0xf0253433))
        label(72,480,9,"体力",false,trainingFont).color3=D.Color3(0xe6d9b7)
        local staminaInk=draw()
        local staminaText=label(166,480,10,"",false,numerals)
        local lastStamina
        local function paintStamina(value)
            if lastStamina==value then return end
            lastStamina=value
            staminaInk:clear()
            for i=0,3 do
                local x=95+i*17
                local fill=math.min(1,math.max(0,value/stamina.cost-i))
                rect(staminaInk,x,477,15,6,0xff786e56)
                rect(staminaInk,x+1,478,13,4,0xff293e3c)
                rect(staminaInk,x+1,478,13*fill,4,0xff4ba797)
                rect(staminaInk,x+1,481,13*fill,1,0xfface0bf)
            end
            staminaText.text=tostring(value)
        end
        return function(p,coins)
            paintStamina(p.stamina or stamina.max)
            local health=math.max(0,math.min(1,p.hp/p.maxhp))
            if owner~=p then
                owner=p;targetHealth=health;duration=nil;paintHealth(health)
            elseif health~=targetHealth then
                local healing=health>targetHealth
                targetHealth=health;startHealth=lastHealth;elapsed=0
                duration=healing and .85 or .38
                delay=healing and .18 or 0
            end
            local armored=p.armorLeft~=nil
            local amount=armored and p.armorLeft/armorDuration or (p.poise or 0)/100
            local step=math.floor(math.min(1,math.max(0,amount))*100+.5)
            if step~=lastStep or armored~=lastArmored then
                lastStep,lastArmored=step,armored
                poiseFill:clear()
                rect(poiseFill,gaugeX+1,gaugeY+.8,(gaugeWidth-2)*step/100,2.4,
                    armored and 0xffedc982 or 0xffbda176)
                armorLabel.visible=armored
            end
            hpText.text=tostring(math.ceil(p.hp))
            maxText.x=hpText.x+hpText.width+3
            maxText.text="/ "..math.ceil(p.maxhp)
            money.text=tostring(coins)
        end
    end
    local trainingSkin=training and require("Game.endless-ui-skin")
    local updateStatus=(endless or training) and require("Game.endless-player-status")(status) or originalStatus()
    rect(draw(layer),739,483,209,44,0x7137494d)
    local mapLayer=D.Node();mapLayer:addTo(layer)
    local mapImage=image("Game/assets/images/ui/hud-map.jpg",843,505,198,31,mapLayer)
    local bars=draw(layer)
    target=layer
    local guide,updateGuide
    if training then
        guide=D.Node()
        guide:addTo(layer)
        local setTask=trainingSkin.taskGuide(guide)
        local previous
        updateGuide=function(p)
            local instruction=p.w==0 and "按 2 长枪 · 3 双手刀\n按 4 弓 · 5 火铳"
                or p.practiced and "自由练习 · 按数字键换武器"
                or "靠近目标，按 J 练习攻击"
            if instruction~=previous then
                setTask("演武任务",instruction)
                previous=instruction
            end
        end
    end
    local sheet=D.Node();sheet:addTo(menuOnly and parent or layer);sheet.order=1000;sheet.visible=false
    if menuOnly then layer.visible=false end
    local grid=D.DrawNode();grid:addTo(sheet)
    local bottom=training and 38 or 185
    local skin
    if training then
        -- Two facing paper leaves inside the dark cloth cover.
        rect(grid,-960,-540,2880,1620,0x710e1615)
        rect(grid,210,bottom-4,548,492-bottom,0x77302b23)
        rect(grid,206,bottom,548,492-bottom,0xffa59470)
        rect(grid,207,bottom+1,546,490-bottom,0xff223030)
        rect(grid,215,bottom+57,530,385-bottom,0xffbba889)
        rect(grid,218,bottom+60,260,379-bottom,0xffe8dcc2)
        rect(grid,482,bottom+60,260,379-bottom,0xffefe4ce)
        rect(grid,474,bottom+60,4,379-bottom,0xffd6c6a9)
        rect(grid,482,bottom+60,3,379-bottom,0xffcfc0a7)
        rect(grid,218,483,524,1,0xff7d7762)
        rect(grid,221,452,4,23,0xffbc664c)
    else
        skin=require("Game.endless-ui-skin")
        rect(grid,-960,-540,2880,1620,0xb81e211e)
        skin.ledgerBook(sheet)
    end
    local function cell(x,y,size,text,control)
        local l=D.Label(control and trainingFont
            or "Game/assets/fonts/LXGWWenKai-Regular.ttf",size);l:addTo(sheet)
        l.anchor=V(0,.5);l.position=V(x,y);l.text=text;return l
    end
    if skin then skin.label(sheet,"游戏设置",256,397,41,0x4f3024,true)
    else cell(234,464,25,"游戏设置",true).color3=D.Color3(0xf3dfb7) end
    local columns={
        {{"A / D","按住奔跑"},{"空格","跳跃"},{"Shift","闪避"}},
        {{"J","普通攻击"},{"U","武器招式"},{"回车","入场 / 下一关"},{"R","战败后重试"},{"Esc","返回游戏"}}
    }
    if training then
        columns={
            {{"A / D","按住奔跑"},{"空格","跳跃"},{"Shift","闪避"},{"J","普通攻击"},{"U","武器招式"},{"R","重新开始训练"},{"Esc","返回游戏"}},
            {}
        }
        for _,weapon in ipairs(training.weapons) do
            columns[2][#columns[2]+1]={weapon.key,weapon.label}
        end
        table.insert(columns[2],{"Tab / Q / E","背包 / 换食 / 食用"})
        table.insert(columns[2],{"T","假人抬手"})
        table.insert(columns[2],{"H / Y","受击 / 致命"})
    end
    local slots={{},{}}
    for col,rows in ipairs(columns) do
        local x=skin and (col==1 and 74 or 524) or 222+(col-1)*265
        local heading=col==1 and "身法与行动" or (training and "兵器与操练" or "战斗与关卡")
        local top=skin and (col==1 and 307 or 436) or 421
        if skin then
            skin.label(sheet,heading,x+10,top,20,0x813e29,true).anchor=V(0,.5)
            rect(grid,x+10,top-16,331,1,0x807d5936)
        else
            cell(x+14,top,19,heading).color3=D.Color3(0x503e30)
            rect(grid,x+14,404,222,1,0xffb7a581)
        end
        for i=1,#rows do
            local y=top-36-(i-1)*31
            local trim=D.DrawNode();trim:addTo(sheet)
            rect(trim,x+12,y-10,76,21,0xffa39679)
            rect(trim,x+13,y-8,74,18,0xfff5eddd)
            rect(trim,x+98,y-15,138,1,0xffd9cbb0)
            local key=cell(x+50,y+1,13,"",true)
            key.anchor=V(.5,.5);key.color3=D.Color3(0x554535)
            local action=cell(x+98,y+1,15,"",true)
            action.color3=D.Color3(0x292e2b)
            slots[col][i]={key,action,trim}
        end
    end
    local menuButtons=D.Node();menuButtons:addTo(sheet)
    local volume=skin and require("Game.volume-sliders")(sheet,100,548,109,155)
    local opened=false
    local controls
    local focus, refreshMenu
    local targetButtons, weaponButtons = {}, {}
    local weaponsAvailable=false
    local awayFromCamp=false
    local targetsAvailable=true
    local sceneHeader,sceneLinks
    local scenesExpanded=false
    local targetsOpen,weaponsOpen=true,true
    local function updateTouch()
        if not controls then return end
        controls.visible=not opened
        if sceneHeader then
            sceneHeader.touchEnabled=not opened
            for i,link in ipairs(sceneLinks) do
                local visible=scenesExpanded and (i~=3 or awayFromCamp)
                link.node.visible=visible
                link.node.touchEnabled=visible and not opened
            end
        end
        for _,button in ipairs(targetButtons) do button.node.visible=targetsOpen;button.node.touchEnabled=targetsOpen and targetsAvailable and not opened end
        for _,button in ipairs(weaponButtons) do button.node.visible=weaponsOpen;button.node.touchEnabled=weaponsOpen and not opened and weaponsAvailable end
    end
    local function toggle()
        opened=not opened
        sheet.visible=opened
        if opened then focus.reset();if volume then volume.refresh() end end
        updateTouch()
    end
    local api={status=status,sideExpanded=function() return targetsOpen or weaponsOpen or scenesExpanded end,toggle=toggle,open=function() return opened end,layer=layer,
        key=function(k) return opened and focus.key(k) end}
    local function pin(x,y,rim,center)
            bars:drawPolygon({V(x-4.8,y-2),V(x,y-14),V(x+4.8,y-2)},C(0xff1b2930))
            bars:drawPolygon({V(x-3,y-2),V(x,y-11),V(x+3,y-2)},C(rim))
            bars:drawDot(V(x,y),6.5,C(0xff1b2930))
            bars:drawDot(V(x,y),4.8,C(rim))
            bars:drawDot(V(x,y),3.1,C(center))
    end
    local mapLeft,mapWidth,mapNpcs
    function api.setMap(path,left,width,npcs)
        mapLeft,mapWidth,mapNpcs=left,width,npcs
        local sprite=assert(D.Sprite(path),path)
        local w,h=sprite.width,sprite.height
        sprite.textureRect=D.Rect(0,h*.28,w,h*.44)
        sprite.size=D.Size(w,h*.44)
        sprite.scaleX,sprite.scaleY=198/w,31/(h*.44)
        sprite.position=V(843,505)
        sprite:addTo(mapLayer)
        mapImage:removeFromParent()
        mapImage=sprite
    end
    local function paintButton(button,selected,enabled)
        if button.selected==selected and button.enabled==enabled then return end
        button.selected,button.enabled=selected,enabled
        button.seal.visible=selected
        button.node.opacity=enabled and 1 or .64
        button.caption.color3=D.Color3(selected and 0xffe8ba or 0xf2e6ce)
    end
    if training then
        controls=D.Node()
        controls:addTo(layer)
        controls.position=V(739,233)
        local backing=D.Node();backing:addTo(controls)
        trainingSkin.paper(backing,0,0,209,300)
        local function offsets() return targetsOpen and 30 or 126,weaponsOpen and 0 or 62 end
        local function drawPanel()
            local t,w=offsets()
            local lower=(scenesExpanded and (awayFromCamp and -143 or -111) or -47)+t+w
            backing.y=lower
            backing.scaleY=(244-lower)/300
        end
        local reflow
        local function header(name,y,action)
            local node=D.Node()
            node.size=D.Size(209,26)
            node.position=V(104.5,y)
            node:addTo(controls)
            node.touchEnabled=true
            node:slot("Tapped",action)
            trainingSkin.plate(node,8,3,100,20,0xaaf0dfc0)
            trainingSkin.plate(node,8,5,3,16,0xff944632)
            local heading=trainingSkin.label(node,name,18,13,17,0x50392b,true)
            heading.anchor=V(0,.5)
            trainingSkin.plate(node,111,12,65,1,0xaa967a54)
            return node,trainingSkin.label(node,"－",193,13,14,0x66472e)
        end
        local th,tm=header("训练对象",226,function() targetsOpen=not targetsOpen;reflow() end)
        local wh,wm=header("选择武器",68,function() weaponsOpen=not weaponsOpen;reflow() end)

        local function button(name,x,y,width,action)
            local node,caption
            node,caption=trainingSkin.button(controls,x+width/2,y,width,26,name,function()
                if node.touchEnabled then action() end
            end)
            local seal=trainingSkin.image(node,"Game/assets/images/ui/endless/lobby/lacquer.png",
                width/2,13,width,26)
            seal.order=1;seal.visible=false;caption.order=2
            caption.scaleX,caption.scaleY=.58,.58
            return {node=node,seal=seal,caption=caption}
        end
        local function leaveTraining()
            local nav=require("Game.training-scenes")
            if nav.overlay then nav.clearScene();return end
            awayFromCamp=true
            nav.overlay=D.Node()
            nav.overlay.size=D.Size(960,540)
            nav.overlay.order=900
            nav.overlay:addTo(D.Director.entry)
            controls:removeFromParent(false)
            controls:addTo(nav.overlay)
            nav.overlay:schedule(function()
                local scale=math.min(D.View.size.width/960,D.View.size.height/540)
                nav.overlay.scaleX,nav.overlay.scaleY=scale,scale
                return false
            end)
            targetsOpen,weaponsOpen,scenesExpanded=false,false,false
            weaponsAvailable=true
            reflow()
            parent:removeFromParent()
            package.loaded["Game.training"]=nil
            nav.refresh=function(actions)
                targetsAvailable=actions and actions.target~=nil or false
                weaponsAvailable=actions and actions.weapon~=nil or false
                for i,tile in ipairs(targetButtons) do paintButton(tile,actions and actions.targetIndex==i,targetsAvailable) end
                for i,tile in ipairs(weaponButtons) do paintButton(tile,actions and actions.weaponId==training.weapons[i].id,weaponsAvailable) end
                updateTouch()
            end
            api.selectTarget=function(i)
                local actions=nav.actions
                if actions and actions.target then actions.target(training.targets[i]);actions.targetIndex=i;nav.refresh(actions) end
            end
            api.selectWeapon=function(id)
                local actions=nav.actions
                if actions and actions.weapon then actions.weapon(id);actions.weaponId=id;nav.refresh(actions) end
            end
        end
        sceneLinks={}
        local sm
        sceneHeader,sm=header("章节与场景",-26,function() scenesExpanded=not scenesExpanded;reflow() end)
        sceneLinks[1]=button("永嘉场市街 · 物资商铺",7,-63,195,function()
            require("Game.tide-transition").play(function()
                leaveTraining()
                require("Game.training-scenes").market()
            end)
        end)
        sceneLinks[2]=button("浏览章节与场景",7,-95,195,function()
            require("Game.tide-transition").play(function()
                leaveTraining()
                require("Game.training-scenes").show()
            end)
        end)
        sceneLinks[3]=button("返回训练场",7,-127,195,function()
            require("Game.tide-transition").play(function()
                require("Game.training-scenes").camp()
            end)
        end)
        for _,link in ipairs(sceneLinks) do paintButton(link,false,true) end
        for i,target in ipairs(training.targets) do
            targetButtons[i]=button(target.label,7+(i-1)%2*100,192-((i-1)//2)*31,(i==#training.targets and i%2==1) and 195 or 95,
                function() api.selectTarget(i) end)
        end
        for i,weapon in ipairs(training.weapons) do
            local tile=button(weapon.label,7+(i-1)%3*66,37-((i-1)//3)*31,63,
                function() api.selectWeapon(weapon.id) end)
            tile.caption.x=37
            local keycap=trainingSkin.label(tile.node,weapon.key,11,17,9,0xdac498)
            keycap.order=2
            weaponButtons[i]=tile
        end
        reflow=function()
            local t,w=offsets()
            wh.y=68+t
            tm.text=targetsOpen and "－" or "＋"
            wm.text=weaponsOpen and "－" or "＋"
            sm.text=scenesExpanded and "－" or "＋"
            for i,tile in ipairs(weaponButtons) do tile.node.y=37-((i-1)//3)*31+t end
            sceneHeader.y=-26+t+w
            sceneLinks[1].node.y=-63+t+w
            sceneLinks[2].node.y=-95+t+w
            sceneLinks[3].node.y=-127+t+w
            drawPanel()
            updateTouch()
        end
        reflow()
    end
    local resumeButton,resume,home,homeText
    local function continueGame() if opened then toggle() end end
    local function returnHome()
        if not opened then return end
        require("Game.tide-transition").play(function()
        opened=false
        parent:removeFromParent()
        for _,scene in ipairs({"title","training","prologue","main","campaign"}) do
            package.loaded["Game."..scene]=nil
        end
        local nav=package.loaded["Game.training-scenes"]
        if nav and nav.overlay then
            nav.overlay:removeFromParent()
            nav.overlay,nav.scene,nav.battle=nil,nil,nil
        end
        require("Game.title")
        end)
    end
    if skin then
        resumeButton,resume=skin.button(menuButtons,292,53,170,45,"继续游戏",continueGame,true)
        home,homeText=skin.button(menuButtons,668,53,170,45,"返回初始界面",returnHome)
    else
        rect(grid,600,449,135,29,0xff807c67)
        rect(grid,601,450,133,27,0xff31403d)
        rect(grid,495,449,96,29,0xffab624c)
        rect(grid,496,450,94,27,0xff763e33)
        resume=cell(543,463,16,"继续游戏")
        resume.anchor=V(.5,.5)
        resumeButton=D.Node();resumeButton.size=D.Size(96,29)
        resumeButton.position=V(543,463.5);resumeButton:addTo(menuButtons);resumeButton.touchEnabled=true
        resumeButton:slot("Tapped",continueGame)
        home=D.Node();home.size=D.Size(135,29);home.position=V(667.5,463.5)
        home:addTo(menuButtons);home.touchEnabled=true
        homeText=assert(D.Label("Game/assets/fonts/sarasa-mono-sc-regular.ttf",16))
        homeText:addTo(home);homeText.anchor=V(.5,.5)
        homeText.position=V(home.width*.5,home.height*.5)
        homeText.text="返回初始界面"
        home:slot("Tapped",returnHome)
    end
    local destinations=training and {} or {"重试盐场","重试上金","重试东门"}
    local links, activeArena={}, nil
    for i,text in ipairs(destinations) do
        local button,l=skin.button(menuButtons,480,53,170,45,text,function()
            if opened and activeArena==i then api.travel(i) end
        end)
        links[i]={l,button}
    end
    focus=Focus.new(menuButtons,resumeButton)
    refreshMenu=function()
        for i,pair in ipairs(links) do
            local active=activeArena==i
            pair[1].visible=active;pair[2].visible=active;pair[2].touchEnabled=active
        end
    end
    refreshMenu()
    api.paintMenu=function(allowed)
                for col,rows in ipairs(columns) do
                    local n=0
                    for _,row in ipairs(rows) do
                        local key=row[1]:match("^%S+"):lower()
                        if not allowed or allowed(key) then
                            n=n+1;slots[col][n][3].visible=true;slots[col][n][1].text=row[1];slots[col][n][2].text=row[2]
                        end
                    end
                    for i=n+1,#rows do slots[col][i][3].visible=false;slots[col][i][1].text="";slots[col][i][2].text="" end
                end
                local selected=focus.current()
                Focus.paint(resume,selected==resumeButton,skin and 0xffdfaa or 0xffffff,skin and .5 or 1)
                Focus.paint(homeText,selected==home,skin and 0xffdfaa or 0xffffff,skin and .5 or 1)
                for _,pair in ipairs(links) do Focus.paint(pair[1],selected==pair[2],0xffdfaa,.5) end
    end
    api.render=function(p,coins,area,target,weapon,skills,camera,allowed,arena,canChooseWeapon)
            if activeArena~=arena then activeArena=arena;refreshMenu() end
            if guide then
                guide.visible=not opened
                updateGuide(p)
                for i,button in ipairs(targetButtons) do paintButton(button,i==arena,true) end
                for i,button in ipairs(weaponButtons) do
                    paintButton(button,training.weapons[i].id==p.w,canChooseWeapon)
                end
                if weaponsAvailable~=canChooseWeapon then
                    weaponsAvailable=canChooseWeapon
                    updateTouch()
                end
            end
            updateStatus(p,coins)
            bars:clear()
            local left=mapLeft or not training and arena==1 and 0 or -960
            local width=mapWidth or not training and arena==1 and 960 or 2880
            local mx=744+(p.x-left)/width*198
            local view=744+(camera-left)/width*198
            rect(bars,view,488,198*960/width,2,0xffe3c38b)
            if mapNpcs then
                for _,npc in ipairs(mapNpcs) do
                    pin(744+(npc.x-left)/width*198,514,0xffd3eefd,0xff2989bc)
                end
            end
            pin(mx,505,0xffffdfab,0xffd95d29)
            if opened then
                api.paintMenu(allowed)
            end
        end
    return api
end
