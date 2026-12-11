local D=Dora
local Focus=require("Game.focus")
local transition=require("Game.endless-page-turn")
local Warning=require("Game.endless-warning")
local Bounties=require("Game.endless-bounties")
local Routes=require("Game.endless-routes")
local Run={}
Run.__index=Run

local Waves=require("Game.endless-waves")
local survivalConfig=require("Game.endless-survival-config")
local Martial=require("Game.endless-martial")
local Growth=require("Game.endless-growth")
local Economy=require("Game.endless-economy")
local Weapons=require("Game.endless-weapons")
local Record=require("Game.endless-record")
local CardUI=require("Game.endless-card-view")

function Run:clearMap()
    self.warningX,self.warningSurface,self.announcement=nil,nil,nil
    self.warningView:hide()
    self.survivalView:clearMap()
end

function Run:reset(player)
    self.store=require("Game.endless-profile").current()
    local active=self.store.data.active
    local resume=self.resume and active and active.checkpoint
    self.resume=nil
    self.runId=resume and active.id or self.store:begin()
    self.profile=self.store.data
    self.result=nil
    self.stats=Record.new()
    self.bounties=nil
    self.routeId,self.routeBoard=nil,nil
    player.w=self.initialWeapon or player.w
    self:clearMap()
    self.foodHeld={}
    self.confirmHeld=false
    self.survival=require("Game.endless-survival").new(player,self.profile,self.random)
    self.survival.wallet=Economy.new(self.rngState()[1])
    self.growth=Growth.new(self.survival,self.random,self.profile and self.profile.unlocks)
    self.cards,self.pausedHand,self.pausedMartial,self.growthReturn=nil,nil,nil,nil
    self.growth.evolved={}
    self.growth.bossAttack=0
    self.completed,self.kills=0,0
    self:startWave(1)
    self:show(nil)
    return resume
end

function Run:refreshBountyHud()
    self.battleHud:setBounties(Bounties.hud(self))
end

function Run:startWave(wave)
    require("Game.scene-music").play("battle")
    self.wave=wave
    self.waveDamage=self.survival.damageTaken
    self.waveFood=self.stats.food
    self.plan=Waves.plan(wave,self.waveRandom)
    Routes.apply(self.plan,self.routeBoard,wave)
    if self.plan.map.pieces then
        local melee={"shield_footman","bamboo_spear","twin_saber","mountain_porter"}
        self.plan.group={table.unpack(self.plan.group)}
        local theme=self.plan.layoutId and Routes.layouts[self.plan.layoutId].theme
        local crossbowSlot=theme=="qing_shi"
        local slots=0
        for i,kind in ipairs(self.plan.group) do
            if crossbowSlot and kind=="bow" then
                self.plan.group[i]="crossbowman";crossbowSlot=false
            elseif slots<#melee and kind=="saber" then
                slots=slots+1
                self.plan.group[i]=melee[slots]
            end
        end
    end
    self:refreshBountyHud()
    self.index,self.wait=1,Waves.preparation
    self.timeLeft=self.plan.seconds
    self.warningX,self.warningSurface=nil,nil
    self.boss,self.bossDefeated,self.rewardFood=nil,false,nil
    self.announcement=self.plan.kind=="special" and "special" or wave>1 and wave%5==1 and "stage" or nil
    if self.announcement then self.wait=Warning.duration(self.announcement) end
end

function Run:report()
    local s=self.stats
    return {wave=self.wave,kills=self.kills,level=self.growth.level,seconds=math.floor(s.elapsed),
        bosses=s.bosses,damage=s.damage,fire=s.fire,food=s.food,healed=self.survival.restored,
        taken=self.survival.damageTaken,cause=s.lastHit,build=Record.build(self.growth),
        coins=self.survival.wallet.balance,coinBounty=self.survival.wallet.bounty,coinChallenge=self.survival.wallet.challenge,
        coinBase=self.survival.wallet.base,coinStage=self.survival.wallet.stage,coinCards=self.survival.wallet.cards}
end

function Run:completeWave()
    Bounties.finishWave(self)
    Economy.complete(self.survival,self.wave,self.plan.kind,self.waveDamage)
    self.completed=self.wave
    self.store:wave(self.runId,self.wave,self.plan.kind,self:report())
end

