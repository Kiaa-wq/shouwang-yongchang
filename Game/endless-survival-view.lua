local D,V=Dora,Dora.Vec2
local cfg=require("Game.endless-survival-config")
local Skin=require("Game.endless-ui-skin")
local View={}
View.__index=View

local function foodIcon(id,parent,size)
    local food=cfg.foods[id]
    local n=assert(D.Sprite("Game/assets/images/ui/ration-"..food.icon..".png"))
    n.scaleX=size/math.max(n.width,n.height);n.scaleY=n.scaleX
    if food.tint then n.color3=D.Color3(food.tint) end
    n:addTo(parent)
    return n
end
local function label(parent,x,y,size)
    local n=assert(D.Label("Game/assets/fonts/sarasa-mono-sc-regular.ttf",size))
    n.position=V(x,y);n:addTo(parent)
    return n
end

function View.new(world,layer)
    local self=setmetatable({world=world,drops={},reserve={},slots={}},View)
    self.coins={}
    for i=1,4 do
        local n=D.DrawNode();n:addTo(world,34);n.visible=false
        n:drawDot(V(0,0),6,D.Color(0xff8a5224));n:drawDot(V(0,1),5,D.Color(0xffefbd64))
        n:drawPolygon({V(-1.6,-1),V(1.6,-1),V(1.6,2),V(-1.6,2)},D.Color(0xff55381f))
        self.coins[i]={node=n}
    end
    self.coinIndex=0
    self.bars=D.DrawNode();self.bars:addTo(world,32)
    self.feedback=label(world,0,0,16);self.feedback.order=35
    self.feedback.color3=D.Color3(0x96ff89);self.feedback.visible=false
    self.strip=D.Node();self.strip:addTo(layer,40)
    Skin.sign(self.strip,714,2,237,23,0xeb292e29)
    for id in ipairs(cfg.foods) do
        self.reserve[id]={}
        local x=695+id*49
        Skin.sign(self.strip,x-20,25,42,40,0xef302820)
        local frame=Skin.plate(self.strip,x-14,26,29,3,0xffffc769)
        local icon=foodIcon(id,self.strip,31);icon.position=V(x-2,46)
        Skin.plate(self.strip,x+6,27,14,15,0xdd34271e)
        local count=label(self.strip,x+13,35,12)
        self.slots[id]={frame=frame,icon=icon,count=count}
    end
    self.hint=label(self.strip,834,13,13)
    return self
end

function View:scatter(x,amount,alt)
    if self.hideCoins then return end
    for i=1,math.min(amount,2) do
        self.coinIndex=self.coinIndex%#self.coins+1
        local coin=self.coins[self.coinIndex]
        coin.x,coin.age=x+(i-1)*10,0
        coin.base=self.surface and self.surface(x,alt) or 0
        coin.node.position=V(coin.x,125+coin.base);coin.node.visible=true
    end
end

function View:clearMap()
    for _,coin in ipairs(self.coins) do coin.node.visible=false end
    for _,drop in ipairs(self.drops) do drop.icon:removeFromParent() end
    for id,list in ipairs(self.reserve) do
        for _,icon in ipairs(list) do icon:removeFromParent() end
        self.reserve[id]={}
    end
    self.drops={}
    self.bars:clear()
    self.feedback.visible=false
end

