local cfg=require("Game.endless-survival-config")
local G={}
G.__index=G
G.rarity={"普通","稀有","史诗","传说","神话"}
G.weights={50,30,15,4,1}
G.xp={normal=8,elite=24,boss=50}
G.supplyShield=8
G.cards={}
G.byId={}
G.supplies={
    {id="ward",name="护体",text="护盾 +8",rarity=1,supply=true},
    {id="ration",name="军粮",text="补充食物或护盾",rarity=1,supply=true},
    {id="aid",name="急救",text="恢复 10% 或护盾",rarity=1,supply=true},
}
function G.register(card)
    assert(not G.byId[card.id],card.id)
    G.cards[#G.cards+1]=card
    G.byId[card.id]=card
end
local function card(id,name,text,rarity,max,requires)
    G.register({id=id,name=name,text=text,rarity=rarity,cap=max or cfg.growth[id].cap,requires=requires})
end
card("strength","磨锋","攻击 +1",1)
card("health","养元","生命上限 +10%",1)
card("defense","铁衣","基础防御 +2",1)
card("fortify","固甲","防御倍率 +10%",2)
card("nourishment","食补","食物恢复 +10%",1)
card("lastStand","背水","低血防御 +3",2)
card("drain","饮血","实扣伤害吸血 +1%",3)
card("vitality","体魄","生命 +5% · 防御 +1",3)
card("resistance","金身","常规减伤 +5%",4,nil,"defense")
card("fire","火印","命中有概率附加火伤",3,5)
G.byId.fire.chance=.45;G.byId.fire.cooldown=.25;G.byId.fire.damage=2
card("frost","寒印","命中有概率减速",2,4)
G.byId.frost.chance=.30;G.byId.frost.cooldown=1.8;G.byId.frost.slow=.10
card("haste","疾手","出招速度 +4%",2,5)
card("critical","会心","暴击概率 +5%",2,6)
card("inferno","燎原","强化火印伤害",5,3,"fire")
G.byId.inferno.damage=4
G.register({id="bulwark",name="镇关",text="每次升阶获得 15 护盾",rarity=4,cap=3,unlock="bulwark"})
for _,economicCard in ipairs(require("Game.endless-economy").cards) do G.register(economicCard) end
function G.new(s,random,unlocks)
    return setmetatable({martial=require("Game.endless-martial").new(),s=s,random=random,unlocks=unlocks or {},level=1,xp=0,pending=0,levels={},history={}},G)
end
function G:need() return 20+6*(self.level-1) end
function G:gain(n)
    self.xp=self.xp+n
    while self.xp>=self:need() do
        self.xp=self.xp-self:need()
        self.level=self.level+1
        self.pending=self.pending+1
    end
end
function G:rank(id)
    return self.s.levels[id] or self.levels[id] or 0
end
function G:proc(id,target,now)
    local c=G.byId[id]
    if self:rank(id)==0 or (target.procReady and (target.procReady[id] or 0)>now) or self.random()>=c.chance then return false end
    target.procReady=target.procReady or {}
    target.procReady[id]=now+c.cooldown
    return true
end
function G:draw()
    local groups={}
    for _,c in ipairs(G.cards) do
        if self:rank(c.id)<c.cap and (not c.requires or self:rank(c.requires)>0)
            and (not c.unlock or self.unlocks[c.unlock]) and (not c.weapon or c.weapon==self.s.player.w) then
            local list=groups[c.rarity] or {};groups[c.rarity]=list;list[#list+1]=c
        end
    end
    local result={}
    for i=1,3 do
        local total=0
        for r,w in ipairs(G.weights) do if groups[r] and #groups[r]>0 then total=total+w end end
        if total==0 then break end
        local roll=self.random()*total
        for r,w in ipairs(G.weights) do
            local list=groups[r]
            if list and #list>0 then
                roll=roll-w
                if roll<0 then
                    result[i]=table.remove(list,1+math.floor(self.random()*#list))
                    break
                end
            end
        end
    end
    for _,bonus in ipairs(G.supplies) do
        if #result>=3 then break end
        result[#result+1]=bonus
    end
    return result
end
function G:apply(c)
    if self.pending<=0 then return end
    local id=c.id
    if c.supply then
        if id=="ward" or (id=="ration" and not self.s:give(1)) or (id=="aid" and self.s:heal(self.s.player.maxhp*.1)==0) then
            self.s.shield=self.s.shield+G.supplyShield
        end
    elseif c.economy then
        self.s.levels[id]=math.min(c.cap,self:rank(id)+1)
        self.s:rebuild()
    elseif cfg.growth[id] then self.s:setLevel(id,self:rank(id)+1)
    else self.levels[id]=self:rank(id)+1 end
    self.history[#self.history+1]=c.name
    if self:rank("bulwark")>0 then self.s.shield=self.s.shield+15*self:rank("bulwark") end
    self.pending=self.pending-1
end
return G
