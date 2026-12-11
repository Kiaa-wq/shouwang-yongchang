local data = require("Game.story-data")
local reader = require("Game.story-reader")
local Flow = {}

local function ending()
    require("Game.scene-music").play("ordinary")
    local D, V = Dora, Dora.Vec2
    local root = D.Node()
    root.size = D.Size(960,540)
    root:addTo(D.Director.entry)
    local menu=require("Game.hud")(root,nil,true)
    local still=assert(D.Sprite("Game/assets/images/story/coda-gate.jpg"))
    still.size=root.size
    still.position=V(480,270)
    still:addTo(root)
    local film=D.VideoNode and D.VideoNode("Game/assets/video/east-gate-epilogue.ogv",false)
    if film then
        film.size=root.size
        film.position=still.position
        film:addTo(root)
        film:play()
    end
    local function label(text,font,x,y,size,color)
        local item=assert(D.Label("Game/assets/fonts/"..font,size))
        item.anchor=V(0,.5)
        item.text,item.position,item.color3=text,V(x,y),D.Color3(color)
        item:addTo(root)
        return item
    end
    local regular="sarasa-mono-sc-regular.ttf"
    local title=label("永　昌","LXGWWenKai-Regular.ttf",76,316,68,0xffe4b4)
    local subtitle=label("一个灶户儿子的十年",regular,80,260,20,0xf4dfbc)
    local caption=label("",regular,0,0,18,0xffebca)
    caption.anchor=V(.5,.5)
    caption.position=V(480,61)
    local band=D.DrawNode()
    band:addTo(root)
    band.order=2
    band:drawPolygon({V(292,42),V(668,42),V(679,60),V(668,79),V(292,79),V(281,60)},D.Color(0xd51c2529))
    caption.order=3
    local hint=label("回车 / 点击　跳过",regular,792,26,13,0xf1d9b1)
    title.opacity,subtitle.opacity,band.opacity,caption.opacity=0,0,0,0
    local elapsed, closed = 0, false
    local hold=0
    local function close()
        if closed or elapsed<.3 then return end
        if require("Game.tide-transition").busy() then return end
        closed=true
        require("Game.tide-transition").play(function()
        root:removeFromParent()
        local title = package.loaded["Game.title"]
        if type(title)=="function" then title() else require("Game.title") end
        end)
    end
    root.keyboardEnabled,root.touchEnabled=true,true
    root:slot("KeyUp",function(k)
        k=k:lower()
        if k=="escape" or k=="esc" then menu.toggle();menu.paintMenu();return end
        if menu.open() then menu.key(k);menu.paintMenu();return end
        if k=="return" or k=="enter" or k=="space" then close() end
    end)
    root:slot("TapEnded",function() if not menu.open() then close() end end)
    root:schedule(function(dt)
        local scale=math.min(D.View.size.width/960,D.View.size.height/540)
        root.scaleX,root.scaleY=scale,scale
        if menu.open() then
            if film and film.playing then film:pause() end
            return false
        end
        if film and film.paused and hold==0 then film:resume() end
        elapsed=elapsed+dt
        local runtime=film and film.duration or 9.96
        local time=film and film.currentTime or elapsed
        local phase=runtime>0 and time/runtime or 0
        if phase>=.98 or (film and not film.playing and not film.paused and elapsed>1) then
            hold=hold+dt
            phase=1
        end
        local function fade(t) return math.max(0,math.min(1,t)) end
        local alpha=fade((phase-.025)*20)*fade((.63-phase)*24)
        band.opacity,caption.opacity=alpha,alpha
        caption.text=phase<.32 and "孩子：名字记下了。灯还留着吗？" or "石头：留着。让晚归的人看见门。"
        title.opacity=fade((phase-.68)*6)
        subtitle.opacity=fade((phase-.76)*7)
        hint.opacity=.75
        if hold>=1.5 then close() end
        return closed
    end)
end

function Flow.start(startAct,onDone,slot,resume)
    local session = resume or {outcomes={}, choices={},slot=slot,newTownTutorial=not startAct or startAct==1}
    local saves=require("Game.save-slots")
    local function chapter(first)
        if first>#data.pages or (startAct and data.pages[first].act~=startAct) then
            saves.write(session,"ending",#data.pages+1)
            if onDone then onDone() else ending() end
            return
        end
        local last = data.acts[data.pages[first].act].last
        for i=first,last do
            if data.pages[i].battle then last=i;break end
        end
        local function proceed()
            local act=data.pages[last].act
            if act==9 and last>=39 then
                saves.write(session,"town",41)
                require("Game.story-town")(9,function() chapter(42) end,session)
            elseif last==46 then chapter(47)
            elseif last==data.acts[act].last then
                saves.write(session,"town",last)
                require("Game.story-town")(act,function()
                    chapter(last+1)
                end,session)
            else chapter(last+1) end
        end
        local function afterReading()
            local id=data.pages[last].battle
            if id then
                saves.write(session,"battle",last)
                require("Game.main").start(id,function(outcome)
                    session.outcomes[id]=outcome or true
                    proceed()
                end,session)
            else
                proceed()
            end
        end
        local phase=resume and resume.phase
        resume=nil
        if phase=="town" and (first==45 or first==46) then chapter(46)
        elseif phase=="town" or first==40 or first==41 then proceed()
        elseif phase=="battle" then afterReading()
        else reader.show(first,last,afterReading,session) end
    end
    if resume and resume.phase=="battle" and resume.page==5 then session.page=4 end
    chapter(session.page or data.acts[startAct or 1].first)
end

return Flow