function Run:defeated(foe)
    if foe.hp>0 or foe.defeatCounted then return end
    foe.defeatCounted=true
    Bounties.kill(self,foe)
    self:refreshBountyHud()
    local risk=Routes.risks[self.plan.riskId]
    local amount=Economy.kill(self.survival,foe,self.plan.stage,self.wave,risk)
    if amount>0 then self.survivalView:scatter(foe.x,amount,foe.leapHeight) end
    self.kills=self.kills+1
    local baseXp=Growth.xp[foe.boss and "boss" or foe.elite and "elite" or "normal"]
    local bonusXp=Routes.bonus(self.survival.wallet,"riskXpCarry",baseXp,risk and foe.waveSpawn==self.wave and risk.xp)
    self.growth:gain(baseXp+bonusXp)
    if foe==self.boss then
        self.stats.bosses=self.stats.bosses+1
        self.bossDefeated=true
    end
end

function Run:afterGrowth()
    local nextScreen=Martial.screen(self.growth)
    if nextScreen then self:show(nextScreen);return end
    local origin=self.growthReturn
    self.growthReturn=nil
    if origin and origin.screen=="town" then
        self:enterTown(origin.x)
        if origin.page then self.town:open(origin.page) end
    else self:show(origin and origin.screen) end
end

function Run:advance(dt,playerX,alive,spawn,withdraw)
    local nextScreen=Martial.screen(self.growth)
    if nextScreen then self:show(nextScreen);return end
    local plan=self.plan
    if self.timeLeft and not self.announcement then
        self.timeLeft=math.max(0,self.timeLeft-dt)
        if self.timeLeft==0 then
            withdraw()
            self:completeWave()
            self:startWave(self.wave+1)
            return
        end
    end
    if self.index>#plan.group then
        if self.timeLeft or (alive>0 and not self.bossDefeated) then return end
        if plan.kind=="boss" then
            if self.bossDefeated then
                withdraw()
                self:completeWave()
                self.rewardFood=self.rewardFood or self.survival:rollDrop("boss")
                self:show("reward")
            end
        else
            self:completeWave()
            self:startWave(self.wave+1)
        end
        return
    end
    self.wait=self.wait-dt
    if self.wait>0 then return end
    self.announcement=nil
    local kind=plan.group[self.index]
    if self.warningX then
        if alive<plan.maxAlive and math.abs(playerX-self.warningX)>=Waves.safeDistance then
            local enemy=spawn(kind,self.warningX,self.warningSurface)
            enemy.waveSpawn=self.wave
            if kind=="boss" then self.boss=enemy end
            self.index=self.index+1
            self.wait=plan.interval
        end
        self.warningX,self.warningSurface=nil,nil
        return
    end
    if alive>=plan.maxAlive then return end
    local side=(self.index+self.wave)%2==0 and 1 or -1
    local preferGallery=(self.wave+self.index)%3==1
    self.warningX,self.warningSurface=Waves.position(plan.map,playerX,side,kind=="boss",preferGallery)
    self.warningKind=(kind=="elite" or kind=="boss") and kind or "normal"
    self.wait=Warning.duration(self.warningKind)
end

function Run:show(screen,hand)
    if self.town then self.town.root:removeFromParent();self.town=nil end
    self.screen=screen
    self.martialView:close()
    self.panel.visible=screen~=nil and screen~="upgrade" and screen~="martial" and screen~="town"
    self.choice.panel.visible=screen=="upgrade"
    self.rewardCard.node.visible=screen=="reward"
    self.detail.visible=screen=="paused" or screen=="lost"
    self.volume.node.visible=screen=="paused"
    if self.volume.node.visible then self.volume.refresh() end
    if not screen or screen=="town" then return end
    if screen=="martial" then self.martialView:open();return end
    if screen=="upgrade" then
        self.cards=hand or self.growth:draw()
        self.choice:open(self.cards,self.growth)
        return
    end
    self.captions[2].text=screen=="lost" and "返回大厅" or "存档回大厅"
    self.captions[3].text=screen=="lost" and "返回首页" or "存档回首页"
    self.menuButtons[1].x=screen=="reward" and 480 or 292
    self.menuButtons[2].x=screen=="reward" and 292 or 480
    if screen=="lost" then
        self.result=self.store:finish(self.runId,"阵亡",self:report()) or self.result
        self:clearMap()
        self.survival.wallet=Economy.new(self.rngState()[1])
        self.survival:rebuild()
        local s=self.survival
        for id in ipairs(s.counts) do s.counts[id]=0 end
        s.total=0
    end
    self.heading.text=screen=="lost" and "挑战结束" or "挑战暂停"
    self.summary.text=("到达第 %d 波　完成 %d 波　击败 %d 人"):format(self.wave,self.completed,self.kills)
    self.primary.text=screen=="lost" and "重新挑战" or "继续战斗"
    local reward=screen=="reward"
    self.heading.x,self.heading.y=reward and 480 or 256,reward and 477 or 396
    self.summary.x,self.summary.y=reward and 480 or 256,reward and 421 or 345
    self.heading.color3=D.Color3(reward and 0xffe5ad or 0x4f3024)
    self.summary.color3=D.Color3(reward and 0xffe5bc or 0x654332)
    self.ledger.reward.visible=reward
    for _,button in ipairs(self.menuButtons) do button.y=reward and 88 or 53 end
    if self.detail.visible then
        local row=self.result or self:report()
        row.earned=row.earned or (self.store.data.active and self.store.data.active.earned) or 0
        self.ledger:update(row,self.survival,screen=="lost")
    end
    if screen=="reward" then
        self.heading.text=("阶段 %d · 首领已击败"):format(self.plan.stage)
        local food=self.rewardFood and survivalConfig.foods[self.rewardFood]
        local s=self.survival
        local fits=food and s.counts[self.rewardFood]<food.limit and s.total<survivalConfig.capacity
        local meal=food and (fits and ("　补给："..food.name) or "　食物栏已满") or ""
        self.summary.text=("奖励：护盾 +%d%s"):format(Waves.rewardShield,meal)
        self.rewardWeapon=Weapons.reward(self.growth)
        self.rewardCard:bind(CardUI.reward(self.rewardWeapon,Weapons),0)
        self.primary.text="领取并回城"
        self.summary.text=self.summary.text.."　回城 · 永昌驿站"
    end
    self.focus.reset()
    self.paint()
