-- Only plain game data crosses the save boundary. Actors re-enter in a grounded idle pose.
local Growth=require("Game.endless-growth")
local Weapons=require("Game.endless-weapons")
local Martial=require("Game.endless-martial")
local Routes=require("Game.endless-routes")
local C={}
local porterFields={"state","t","stunLeft","pushLeft","quake"}
local duelFields={"state","t","duelCut","struck","flankX","flankTime","flankTried","stunLeft","pushLeft"}
local function copy(value)
    if type(value)~="table" then return value end
    local data={}
    for k,v in pairs(value) do data[k]=copy(v) end
    return data
end
local function fields(src,names)
    local values={}
    for _,name in ipairs(names) do values[name]=src[name] end
    return values
end
local function assign(dest,src)
    for key,value in pairs(src) do dest[key]=value end
end
local waveFields={"wave","completed","kills","index","wait","timeLeft","warningX","warningSurface","warningKind","announcement","bossDefeated","rewardFood"}
local survivalFields={"levels","counts","selected","total","cooldown","damageTaken","restored","drainBudget","shield"}
local growthFields={"level","xp","pending","levels","history","bossAttack","martial"}
local playerFields={"x","dir","hp","w","stamina","staminaClock","poise","endlessChill"}
function C.capture(run,foes)
    local s,g=run.survival,run.growth
    local c={version=1,player=fields(s.player,playerFields),survival=fields(s,survivalFields),
        growth=fields(g,growthFields),wave=fields(run,waveFields),group=run.plan.group,stats=run.stats,
        screen=run.screen,foes={},drops={},evolved={},hand={},rng=run.rngState(),wallet=s.wallet,waveDamage=run.waveDamage}
    c.bounties,c.waveFood=run.bounties,run.waveFood
    if run.plan.map.pieces then c.streetHeight=s.player.alt end
    c.routeId,c.routeBoard=run.routeId,run.routeBoard
    c.forge=require("Game.endless-forge").snapshot(s.forge)
    c.growthReturn=run.growthReturn
    if run.pausedMartial then c.screen="martial" end
    c.inn=s.inn
    if run.town then c.townX=run.town.x end
    for _,id in ipairs(Weapons.order) do if g.evolved[id] then table.insert(c.evolved,id) end end
    if run.screen=="upgrade" or run.pausedHand then
        c.screen="upgrade"
        for _,card in ipairs(run.pausedHand or run.cards) do table.insert(c.hand,card.id) end
    end
    for _,enemy in ipairs(foes) do
        -- A lethal hit can precede the next defeat-processing tick. Preserve zero HP too.
        local streetFighter=enemy.footman or enemy.spearman
        table.insert(c.foes,{kind=enemy.porter and "mountain_porter" or enemy.duelist and "twin_saber" or enemy.crossbow and "crossbowman" or enemy.spearman and "bamboo_spear" or enemy.footman and "shield_footman" or enemy.elite and "elite" or enemy.kind,x=enemy.x,dir=enemy.dir,hp=enemy.hp,
            maxhp=enemy.maxhp,poise=enemy.poise,terrainHeight=run.plan.map.pieces and enemy.terrainHeight,boss=enemy.endlessBoss,waveSpawn=enemy.waveSpawn,
            porterState=enemy.porter and fields(enemy,porterFields) or nil,
            duelState=enemy.duelist and fields(enemy,duelFields) or nil,
            bowState=enemy.crossbow and fields(enemy,{"state","t","stunLeft","pushLeft"}) or nil,
            footPhase=streetFighter and enemy.state or nil,footTime=streetFighter and enemy.t or nil,
            spearStun=enemy.spearman and enemy.stunLeft or nil,spearPush=enemy.spearman and enemy.pushLeft or nil,
            footStruck=streetFighter and enemy.struck or nil,coinPaid=enemy.coinPaid,defeatCounted=enemy.defeatCounted,bountyWeapon=enemy.bountyWeapon})
    end
    for _,d in ipairs(run.survivalView.drops) do table.insert(c.drops,fields(d,{"id","x","life","base"})) end
    return copy(c)
end
local function cardFor(id)
    if Growth.byId[id] then return Growth.byId[id] end
    for _,card in ipairs(Growth.supplies) do if card.id==id then return card end end
end
local function number(v)
    return type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function integer(v,min)
    return number(v) and v%1==0 and v>=min
