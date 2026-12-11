local cfg=require("Game.endless-survival-config")
local balance=require("Game.combat-balance")
local Forge=require("Game.endless-forge")
local S={}
S.__index=S
local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<math.huge
end
local function positive(n)
    return finite(n) and math.max(0,n) or 0
end
local function level(n,cap)
    return math.min(cap,math.floor(positive(n)))
end

function S:rebuild()
    local p=self.player
    local ratio=math.max(0,math.min(1,p.hp/p.maxhp))
    local totals={hp=0,armor=cfg.defense,armorPercent=0,attack=cfg.attackBonus,food=0,
        lowArmor=0,steal=0,reduction=0}
    for id,rule in pairs(cfg.growth) do
        local count=(self.levels[id] or 0)+(self.permanent[id] or 0)
        for stat,amount in pairs(rule) do
            if stat~="cap" then totals[stat]=totals[stat]+count*amount end
        end
    end
    local attack,armor,hp=require("Game.endless-economy").bonuses(self.levels,self.wallet and self.wallet.balance or 0)
    totals.wealthAttack=attack
    local worn=Forge.armor[self.forge.worn]
    totals.armor=totals.armor+armor+Forge.defense(self.forge.armor,self.forge.worn)
    totals.travel=worn and worn.speed or 1
    totals.push=worn and worn.push or 1
    self.stats=totals
    p.maxhp=(cfg.health*(1+totals.hp)+hp)*(1+(worn and worn.hp or 0))
    p.hp=p.maxhp*ratio
end

function S:setLevel(id,value)
    local rule=cfg.growth[id]
    if not rule or not finite(value) then return false end
    self.levels[id]=level(value,rule.cap)
    self:rebuild()
    return true
end

function S:defense()
    local p,s=self.player,self.stats
    local extra=p.hp<=p.maxhp*cfg.lowHealth and s.lowArmor or 0
    return (s.armor+extra)*(1+s.armorPercent)
end

function S:baseAttack(weapon)
    weapon=weapon or self.player.w
    return balance.againstRaider(weapon,false,1,0)+Forge.attackBonus(self.forge,weapon,false)
end

function S.damageAfterDefense(raw,defense,reduction)
    raw=positive(raw)
    local defended=raw-.80*positive(defense)
    return math.max(.20*raw,defended*(1-math.min(1,positive(reduction))))
end

function S:takeDamage(raw)
    local p=self.player
    local after=S.damageAfterDefense(raw,self:defense(),self.stats.reduction)
    local shield=positive(self.shield)
    local absorbed=math.min(after,shield)
    self.shield=shield-absorbed
    local lost=math.min(p.hp,after-absorbed)
    p.hp=p.hp-lost
    self.damageTaken=self.damageTaken+lost
    return lost
end

function S:heal(amount)
    local p=self.player
    if p.hp<=0 then return 0 end
    local restored=math.min(p.maxhp-p.hp,positive(amount))
    p.hp=p.hp+restored
    self.restored=self.restored+restored
    return restored
end

function S:onHit(actualDamage)
    local gain=self:heal(math.min(self.drainBudget,positive(actualDamage)*self.stats.steal))
    self.drainBudget=self.drainBudget-gain
end

function S:give(id)
    local item=cfg.foods[id]
    if not item or self.player.hp<=0 or self.total>=cfg.capacity or self.counts[id]>=item.limit then return false end
    self.counts[id]=self.counts[id]+1
    self.total=self.total+1
    if self.total==1 then self.selected=id end
    return true
end

function S:cycle()
    for offset=1,#cfg.foods do
        local id=(self.selected-1+offset)%#cfg.foods+1
        if self.counts[id]>0 then self.selected=id;return end
    end
end

function S:eat()
    local id=self.selected
    if self.cooldown>0 or self.counts[id]==0 then return 0 end
    local food=cfg.foods[id]
    local gain=self:heal(self.player.maxhp*food.heal*(1+self.stats.food))
    if gain>0 then
        self.shield=self.shield+(food.shield or 0)
        self.counts[id]=self.counts[id]-1
        self.total=self.total-1
        self.cooldown=cfg.cooldown
        self.lastMeal,self.flash=gain,.7
        if self.counts[id]==0 then self:cycle() end
    end
    return gain
end

function S:rollDrop(kind)
    if self.random() >= (cfg.dropChance[kind] or 0) then return end
    local total=0
    for _,item in ipairs(cfg.foods) do total=total+item.weight end
    local draw=self.random()*total
    for id,item in ipairs(cfg.foods) do
        draw=draw-item.weight
        if draw<0 then return id end
    end
end

function S:tick(dt)
    self.cooldown=math.max(0,self.cooldown-dt)
    self.flash=math.max(0,self.flash-dt)
    local cap=self.player.maxhp*cfg.drainPerSecond
    self.drainBudget=math.min(cap,self.drainBudget+cap*dt)
end

-- Phase 06 supplies levels from an endless profile. Copy and bound the accepted fields.
function S.new(player,profile,random)
    local self=setmetatable({player=player,forge=Forge.new(),permanent={},levels={},counts={},selected=1,total=0,
        damageTaken=0,restored=0,shield=0,flash=0,cooldown=0,random=random},S)
    if type(profile)=="table" then
        for id,cap in pairs(cfg.permanentCaps) do self.permanent[id]=level(profile[id],cap) end
    end
    for id in ipairs(cfg.foods) do self.counts[id]=0 end
    self:rebuild()
    self.drainBudget=player.maxhp*cfg.drainPerSecond
    return self
end
return S