end

function Run:unpause()
    local hand=self.pausedHand
    self.pausedHand=nil
    local martial=self.pausedMartial
    self.pausedMartial=nil
    self:show(hand and "upgrade" or martial and "martial" or nil,hand)
end

function Run:key(key)
    if self.leaving then return true end
    if self.screen=="town" then self.town:key(key);return true end
    if key=="q" or key=="e" then
        if not self.foodHeld[key] and not self.screen and self.survival.player.hp>0 then
            if key=="q" then self.survival:cycle() else self.stats.food=self.stats.food+self.survival:eat() end
        end
        self.foodHeld[key]=true
        return true
    end
    if self.screen then
        if (self.screen=="upgrade" or self.screen=="martial") and (key=="return" or key=="enter") then
            if self.confirmHeld then return true end
            self.confirmHeld=true
        end
        if self.screen=="martial" then
            if key=="escape" or key=="esc" then self.pausedMartial=true;self:show("paused")
            else self.martialView:key(key) end
            return true
        end
        if self.screen=="upgrade" then
            if (key=="escape" or key=="esc") and not self.choice.chosen then
                self.pausedHand=self.cards;self:show("paused")
            else self.choice:key(key) end
            return true
        end
        if key=="escape" or key=="esc" then
            if self.screen=="paused" then self:unpause() end
        else
            self.focus.key(key)
            if self.screen then self.paint() end
        end
        return true
    end
    if key=="escape" or key=="esc" then
        if self.survival.player.hp>0 then self:show("paused") end
        return true
    end
    return false
end

function Run:saveLiving()
    if self.survival.player.hp<=0 then return false end
    local a=self.store:capture(self.runId,self:report())
    if not a then return false end
    local previous=a.checkpoint
    a.checkpoint=require("Game.endless-checkpoint").capture(self,self.enemies())
    if self.store:save() then return true end
    a.checkpoint=previous
    return false
end

local Skin=require("Game.endless-ui-skin")

function Run:attach(world,layer,restart,dispose,enterMap)
    self.warningView=Warning.new(world,layer)
    self.survivalView=require("Game.endless-survival-view").new(world,layer)
    local panel=D.Node()
    panel.size=D.Size(960,540);panel.position=D.Vec2(480,270)
    panel.order=100;panel:addTo(layer)
    self.panel=panel
    local function plate(parent,w,h,color)
        local shape=D.DrawNode()
        shape:drawPolygon({D.Vec2(0,0),D.Vec2(w,0),D.Vec2(w,h),D.Vec2(0,h)},D.Color(color))
        shape:addTo(parent)
    end
    plate(panel,960,540,0xb81e211e)
    self.ledger=require("Game.endless-battle-ledger")(panel)
    self.heading=Skin.label(panel,"",260,397,41,0x4f3024,true)
    self.summary=Skin.label(panel,"",260,348,16,0x654332)
    self.detail=self.ledger.root
    self.martialView=require("Game.endless-martial-view")(layer,self)
    self.choice=CardUI.new(layer,function(i)
        if self.screen~="upgrade" or not self.cards then return end
        local card=self.cards[i];self.cards=nil
        self.store.data.cards[card.name]=true
        self.growth:apply(card)
        self:afterGrowth()
    end)
    self.rewardCard=CardUI.newCard(panel)
    self.rewardCard.node.position=D.Vec2(480,270)
    self.rewardCard.node.scaleX,self.rewardCard.node.scaleY=.84,.84
    self.experience=require("Game.endless-experience").new(layer)
    self.battleHud=require("Game.endless-battle-hud").new(layer)
    self.volume=require("Game.volume-sliders")(panel,100,548,109,155)
    self.volume.node.visible=false
    local buttons=D.Node();buttons:addTo(panel)
    local function button(x,title,action,index)
        return Skin.button(buttons,x,56,170,45,title,function()
            if panel.visible and not self.leaving then action() end
        end,index==1)
    end
    world:onAppEvent(function(event)
        if self.leaving or not self.survival or (event~="Quit" and event~="Shutdown" and event~="WillEnterBackground") then return end
        if self.survival.player.hp>0 then self:saveLiving()
        else self.store:finish(self.runId,"阵亡",self:report()) end
    end)
    local function exit(destination)
        if self.leaving or transition.busy() then return end
        if self.screen~="lost" and not self:saveLiving() then
            local message=self.town and self.town.detail or self.summary
            message.text=self.store.error or "存档失败，请重试"
            return
        end
        self.leaving=true
