local function openTitle()
require("Game.scene-music").play("ordinary")
local D = Dora
local Focus = require("Game.focus")
local book = require("Game.endless-page-turn")
local title = D.Node()
title.size = D.Size(1672,941)
title:addTo(D.Director.entry)

local sheets = {}
for i = 0, 7 do
    local sheet = assert(D.Sprite("Game/assets/images/ui/title-wind-" .. i .. ".jpg"))
    sheet.textureRect = D.Rect(0,0,1280,720)
    sheet.size = title.size
    sheet.position = D.Vec2(title.width/2,title.height/2)
    sheet.visible = i == 0
    sheet:addTo(title)
    sheets[i] = sheet
end
local windTime, windFrame = 0, 0
local saves=require("Game.save-slots")
local V=D.Vec2
local brushPath="Game/assets/images/ui/endless/player-status/"
local options=D.Node();options:addTo(title)
local buttons,art={},{}
local selected,held,hover,elapsed,mode,slot,resume,overwrite,focus
local ready,confirmHeld=false,false

local function brush(node,file,w,h,x,y,color)
    local n=assert(D.Sprite(brushPath..file))
    n.scaleX,n.scaleY=w/n.width,h/n.height
    n.position=V(x,y);n.color3=D.Color3(color);n:addTo(node)
    return n
