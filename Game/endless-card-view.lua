local D,V=Dora,Dora.Vec2
local Growth=require("Game.endless-growth")
local M={}
M.font={title="Game/assets/fonts/LXGWWenKai-Regular.ttf",name="Game/assets/fonts/endless-serif.ttf",body="Game/assets/fonts/sarasa-mono-sc-regular.ttf"}
local root="Game/assets/images/ui/endless/upgrade_cards/"
local styles={
    {"common",0x63472f,0xa58250},{"rare",0x275849,0x9bb997},
    {"epic",0x553455,0xd5a3c4},{"legendary",0x81521f,0xf3ca76},{"mythic",0x883123,0xffb76a},
}
local textures={}
local rewards={
    [1]={"twinbow","释放两支独立箭矢"},[6]={"burstgun","命中时波及近敌"},
    [3]={"dragonspear","枪芒贯穿前方敌人"},[4]={"cleave","横斩波及两侧敌人"},
}
function M.reward(weapon,weapons)
    local r=rewards[weapon]
    if not r then return {id="breakarmy",name="破军",text=("攻击 +%d"):format(weapons.fallbackAttack),rarity=4,reward=true} end
    return {id=r[1],name=weapons.rules[weapon].evolution,text=r[2],rarity=4,reward=true}
end
local function sprite(parent,path,x,y,w,h)
    local tex=textures[path]
    local n=tex and D.Sprite(tex) or assert(D.Sprite(path:sub(1,5)=="Game/" and path or root..path..".png"),path)
    textures[path]=n.texture
    n.position=V(x,y);n.scaleX,n.scaleY=w/n.width,h/n.height;n:addTo(parent)
    return n
end
function M.label(parent,font,size,x,y,color)
    local n=assert(D.Label(font,size*2,false))
    n.scaleX,n.scaleY=.5,.5;n.position=V(x,y);n.color3=D.Color3(color);n:addTo(parent)
    return n
end
local function tag(ink,x,y,w,h,cut,color)
    ink:drawPolygon({V(x+cut,y),V(x+w-cut,y),V(x+w,y+h/2),V(x+w-cut,y+h),V(x+cut,y+h),V(x,y+h/2)},D.Color(0xff000000|color))
end
local function fit(label,width)
    local scale=math.min(.5,width/math.max(1,label.width))
    label.scaleX,label.scaleY=scale,scale
end
local function copy(c,rank)
    if c.economy then return c.text,c.value end
    if c.chance then
        local effect=c.damage and ("火伤 +%d"):format(c.damage) or ("减速 %g%%"):format(c.slow*100)
        return ("%g%% 触发 · 冷却 %g 秒"):format(c.chance*100,c.cooldown),effect
    end
    if c.damage then return c.text,("火伤 +%d"):format(c.damage) end
    if c.id=="ration" or c.id=="aid" then return c.text,("补偿护盾 +%d"):format(Growth.supplyShield) end
    local shield=c.text:match("获得 (%d+) 护盾")
    if shield then return "每次升阶获得护盾","+"..shield.." / 层" end
    local name,value=c.text:match("^(.-)%s*([+-]%d.*)$")
    if value then return name,value end
    if c.supply or c.reward then return c.text,c.value or "即时生效" end
    return c.text,("第 %d 层"):format(rank+1)
