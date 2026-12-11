local D,V=Dora,Dora.Vec2
local turn=require("Game.endless-page-turn")
local Focus=require("Game.focus")
local fonts=require("Game.endless-card-view").font
local art="Game/assets/images/ui/endless/lobby/"
local serif="Game/assets/fonts/lobby-serif.ttf"
local ink,muted,red=0x392817,0x644a31,0x923b26

local function image(parent,path,x,y,w,h)
    local s=assert(D.Sprite(path))
    s.size=D.Size(w,h);s.position=V(x,y);s:addTo(parent)
    return s
end
local function text(parent,value,x,y,size,color,font)
    local n=assert(D.Label(font or serif,size,false))
    n.text=value;n.position=V(x,y);n.color3=D.Color3(color or ink);n:addTo(parent)
    return n
end
local function line(parent,x1,y1,x2,y2,color,width)
    local d=D.DrawNode();d:addTo(parent)
    d:drawSegment(V(x1,y1),V(x2,y2),width or 1.4,D.Color(color))
    return d
end
local function page(root)
    local n=D.Node();n.anchor=V(0,0);n.size=root.size;n:addTo(root)
    return n
end

return function(openTitle)
    require("Game.scene-music").play("ordinary")
    local root=D.Node();root.size=D.Size(1672,941);root:addTo(D.Director.entry)
    local background=image(root,art.."riverside.jpg",836,470.5,1672,941)
    image(root,art.."folio.png",338,468,591,860)
    local main,training=page(root),page(root)
    training.visible=false
    local center,left,right=358,149,566
    local store=require("Game.endless-profile").current()
    local saved=store.data.active and store.data.active.checkpoint
    local journal=require("Game.endless-journal").new(root,store)

    local function heading(parent,value)
        text(parent,value,center-16,777,79,ink,fonts.title)
        local seal=D.DrawNode();seal.position=V(right-29,759);seal:addTo(parent)
        seal:drawPolygon({V(-15,-20),V(15,-20),V(15,20),V(-15,20)},D.Color(0xff9e3927))
        text(parent,"永",right-29,768,15,0xffe6b8)
        text(parent,"昌",right-29,751,15,0xffe6b8)
        line(parent,left,708,right,708,0xa68b704d,1.8)
    end
    heading(main,"无尽模式");heading(training,"修习天赋")

    local controls={}
    local hover
    local function button(parent,x,y,w,h,value,primary,callback,focusPoint)
        local n=D.Node();n.size=D.Size(w,h);n.position=V(x,y);n:addTo(parent);n.touchEnabled=true
        if primary then image(n,art.."lacquer.png",w/2,h/2,w,h) end
        local caption=text(n,value,w/2,h/2,primary and 52 or 33,primary and 0xffe7b8 or ink,primary and fonts.title or serif)
        local mark
        if primary then
            mark=D.DrawNode();mark:addTo(n)
            for _,x in ipairs({31,w-31}) do
                mark:drawPolygon({V(x-4,h/2),V(x,h/2+5),V(x+4,h/2),V(x,h/2-5)},D.Color(0xffe8ba73))
            end
        elseif focusPoint then
            mark=D.DrawNode();mark.position=focusPoint;mark:addTo(n)
            mark:drawPolygon({V(-4,0),V(0,5),V(4,0),V(0,-5)},D.Color(0xff9c482d))
        else
            mark=line(n,8,2,w-8,2,0xff9c482d,2.2)
        end
        mark.visible=false
        controls[#controls+1]={node=n,caption=caption,mark=mark,primary=primary}
        n:slot("MouseMove",function() hover=n end)
        n:slot("MouseLeave",function() if hover==n then hover=nil end end)
        n:slot("Tapped",function()
            if not turn.busy() and not journal.panel.visible then callback() end
        end)
        return n,caption
    end
    local function row(parent,title,y)
        local k=text(parent,title,left,y,39,muted)
        k.anchor=V(0,.5)
        local v=text(parent,"0",right-8,y,42,ink)
        v.anchor=V(1,.5)
        line(parent,left,y-40,right,y-40,0x687e613d)
        return v
    end
    local highest=row(main,"最高完成",648)
    local crystals=row(main,"深渊结晶",563)
    local gem=D.DrawNode();gem:addTo(main)
    for _,shard in ipairs({{-9,8,12,0xff725572},{8,7,16,0xff835d87},{0,8,22,0xff98779e}}) do
        local x,w,h,tint=table.unpack(shard)
        gem:drawPolygon({V(x-w,-4),V(x-3,h),V(x+w,4),V(x+3,-7)},D.Color(tint))
        gem:drawPolygon({V(x-3,h),V(x+1,3),V(x-w,-4)},D.Color(0xffc9b3ce))
    end

    local weapons=require("Game.endless-weapons").order
    local names=require("Game.endless-record").weapons
    local weaponArt={[3]="dropped/spear",[4]="great-dao-bare",[1]="dropped/bow",[6]="dropped/handgonne"}
    local weaponsDrawn={}
    for _,id in ipairs(weapons) do
        local s=assert(D.Sprite("Game/assets/images/equipment/"..weaponArt[id]..".png"))
        local length=id==1 and 214 or 374
        local scale=length/math.max(s.width,s.height)
        s.scaleX,s.scaleY=scale,scale;s.angle=id==1 and 80 or -9
        s.position=V(center,402);s.visible=false;s:addTo(main)
        weaponsDrawn[id]=s
    end
    local weaponIndex,weaponLabel=1,nil
    local function showWeapon()
        local id=weapons[weaponIndex]
        for key,s in pairs(weaponsDrawn) do s.visible=key==id end
        weaponLabel.text=names[id].."  ›"
    end
    local label=text(main,saved and "重开兵器" or "出战兵器",left,484,39,muted);label.anchor=V(0,.5)
    local weaponNode
    weaponNode,weaponLabel=button(main,center,437,444,158,"",false,function()
        weaponIndex=weaponIndex%#weapons+1;showWeapon()
    end,V(4,126))
    weaponLabel.position=V(366,126)
    showWeapon()

    local function leave(destination,backward)
        if journal.panel.visible or turn.busy() then return end
        root.keyboardEnabled=false
        require("Game.audio-settings").effect("menu-confirm")
        turn.play(function() root:removeFromParent();destination() end,backward)
    end
    local function launch(continuing)
        leave(function()
            local run=require("Game.endless-run")(function()
                require("Game.endless-lobby")(openTitle)
            end,openTitle)
            run.resume=continuing;run.initialWeapon=weapons[weaponIndex]
            require("Game.main").startEndless(run)
        end)
    end
    local primaryText=saved and (saved.screen=="town" and "返回永昌驿站" or ("继续第 %d 波"):format(saved.wave.wave)) or "开始挑战"
    local start=button(main,center,saved and 287 or 263,453,94,primaryText,true,function() launch(saved~=nil and saved~=false) end)
    local status=text(main,"",center,saved and 348 or 190,23,red,fonts.body)
    local confirmNew=false
    local restartCaption
    if saved then
        local restart
        restart,restartCaption=button(main,center,199,159,49,"重新挑战",false,function()
            if confirmNew then launch(false);return end
            confirmNew=true;restartCaption.text="确认重开"
            status.text="重开将结算此存档"
        end)
    end
    local trainFocus,mainFocus
    local function flipTalents(open)
        turn.play(function()
            main.visible=not open;training.visible=open;hover=nil
            if open then trainFocus.reset() end
        end,not open)
    end
    local journalNode=button(main,center-146,127,142,56,"战绩与图鉴",false,function() journal.open() end)
    local talentNode=button(main,center+7,127,125,56,"修习天赋",false,function() flipTalents(true) end)
    button(main,center+153,127,124,56,"返回首页",false,function() leave(openTitle,true) end)
    line(main,center-68,112,center-68,142,0x96684f34)
    line(main,center+80,112,center+80,142,0x96684f34)
    mainFocus=Focus.new(main,start,true,Focus.wasd)
    local balance=row(training,"深渊结晶",645)
    local trainStatus=text(training,"",center,306,25,red,fonts.body)
    local talents={}
    local survival=require("Game.endless-survival-config")
    local function refresh()
        local d=store.data
        highest.text=d.best.." 波";crystals.text=tostring(d.crystals);balance.text=tostring(d.crystals)
        for _,v in ipairs({highest,crystals,balance}) do
            local fit=math.min(1,182/math.max(1,v.width));v.scaleX,v.scaleY=fit,fit
        end
        gem.position=V(crystals.x-crystals.width*crystals.scaleX-22,crystals.y-4)
        for id,item in pairs(talents) do
            local cost=store:cost(id)
            item.level.text=("等级 %d / %d"):format(d[id],survival.permanentCaps[id])
            item.cost.text=cost and (cost.." 结晶　›") or "已满级"
        end
        if store.error then status.text=store.error;trainStatus.text=store.error end
    end
    for i,id in ipairs({"health","defense"}) do
        local y=551-(i-1)*137
        local name=text(training,id=="health" and "生命天赋" or "防御天赋",left,y,37,ink)
        name.anchor=V(0,.5)
        local level=text(training,"",left,y-45,26,muted);level.anchor=V(0,.5)
        local _,costLabel=button(training,right-92,y-11,178,74,"",false,function()
            local ok=store:buy(id)
            trainStatus.text=ok and "修习成功" or store.error or (saved and "本局结束后可修习" or store:cost(id) and "深渊结晶不足" or "此天赋已满级")
            refresh()
        end)
        talents[id]={level=level,cost=costLabel};line(training,left,y-75,right,y-75,0x687e613d)
    end
    local guide=("每级：气血 +%g%%　／　防御 +%g"):format(survival.growth.health.hp*100,survival.growth.defense.armor)
    text(training,guide,center,257,27,muted)
    local trainBack=button(training,center,173,400,82,"返回路书",true,function() flipTalents(false) end)
    trainFocus=Focus.new(training,trainBack,true,Focus.wasd)
    refresh()

    root.keyboardEnabled=true
    root:slot("KeyDown",function(key)
        if turn.busy() then return end
        hover=nil;key=key:lower()
        if journal.panel.visible then journal.key(key)
        elseif key=="escape" then
            if training.visible then flipTalents(false) else leave(openTitle,true) end
        else (training.visible and trainFocus or mainFocus).key(key) end
    end)
    local function layout()
        local view=D.View.size
        local scale=math.min(view.width/root.width,view.height/root.height)
        root.scaleX,root.scaleY=scale,scale
        if scale>0 then
            local cover=math.max(view.width/root.width,view.height/root.height)/scale
            background.scaleX,background.scaleY=cover,cover
        end
        if journal.panel.visible then hover=nil;journal.paint();return false end
        local focus=training.visible and trainFocus or mainFocus
        local selected=hover or focus.current()
        for _,item in ipairs(controls) do
            local on=item.node==selected
            item.caption.color3=D.Color3(item.primary and (on and 0xffefce or 0xffdfab) or (on and red or ink))
            item.mark.visible=on
        end
        return false
    end
    layout()
    root:schedule(layout)
end