transition.play(function() self:clearMap();dispose();destination() end,true)
    end
    local function travel(map)
        local chill=self.survival.player.endlessChill
        enterMap(map)
        self.survival.player.endlessChill=chill
    end
    function self:enterTown(savedX)
        require("Game.scene-music").play("town")
        self:show("town")
        if not self.routeBoard or self.routeBoard.wave~=self.wave then
            self.routeBoard=Routes.create(self.wave,self.runId,self.routeId)
        end
        Bounties.arrive(self,Routes.current(self.routeBoard).map)
        self.town=require("Game.endless-town")(layer,self,function()
            if self.screen~="town" or self.leaving then return end
            local layout=Routes.current(self.routeBoard)
            local ok,reason=Bounties.compatible(self.bounties,layout)
            if not ok then self.town.detail.text=reason;return end
            self.bounties.map,self.bounties.locked=layout.map.arena,true
            self.routeBoard.locked=true
            self.routeId=layout.theme
            self:clearMap()
            self:startWave(self.wave+1)
            travel(self.plan.map)
            self:show(nil)
        end,function() exit(self.lobby) end,savedX)
    end
    world:slot("KeyUp",function(k)
        if self.town then self.town.held[k:lower()]=nil end
    end)
    local primary,caption=button(292,"",function()
        if self.leaving then return end
        if self.screen=="reward" then
            if self.rewardWeapon then self.growth.evolved[self.rewardWeapon]=true
            else self.growth.bossAttack=self.growth.bossAttack+Weapons.fallbackAttack end
            self.survival.shield=self.survival.shield+Waves.rewardShield
            if self.rewardWeapon then self.store.data.evolutions[Weapons.rules[self.rewardWeapon].evolution]=true end
            if self.rewardFood then self.survival:give(self.rewardFood) end
            self.rewardFood,self.boss=nil,nil
            self.routeId=nil
            self:clearMap()
            travel(self.plan.map)
            self:enterTown()
            if not self:saveLiving() then
                self.town:open("pause")
                self.town.detail.text="自动存档失败，请重试"
            end
        elseif self.screen=="lost" then restart() else self:unpause() end
    end,1)
    self.primary=caption
    local lobby,lobbyText=button(480,"返回大厅",function() exit(self.lobby) end,2)
    local home,homeText=button(668,"返回首页",function() exit(self.home) end,3)
    self.captions={caption,lobbyText,homeText}
    self.menuButtons={primary,lobby,home}
    self.focus=Focus.new(buttons,primary,true,Focus.wasd)
    self.paint=function()
        local selected=self.focus.current()
        Focus.paint(caption,selected==primary,0xffdfaa,.5)
        Focus.paint(lobbyText,selected==lobby,0xffdfaa,.5)
        Focus.paint(homeText,selected==home,0xffdfaa,.5)
    end
end

local sequence=0
return function(lobby,home,profile)
    sequence=sequence+1
    local seed=(math.floor(D.App.runningTime*1000)+sequence)%2147483646+1
    local function stream(state)
        return function()
            state=(state*48271)%2147483647
            return state/2147483647
        end,function(value) state=value or state;return state end
    end
    local random,state=stream(seed)
    local waveRandom,waveState=stream(seed%2147483645+1)
    return setmetatable({lobby=lobby,home=home,profile=profile,random=random,waveRandom=waveRandom,
        rngState=function(pair) return {state(pair and pair[1]),waveState(pair and pair[2])} end},Run)
end