end
function C.valid(c)
    if type(c)~="table" or c.version~=1 then return false end
    for _,key in ipairs({"wave","group","player","survival","growth","stats","foes","drops","evolved","hand","rng"}) do
        if type(c[key])~="table" then return false end
    end
    if c.wallet and (not require("Game.endless-economy").valid(c.wallet) or not number(c.waveDamage)) then return false end
    local w,p,s,g=c.wave,c.player,c.survival,c.growth
    if not (integer(w.wave,1) and integer(w.completed,0) and integer(w.kills,0)
        and integer(w.index,1) and number(w.wait) and number(p.x) and number(p.hp) and p.hp>0 and Weapons.rules[p.w]
        and integer(g.level,1) and integer(g.xp,0) and integer(g.pending,0)
        and type(g.levels)=="table" and type(g.history)=="table" and type(s.levels)=="table"
        and type(s.counts)=="table" and integer(s.selected,1) and integer(s.total,0)
        and number(s.cooldown) and number(s.shield) and type(c.stats.damage)=="table"
        and integer(c.rng[1],1) and integer(c.rng[2],1)) then return false end
    if c.screen=="town" and (w.completed~=w.wave or w.wave%5~=0 or not w.bossDefeated or g.pending~=0
        or #c.foes>0 or #c.drops>0 or not number(c.townX)) then return false end
    local spearStep=c.stats.spearFormationStep
    if spearStep~=nil and (not integer(spearStep,0) or spearStep>=require("Game.endless-martial-combat").formationPeriod) then return false end
    if not Martial.valid(g.martial,g.level,g.pending) then return false end
    local origin=c.growthReturn
    if origin then
        if type(origin)~="table" or (origin.screen~="town" and origin.screen~="reward")
            or (c.screen~="upgrade" and c.screen~="martial") or w.wave%5~=0
            or w.wave~=w.completed or not w.bossDefeated then return false end
        if origin.screen=="town" and (not number(origin.x) or origin.page~=nil and origin.page~="pause" and
            (not integer(origin.page,1) or origin.page>6)) then return false end
    end
    if c.forge~=nil and not require("Game.endless-forge").valid(c.forge,w.completed) then return false end
    if c.inn~=nil and not require("Game.endless-inn").valid(c.inn,w.completed) then return false end
    if c.bounties and (not require("Game.endless-bounties").valid(c.bounties) or not number(c.waveFood)) then return false end
    if c.routeId~=nil and not Routes.names[c.routeId] then return false end
    if c.streetHeight~=nil and (not number(c.streetHeight) or c.streetHeight<0) then return false end
    if w.warningSurface~=nil and (not c.routeBoard or not number(w.warningX)
        or not c.group[w.index] or c.group[w.index]=="boss") then return false end
    if c.routeBoard~=nil then
        if not Routes.valid(c.routeBoard,w.wave,c.screen=="town" or origin~=nil and origin.screen=="town") then return false end
        local layout=Routes.current(c.routeBoard)
        if w.warningSurface~=nil and (not c.routeBoard.locked or w.warningSurface~="gallery"
            or not require("Game.endless-street").spawnHeight(layout.map,w.warningX,w.warningSurface)) then return false end
        if c.routeId and c.routeId~=layout.theme then return false end
        if c.routeBoard.locked and c.bounties and c.bounties.map~=layout.map.arena then return false end
    end
    local foods=require("Game.endless-survival-config").foods
    if not foods[s.selected] then return false end
    for i in ipairs(foods) do if not integer(s.counts[i],0) then return false end end
    if c.screen=="upgrade" then
        if #c.hand~=3 or g.pending<1 then return false end
        for _,id in ipairs(c.hand) do if not cardFor(id) then return false end end
    end
    local kinds={mountain_porter=true,twin_saber=true,crossbowman=true,bamboo_spear=true,shield_footman=true,saber=true,gun=true,bow=true,boss=true,elite=true}
    for _,kind in ipairs(c.group) do if not kinds[kind] then return false end end
    local bowPhases={idle=true,walk=true,windup=true,release=true,reload=true,hurt=true,down=true}
    local phases={idle=true,walk=true,guard=true,windup=true,slash=true,recover=true,hurt=true,down=true}
    for _,enemy in ipairs(c.foes) do
        if type(enemy)~="table" or enemy.terrainHeight~=nil and (not number(enemy.terrainHeight) or enemy.terrainHeight<0) or not kinds[enemy.kind] or enemy.footPhase~=nil and ((enemy.kind~="shield_footman" and enemy.kind~="bamboo_spear") or not phases[enemy.footPhase] or not number(enemy.footTime) or enemy.footTime<0 or enemy.footStruck~=nil and type(enemy.footStruck)~="boolean") or not number(enemy.x) or not number(enemy.hp)
            or enemy.spearStun~=nil and (enemy.kind~="bamboo_spear" or not number(enemy.spearStun) or not number(enemy.spearPush))
            or not number(enemy.maxhp) or enemy.kind=="boss" and type(enemy.boss)~="table" then return false end
        if enemy.kind=="mountain_porter" then
            local d=enemy.porterState
            if type(d)~="table" or not (phases[d.state] or d.state=="slam") or not number(d.t) or d.t<0
                or d.stunLeft~=nil and (not number(d.stunLeft) or not number(d.pushLeft)) then return false end
            local q=d.quake
            if q~=nil and (type(q)~="table" or not number(q.x) or not number(q.y) or not number(q.left)
                or q.left<=0 or q.left>require("Game.endless-porter").waveReach or (q.dir~=1 and q.dir~=-1)
                or type(q.spent)~="boolean") then return false end
        end
        if enemy.kind=="twin_saber" then
            local d=enemy.duelState
            if type(d)~="table" or not phases[d.state] or d.state=="guard" or not number(d.t) or d.t<0
                or d.state=="slash" and (not integer(d.duelCut,1) or d.duelCut>3)
                or d.struck~=nil and type(d.struck)~="boolean"
                or d.flankX~=nil and (not number(d.flankX) or not number(d.flankTime))
                or d.stunLeft~=nil and (not number(d.stunLeft) or not number(d.pushLeft)) then return false end
        end
        if enemy.kind=="crossbowman" then
            local b=enemy.bowState
            if type(b)~="table" or not bowPhases[b.state] or not number(b.t) or b.t<0
                or b.stunLeft~=nil and (not number(b.stunLeft) or not number(b.pushLeft)) then return false end
        end
    end
    for _,drop in ipairs(c.drops) do
        if type(drop)~="table" or not foods[drop.id] or not number(drop.x) or not number(drop.life) or drop.base~=nil and not number(drop.base) then return false end
    end
    return true
end
function C.restore(run,c,enterMap,spawn)
    c=copy(c)
    run:clearMap()
    run.pausedHand,run.pausedMartial,run.growthReturn=nil,nil,c.growthReturn
    run.routeId,run.routeBoard=c.routeId,c.routeBoard
    run:startWave(c.wave.wave)
    for _,key in ipairs(waveFields) do run[key]=c.wave[key] end
    run.plan.group=c.group
    enterMap(run.plan.map)
    local s,g=run.survival,run.growth
    assign(s,c.survival)
    s.forge=require("Game.endless-forge").restore(c.forge)
    s.inn=c.inn
    if c.wallet then s.wallet=copy(c.wallet) end
    run.waveDamage=c.waveDamage or -1 -- An older save cannot prove a flawless wave.
    run.bounties,run.waveFood=c.bounties,c.waveFood or -1
    run:refreshBountyHud()
    s:rebuild()
    assign(s.player,c.player)
    if c.streetHeight and run.plan.map.pieces then
        s.player.alt,s.player.grounded=c.streetHeight,false
    end
    g.martial=Martial.new()
    assign(g,c.growth)
    local draft=g.martial.draft
    if draft then
        for _,id in ipairs(draft.ids) do
            if not Martial.effects[id] then g.martial.draft=nil;break end
        end
    end
    for _,id in ipairs(c.evolved) do g.evolved[id]=true end
    run.stats=c.stats
    for _,row in ipairs(c.foes) do
        local enemy=spawn(row.kind,row.x)
        if enemy.porter then assign(enemy,fields(row.porterState,porterFields)) end
        if enemy.duelist then assign(enemy,fields(row.duelState,duelFields)) end
        if enemy.crossbow then assign(enemy,fields(row.bowState,{"state","t","stunLeft","pushLeft"})) end
        if enemy.spearman then enemy.stunLeft,enemy.pushLeft=row.spearStun,row.spearPush or 0 end
        if (enemy.footman or enemy.spearman) and row.footPhase then enemy.state,enemy.t,enemy.struck=row.footPhase,row.footTime,row.footStruck end
        enemy.hp,enemy.maxhp,enemy.poise,enemy.dir=row.hp,row.maxhp,row.poise,row.dir
        if run.plan.map.pieces and row.terrainHeight then
            enemy.terrainHeight,enemy.leapHeight=row.terrainHeight,row.terrainHeight
        end
        enemy.waveSpawn=row.waveSpawn or (not c.wallet and (c.wave.wave%5~=0 or enemy.boss) and c.wave.wave)
        enemy.coinPaid,enemy.defeatCounted=row.coinPaid,row.defeatCounted
        enemy.bountyWeapon=row.bountyWeapon
        if enemy.boss then enemy.endlessBoss=row.boss;run.boss=enemy end
    end
    for _,row in ipairs(c.drops) do
        run.survivalView:drop(row.id,row.x,row.base)
        run.survivalView.drops[#run.survivalView.drops].life=row.life
    end
    if c.screen=="upgrade" then
        local hand={}
        for _,id in ipairs(c.hand) do
            hand[#hand+1]=assert(cardFor(id))
        end
        run:show("upgrade",hand)
    elseif c.screen=="martial" then run:afterGrowth()
    elseif c.screen=="reward" then run:show("reward")
    elseif c.screen=="town" then run:enterTown(c.townX) end
    run.rngState(c.rng)
end
return C