function View:drop(id,x,alt)
    if not id or #self.drops>=cfg.maxDrops then return end
    local icon=table.remove(self.reserve[id]) or foodIcon(id,self.world,21)
    icon.visible=true
    local base=self.surface and self.surface(x,alt) or 0
    icon.order=25;icon.position=V(x,102+base)
    self.drops[#self.drops+1]={id=id,x=x,base=base,icon=icon,life=cfg.dropLifetime}
end

function View:collect(s,dt)
    local p=s.player
    for _,coin in ipairs(self.coins) do
        if coin.node.visible then
            coin.age=coin.age+dt
            local t=math.min(1,coin.age/.48)
            coin.node.position=V(coin.x+(p.x-coin.x)*t*t,125+(coin.base or 0)*(1-t)+(p.alt or 0)*t+50*math.sin(t*math.pi))
            coin.node.visible=t<1
        end
    end
    for i=#self.drops,1,-1 do
        local drop=self.drops[i]
        drop.life=drop.life-dt
        local near=math.abs(p.x-drop.x)<=cfg.pickupRadius and math.abs((p.alt or 0)-(drop.base or 0))<40
        if drop.life<=0 or near and s:give(drop.id) then
            local list=self.reserve[drop.id]
            if #list<cfg.maxDrops//#cfg.foods then
                drop.icon.visible=false;list[#list+1]=drop.icon
            else drop.icon:removeFromParent() end
            table.remove(self.drops,i)
        end
    end
end

local function drawBars(bars,foes,left,right,bottom,top)
    bars:clear()
    local boss
    for _,enemy in ipairs(foes) do
        local sprite=enemy.sprite
        if enemy.boss and enemy.hp>0 then boss=boss or enemy
        elseif enemy.hp>0 and enemy.maxhp>0 and sprite and sprite.visible then
            local bodyWidth=enemy.porter and 130.56 or enemy.spearman and 224.64 or (enemy.duelist or enemy.crossbow or enemy.footman) and 116 or sprite.width
            local half=math.min(42,math.max(14,bodyWidth*.12))
            local x=sprite.x
            local y=sprite.y+(enemy.porter and 130 or (enemy.crossbow or enemy.duelist) and 101 or (enemy.footman or enemy.spearman) and 109 or sprite.height*.65)
            if x+half>=left and x-half<=right and y>=bottom and y<=top then
                local ratio=math.min(1,enemy.hp/enemy.maxhp)
                local color=ratio>.5 and 0xff80bf76 or ratio>=.2 and 0xffffbd55 or 0xffe56555
                bars:drawSegment(V(x-half-1,y),V(x+half+1,y),4,D.Color(enemy.elite and 0xffeed289 or 0xff392921))
                bars:drawSegment(V(x-half,y),V(x-half+2*half*ratio,y),2,D.Color(color))
            end
        end
    end
    return boss
end

function View:render(s,foes,left,right,bottom,top,screen)
    local boss=drawBars(self.bars,foes,left,right,bottom,top)
    self.strip.visible=screen==nil
    for id,slot in ipairs(self.slots) do
        if slot.selected~=(id==s.selected) then
            slot.selected=id==s.selected;slot.frame.opacity=slot.selected and 1 or .4
        end
        if slot.lastCount~=s.counts[id] then
            slot.lastCount=s.counts[id];slot.icon.opacity=slot.lastCount>0 and 1 or .42
            slot.count.text=tostring(slot.lastCount)
        end
    end
    local tenth=math.ceil(s.cooldown*10)
    if self.tenth~=tenth or self.selected~=s.selected then
        self.tenth,self.selected=tenth,s.selected
        local item=cfg.foods[s.selected]
        self.hint.text=("Q 切换　E %s　%s %d%%%s"):format(tenth>0 and ("%.1fs"):format(tenth/10) or "食用",
            item.name,math.floor(item.heal*100+.5),item.shield and (" +%d盾"):format(item.shield) or "")
    end
    self.feedback.visible=s.flash>0 and not screen
    if self.feedback.visible then
        self.feedback.position=V(s.player.x,196+(s.player.alt or 0)+(.7-s.flash)*28)
        self.feedback.text=("+%g"):format(math.floor(s.lastMeal*10+.5)/10)
        self.feedback.opacity=math.min(1,s.flash*4)
        self.bars:drawDot(V(s.player.x,140+(s.player.alt or 0)),8+s.flash*8,D.Color((math.floor(62*s.flash)<<24)|0x87ef85))
    end
    return boss
end
return View