end
local function option(text,x,y,w,h)
    local n=D.Node();n.size=D.Size(w,h);n.position=V(x,y);n:addTo(options)
    local wash=brush(n,"indigo.png",w,h*.78,w*.5,h*.5,0x48443c)
    wash.angle=-1
    local accent=brush(n,"cinnabar.png",w*.57,h*.045,w*.47,h*.17,0xe4b291)
    local caption=assert(D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",h<70 and 52 or 84,false))
    caption.text=text;caption.position=V(w*.5,h*.53);caption:addTo(n)
    buttons[#buttons+1]=n;art[n]={caption=caption,accent=accent,wash=wash}
    return n
end
local x=title.width*.191
local y1,y2,y3=title.height*.484,title.height*.345,title.height*.208
local w,h=title.width*.252,title.height*.108
local story=option("开始剧情",x,y1,w,h)
local endless=option("无尽模式",x,y2,w,h)
local camp=option("训练营",x,y3,w,h)
local newGame=option("新游戏",x,y1,w,h)
local loadGame=option("继续游戏",x,y2,w,h)
local slotButtons={option("",x,y1,w,h),option("",x,y2,w,h),option("",x,y3,w,h)}
local back=option("返回",x+w*.78,y3,144,64)
local hint=assert(D.Label("Game/assets/fonts/sarasa-mono-sc-regular.ttf",25))
hint.position=V(x,title.height*.109);hint.color3=D.Color3(0xffe5bf);hint:addTo(title)
local function menu(nextMode,default)
    mode=nextMode;overwrite=nil;hover=nil;held=nil
    for _,n in ipairs(buttons) do n.visible=false;n.touchEnabled=false end
    local visible
    if mode=="home" then visible={story,endless,camp}
    elseif mode=="story" then visible={newGame,loadGame,back}
    else
        visible={slotButtons[1],slotButtons[2],slotButtons[3],back}
        for i,n in ipairs(slotButtons) do
            local data=saves.read(i)
            local progress=data and (data.phase=="ending" and "已通关" or "第"..data.page.."节") or "空位"
            art[n].caption.text="卷"..({"一","二","三"})[i].."　"..progress
        end
    end
    for _,n in ipairs(visible) do n.visible=true;n.touchEnabled=true end
    focus=Focus.new(options,default or visible[1],true)
    hint.text=mode=="load" and "选择要继续的存档" or mode=="new" and "选择新游戏的存档位" or "方向键选择　回车确认"
end
local function goBack()
    if mode=="new" or mode=="load" then menu("story",mode=="new" and newGame or loadGame)
    elseif mode=="story" then menu("home",story) end
end
local function commit(node)
    if selected or book.busy() or not node.visible or not node.touchEnabled then return end
    if node==story then menu("story");return end
    if node==back then goBack();return end
    if node==newGame or node==loadGame then menu(node==newGame and "new" or "load");return end
    if mode=="load" or mode=="new" then
        for i,n in ipairs(slotButtons) do if n==node then slot=i;break end end
        local data=saves.read(slot)
        if mode=="load" and not data then hint.text="此卷尚无存档，请选择其他存档";return end
        if mode=="new" and data and overwrite~=slot then overwrite=slot;hint.text="此卷已有进度，再次确认覆盖";return end
        resume=mode=="load" and data or nil
    end
    selected,held,elapsed=node,nil,0
    for _,item in ipairs(buttons) do item.touchEnabled=false end
    local prefix="Game/assets/images/"
    local files={prefix.."characters/chen/movement.png"}
    if node==endless then
        files={prefix.."ui/endless/lobby/riverside.jpg",prefix.."ui/endless/lobby/folio.png",prefix.."ui/endless/lobby/lacquer.png"}
    elseif node==camp then
        files[#files+1]=prefix.."scenes/training-yard.png"
    else
        for _,path in ipairs({"story/prologue-saltworks.png","characters/villagers/chen-father-talk.png","ui/tide-impression.png"}) do
            files[#files+1]=prefix..path
        end
    end
    hint.text="正在准备战斗资源　0%"
    D.thread(function()
        local ok,loaded,failed=pcall(require("Game.combat-preload").load,function(progress)
            hint.text=("正在准备战斗资源　%d%%"):format(math.floor(progress*100))
        end)
        if ok and loaded then
            for _,path in ipairs(files) do
                if not D.Cache:loadAsync(path) then loaded=false;failed=path;break end
            end
        end
        if not ok or not loaded then
            print("Combat preload failed: "..tostring(ok and failed or loaded))
            selected=nil
            menu(mode,node)
            hint.text="资源加载失败，请重新选择以重试"
            return
        end
        ready=true
    end)
    require("Game.audio-settings").effect("menu-confirm")
end
for _,node in ipairs(buttons) do
    node:slot("MouseMove",function() if node.touchEnabled then hover=node end end)
    node:slot("MouseLeave",function() if hover==node then hover=nil end end)
    node:slot("TapBegan",function() if node.touchEnabled then held=node end end)
    node:slot("TapEnded",function() if held==node then held=nil end end)
    node:slot("Tapped",function() commit(node) end)
end
menu("home")
title.keyboardEnabled=true
title:slot("KeyDown",function(key)
    if selected or book.busy() then return end
    key=key:lower()
    hover=nil
    if key=="escape" then goBack();return end
    if key=="return" or key=="enter" then
        if confirmHeld then return end
        confirmHeld=true
    end
    focus.key(key)
end)
title:slot("KeyUp",function(key)
    key=key:lower()
    if key=="return" or key=="enter" then confirmHeld=false end
end)

local function layout(dt)
    windTime=(windTime+(dt or 0))%4
    local frame=math.floor(windTime*8)%32
    if frame~=windFrame then
        sheets[math.floor(windFrame/4)].visible=false
        local sheet=sheets[math.floor(frame/4)]
        sheet.textureRect=D.Rect(frame%2*1280,math.floor(frame%4/2)*720,1280,720)
        sheet.size=title.size
        sheet.visible=true
        windFrame=frame
    end
    local scale = math.min(D.View.size.width / title.width, D.View.size.height / title.height)
    title.scaleX, title.scaleY = scale, scale
    if selected then elapsed=elapsed+(dt or 0) end
    local focused=selected or hover or focus.current()
    for _,node in ipairs(buttons) do
        if node.visible then
            local amount=node==held and 1 or 0
            if node==selected then amount=math.max(0,1-elapsed/.18) end
            node.scaleX=1-.016*amount;node.scaleY=1-.036*amount
            local current=node==focused
            art[node].accent.visible=current
            art[node].wash.opacity=current and .97 or .78
            Focus.paint(art[node].caption,current,0xffecd0,.5)
        end
    end
    if selected and ready then
        local turn=selected==endless and book or require("Game.tide-transition")
        if turn.busy() then return false end
        turn.play(function()
            title:removeFromParent()
            if selected==endless then
                require("Game.endless-lobby")(openTitle)
            elseif selected==camp then
                require("Game.training")
            else
                require("Game.story-flow").start(nil,nil,slot,resume)
            end
        end)
        return true
    end
    return false
end
layout()
title:schedule(layout)

end
openTitle()
return openTitle
