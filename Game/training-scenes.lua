local D,V=Dora,Dora.Vec2
local data=require("Game.story-data")
local M={}
local session={choices={},outcomes={}}
function M.track(root,battle,actions)
    if M.overlay then
        M.scene,M.battle,M.actions=root,battle,actions
        M.refresh(actions)
    end
end
function M.clearScene()
    if M.scene then
        if M.battle then M.scene.visible=false;M.scene.keyboardEnabled=false
        else M.scene:removeFromParent() end
        M.scene,M.battle,M.actions=nil,nil,nil
    end
end
function M.camp()
    M.clearScene()
    if M.overlay then M.overlay:removeFromParent();M.overlay=nil;M.refresh=nil end
    return require("Game.training")
end
function M.market()
    require("Game.story-town")(1,function() M.scene=nil;M.camp() end,session)
end
function M.show(selected)
    local root=D.Node()
    root.size=D.Size(960,540)
    root:addTo(D.Director.entry)
    M.track(root)
    root:schedule(function()
        local scale=math.min(D.View.size.width/960,D.View.size.height/540)
        root.scaleX,root.scaleY=scale,scale
        return false
    end)
    local brush="Game/assets/fonts/LXGWWenKai-Regular.ttf"
    local sans="Game/assets/fonts/sarasa-mono-sc-regular.ttf"
    local function block(parent,x,y,w,h,color)
        local ink=D.DrawNode();ink:addTo(parent)
        ink:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},D.Color(color))
    end
    local function caption(parent,text,x,y,size,font,color)
        local l=assert(D.Label(font,size))
        l.anchor=V(0,.5);l.position=V(x,y);l.text=text
        l.color3=D.Color3(color);l:addTo(parent)
    end
    local function illustration(parent,scene,x,y,w,h)
        local path="Game/assets/images/story/scene-"..tonumber(scene:match("%d+"))..".jpg"
        local sprite=assert(D.Sprite(path),path)
        local sw,sh=sprite.width,sprite.height
        local scale=math.max(w/sw,h/sh)
        local cw,ch=w/scale,h/scale
        sprite.textureRect=D.Rect((sw-cw)/2,(sh-ch)*.4,cw,ch)
        sprite.size=D.Size(cw,ch);sprite.scaleX,sprite.scaleY=scale,scale
        sprite.position=V(x+w/2,y+h/2);sprite:addTo(parent)
    end
    local function tile(x,y,w,h,action)
        local n=D.Node();n.size=D.Size(w,h);n.position=V(x+w/2,y+h/2);n:addTo(root)
        n.touchEnabled=true
        n:slot("Tapped",function()
            require("Game.tide-transition").play(function()
                M.scene=nil;root:removeFromParent();action()
            end)
        end)
        return n
    end
    local function button(text,x,y,w,color,action)
        local n=tile(x,y,w,32,action)
        block(n,0,0,w,32,color)
        caption(n,text,12,16,14,sans,0xf5ebd6)
    end
    local act=selected and data.acts[selected]
    local scene=data.pages[act and act.first or 1].scene
    illustration(root,scene,0,0,960,540)
    block(root,0,0,960,540,0xb91b2727)
    block(root,18,20,704,500,0xffe8dcc2)
    block(root,18,427,704,93,0xff203030)
    illustration(root,scene,400,427,322,93)
    block(root,400,427,322,93,0x620f2020)
    block(root,18,427,5,93,0xffa65842)
    caption(root,act and act.title or "章节与场景",37,473,29,brush,0xffeac2)
    button("返回训练营",601,458,108,0xff30413d,M.camp)
    if not act then
        for i,chapter in ipairs(data.acts) do
            local row=(i-1)//2
            local n=tile(34+(i-1)%2*342,342-row*76,330,68,function() M.show(i) end)
            block(n,0,0,330,68,0xfff5ecda)
            illustration(n,data.pages[chapter.first].scene,0,0,101,68)
            block(n,101,0,3,68,0xffb39b72)
            local number,title=chapter.title:match("^(.-)　(.+)$")
            caption(n,number or "",118,49,12,sans,0x874935)
            caption(n,title or chapter.title,116,23,22,brush,0x263532)
        end
        return
    end
    local function back() M.show(selected) end
    button("从章首游玩",34,378,139,0xff854b39,function() require("Game.story-flow").start(selected,back) end)
    button("永嘉场市街 · 物资商铺",183,378,213,0xff344b45,function()
        require("Game.story-town")(selected,back,session)
    end)
    button("切换章节",605,378,102,0xff475650,function() M.show() end)
    for i=act.first,act.last do
        local page=data.pages[i]
        local y=309-(i-act.first)*52
        local w=page.battle and 520 or 673
        local n=tile(34,y,w,45,function() require("Game.story-reader").show(i,i,back,session) end)
        block(n,0,0,w,45,0xfff6efdf)
        illustration(n,page.scene,0,0,67,45)
        caption(n,string.format("分镜 %02d",i),78,23,13,sans,0x83503c)
        local line=page.cast
        for _,entry in ipairs(page.lines) do
            if entry.text and entry.text~="" then line=entry.text;break end
        end
        local limit=page.battle and 21 or 30
        if utf8.len(line)>limit then line=line:sub(1,utf8.offset(line,limit+1)-1).."…" end
        caption(n,line,149,23,15,sans,0x303a35)
        if page.battle then
            button("进入实战 "..page.battle,565,y+6,142,0xff79483a,function()
                require("Game.main").start(page.battle,back,session)
            end)
        end
    end
end
return M