end
function M.newCard(parent)
    local n=D.Node();n.size=D.Size(202,303);n.passOpacity=true;n:addTo(parent)
    local face=D.Node();face.passOpacity=true;face:addTo(n)
    sprite(face,"backgrounds/paper",101,151.5,202,303)
    local trim=D.Node();trim:addTo(face)
    local paper=D.DrawNode();paper:addTo(face)
    local pict=D.Node();pict:addTo(face)
    local line=D.DrawNode();line:addTo(face)
    local title=M.label(face,M.font.name,25,101,251,0x30241a)
    local fallback=M.label(face,M.font.body,23,101,251,0x30241a)
    local tier=M.label(face,M.font.body,12,101,283,0xffe1a4)
    local desc=M.label(face,M.font.body,15,101,83,0x443527)
    local value=M.label(face,M.font.body,18,101,57,0x8b3923)
    local level=M.label(face,M.font.body,12,101,29,0x5e4b34)
    local glow=D.DrawNode();glow:addTo(n,9)
    local self={node=n,rarity=1}
    function self:bind(c,rank)
        local r=styles[c.rarity];self.rarity=c.rarity
        if self.frame then self.frame:removeFromParent() end
        if self.art then self.art:removeFromParent() end
        self.frame=sprite(trim,"frames/"..r[1],101,151.5,202,303)
        self.art=sprite(pict,c.art or "illustrations/"..c.id,101,165,148,137)
        paper:clear()
        tag(paper,64,272,74,23,7,0xb58e57);tag(paper,66,274,70,19,6,r[2])
        tag(paper,35,235,132,30,7,0xc4a477);tag(paper,37,237,128,26,6,0xecd8b2)
        line:clear()
        for _,side in ipairs({-1,1}) do
            line:drawSegment(V(101+side*8,99),V(101+side*71,99),.6,D.Color(0xff987548))
        end
        line:drawPolygon({V(98,99),V(101,96),V(104,99),V(101,102)},D.Color(0xff000000|r[2]))
        local alphabet="磨锋养元铁衣固甲食补背水饮血体魄金身火印寒印疾手会心燎原镇关引弦精装火药凝锋淬刃护体军粮急救破军双星连矢开花铳贯阵龙芒横斩破阵"
        local nameFont=true
        for _,ch in utf8.codes(c.name) do if not alphabet:find(utf8.char(ch),1,true) then nameFont=false;break end end
        title.visible=nameFont;fallback.visible=not nameFont
        local nameLabel=nameFont and title or fallback
        nameLabel.text=c.name;tier.text=c.reward and "首领奖赏" or Growth.rarity[c.rarity]
        desc.text,value.text=copy(c,rank)
        level.text=c.cap and ("当前 %d / %d 层"):format(rank,c.cap) or (c.reward and "领取后生效" or "单次补给")
        fit(nameLabel,122);fit(desc,167);fit(value,164)
    end
    function self:light(t,focus,confirm)
        glow:clear()
        if confirm then
            glow:drawPolygon({V(5,5),V(197,5),V(197,298),V(5,298)},D.Color(0x38fff2ab))
        end
        if focus>.02 or confirm then
            local col=D.Color(0xfff5cf83)
            for _,x in ipairs({3,199}) do for _,y in ipairs({3,300}) do
                local dx=x==3 and 1 or -1;local dy=y==3 and 1 or -1
                glow:drawSegment(V(x,y),V(x+dx*17,y),1.4,col)
                glow:drawSegment(V(x,y),V(x,y+dy*17),1.4,col)
            end end
        end
        if self.rarity>=2 then
            local count=self.rarity-1
            local color=D.Color(0xff000000|styles[self.rarity][3])
            for j=1,count do
                local k=(t*(.12+self.rarity*.01)+j/count)%1
                local x=j%2==0 and 198 or 4;local y=9+k*284
                glow:drawSegment(V(x,y),V(x,y+5+self.rarity),1,color)
                if self.rarity>=3 then glow:drawDot(V(x+(j%2==0 and -3 or 3),y+9),1.3,color) end
            end
        end
    end
    return self
end
function M.new(layer,accept)
    local panel=D.Node();panel.size=D.Size(960,540);panel.position=V(480,270);panel:addTo(layer,110)
    local shade=D.DrawNode();shade:addTo(panel)
    shade:drawPolygon({V(0,0),V(960,0),V(960,540),V(0,540)},D.Color(0xcf211b17))
    local title=M.label(panel,M.font.title,37,480,441,0xffdfa1)
    local sub=M.label(panel,M.font.body,15,480,406,0xf2dfc0);sub.text="选择一项带入本局"
    local hint=M.label(panel,M.font.body,13,480,31,0xf3dfbe);hint.text="A / D 切换   ·   回车确认   ·   也可点击卡面"
    local self={panel=panel,cards={},age=0,selected=1}
    function self:choose(index)
        if not panel.visible or self.chosen then return end
        self.selected=index;self.chosen=index;self.elapsed=0
        require("Game.audio-settings").effect("menu-confirm")
    end
    function self:key(k)
        if self.chosen then return end
        if k=="a" or k=="d" then self.selected=(self.selected-1+(k=="d" and 1 or -1))%3+1
        elseif k=="enter" or k=="return" then self:choose(self.selected) end
    end
    for i=1,3 do
        local c=M.newCard(panel);self.cards[i]=c
        c.node.touchEnabled=true
        c.node:slot("MouseMove",function() if panel.visible and not self.chosen then self.selected=i end end)
        c.node:slot("Tapped",function()
            if panel.visible and self.age>.16 then self:choose(i) end
        end)
    end
    function self:open(cards,g)
        self.selected,self.age,self.chosen=1,0,nil
        panel.visible=true;title.text=("升至 %d 级 · 选择强化"):format(g.level-g.pending+1)
        for i,c in ipairs(self.cards) do c.focus=0;c:bind(cards[i],g:rank(cards[i].id)) end
        self:update(0)
    end
    function self:update(dt)
        if not panel.visible then return end
        self.age=self.age+dt
        if self.chosen then self.elapsed=self.elapsed+dt end
        local exit=self.chosen and math.min(1,self.elapsed/.15) or 0
        shade.opacity=math.min(1,self.age/.20)
        title.opacity=math.min(1,self.age/.18);sub.opacity=title.opacity;hint.opacity=title.opacity
        title.scaleX=.47+.03*title.opacity
        for i,c in ipairs(self.cards) do
            local k=math.min(1,math.max(0,(self.age-(i-1)*.055)/.26))
            local ease=1-(1-k)^3
            c.focus=c.focus+((self.selected==i and 1 or 0)-c.focus)*math.min(1,dt*16)
            c.node.opacity=ease*(self.chosen and i~=self.chosen and (1-exit) or 1)
            c.node.position=V(480+(i-2)*226,223+6*c.focus-14*(1-ease))
            local scale=.95+.05*ease+.034*c.focus
            c.node.scaleX,c.node.scaleY=scale,scale
            c:light(self.age,c.focus,self.chosen==i)
        end
        if self.chosen and exit>=1 then
            local i=self.chosen;panel.visible=false;accept(i)
        end
    end
    panel.visible=false
    return self
end
return M
