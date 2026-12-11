-- Continue the same real encounter after clearing the first two waves with weapon input.
local function checkEndlessWaves()
    local waves=require("Game.endless-waves")
    -- Only this isolated test enables risk on a finished layout to exercise the third slot.
    do
        local r=require("Game.endless-routes")
        local l=r.layouts.weapon_shops
        local risk=r.risks.blood_market
        assert(l.tested and l.map.id=="weapon_shops" and not risk.testedLayouts.weapon_shops)
        risk.testedLayouts.weapon_shops=true
        local b=r.create(5,7)
        assert(#b.offers==3 and b.offers[3].risk=="blood_market" and r.valid(b,5,true))
        b.selected,b.locked=3,true
        local plan={}
        r.apply(plan,b,10)
        assert(plan.riskId=="blood_market" and plan.layoutId=="weapon_shops" and r.valid(b,10,false))
        local nextPlan={}
        r.apply(nextPlan,b,11);assert(not nextPlan.layoutId)
        risk.testedLayouts.weapon_shops=nil
        assert(not r.valid(b,10,false) and #r.create(5,7).offers==2)
        local e=require("Game.endless-economy")
        local function testWallet() return {wallet=e.new(33),levels={prosper=1},rebuild=function() end} end
        local usual,extra=testWallet(),testWallet()
        local xp=0
        for i=1,25 do
            for _,s in ipairs({usual,extra}) do
                e.kill(s,{kind="saber",waveSpawn=6,hp=0},2,6,s==extra and risk or nil)
            end
            xp=xp+8+r.bonus(extra.wallet,"riskXpCarry",8,risk.xp)
        end
        assert(xp==240 and e.valid(extra.wallet) and extra.wallet.base==usual.wallet.base*135//100)
        assert(extra.wallet.stage==usual.wallet.stage and extra.wallet.cards==usual.wallet.cards)
        assert(e.awardBounty(extra,35)==35 and e.complete(extra,6,"normal",nil)==10)
        print("ENDLESS: isolated risk eligibility, five-wave expiry, 135/120 base-only rewards PASS")
    end
    do
        local d=field.difficulty
        for _,w in ipairs({5,10,15,20,25,30,50,51,100,101,1000}) do
            local a={hp=200,maxhp=200,boss=true}
            d.spawn(a,w,function() return 0 end)
            assert(#a.endlessBoss.names==math.min(3,math.max(0,w//5-3)))
            assert(a.endlessSpeed<=1.35 and a.maxhp>=200)
            a.hp=a.maxhp*.25
            local hits=0
            local function tick(dt) d.tick(a,p,dt,w,run.plan.map,1,field.spawnEnemy,function() hits=hits+1 end) end
            tick(3)
            assert(a.endlessBoss.phase==(w==5 and 1 or w==10 and 2 or 3))
            if w>=10 then
                assert(hits==0 and a.endlessBoss.mark)
                a.endlessBoss.mark.x=p.x+500
                tick(2);assert(hits==0)
                tick(8);assert(a.endlessBoss.mark)
                tick(2);assert(hits==1)
            end
        end
        local hp50=d.scales(50)
        assert(math.abs(d.scales(101)-hp50-51*.23)<.001 and d.threat(101)=="深渊")
        print("ENDLESS: boss phases, telegraphed dodge and hit, mutation caps, wave 101+ scaling PASS")
    end
    for _,wave in ipairs({11,12,13,14,19,24,2001}) do
        local plan=waves.plan(wave,function() return .99 end)
        local spent=0
        for _,kind in ipairs(plan.group) do spent=spent+assert(waves.cost[kind]) end
        assert(spent==plan.spent and spent<=plan.budget and plan.budget<=300 and #plan.group<=waves.maxQueue)
    end
    assert(waves.plan(1000).group[1]=="boss")
    assert(waves.plan(11,function() return 0 end).group[1]~=waves.plan(11,function() return .99 end).group[1])
    for _,map in ipairs(waves.maps) do
        for _,x in ipairs(map.bounds) do
            for _,side in ipairs({-1,1}) do
                local spot=waves.position(map,x,side,true)
                assert(spot>=map.bounds[1] and spot<=map.bounds[2] and math.abs(x-spot)>=waves.safeDistance)
            end
        end
    end
    local s=run.survival
    do
        local G=require("Game.endless-growth")
        local g=G.new({levels={},player={w=3}},function() return 0 end)
        g.levels.fire=1
        local target={}
        assert(g:proc("fire",target,1) and not g:proc("fire",target,1.1) and g:proc("fire",target,2))
        for _,c in ipairs(G.cards) do g.levels[c.id]=c.cap end
        local supply=g:draw()
        for _,c in ipairs(supply) do assert(c.supply) end
        print("ENDLESS: capped card pool fallback and per-target element cooldown PASS")
    end
    s:setLevel("health",2);s:setLevel("defense",2)
    p.hp=61
    s.shield=4000 -- Keep the timing probe alive while deliberately leaving enemies on screen.
    local initialFood=s.counts[1]
    assert(s:give(1))
    local survived,elites,bosses,changes=0,0,0,0
    local reachedCap,replanned=false,false
    local previousStage=run.plan.stage
    local B=require("Game.endless-bounties")
    local bountyWeapon
    local stageAnnouncement=false
    local bossUpgrade=false
    local survivalKills={}
    for frame=1,36000 do
        local wave,plan=run.wave,run.plan
        if wave==12 then break end
        if wave>=6 and wave<=10 then assert(field.terrain and plan.map==field.terrain.map and arena==2) end
        if wave==11 then assert(plan.layoutId==run.routeBoard.offers[2].layout and arena==3) end
        if run.announcement=="stage" then stageAnnouncement=true end
        if frame%24==0 and run.warningX and (run.warningKind=="boss" or run.warningKind=="elite") then
            render(0)
            assert(run.warningView.kind==run.warningKind and run.warningView.ground.visible)
        end
        if plan.kind=="special" then
            survivalKills[wave]=survivalKills[wave] or run.kills
        end
        if run.warningX and wave==4 and not replanned then
            local index=run.index
            p.x=run.warningX
            while run.warningX do update(1/90) end
            assert(run.index==index and #foes==0)
            replanned=true
        end
        if wave==11 and #foes==waves.maxAlive and not reachedCap then
            local index=run.index
            for _=1,360 do update(1/90) end
            assert(#foes==waves.maxAlive and run.index==index and not run.warningX)
            reachedCap=true
        end
        local foe=foes[1]
        if foe and foe.hp>0 and plan.kind~="special" and (wave~=11 or reachedCap) then
            if foe.hp==foe.maxhp then
                if foe.elite then assert(foe.maxhp==math.floor(150*field.difficulty.scales(wave)+.5));elites=elites+1 end
                if foe.boss then
                    if wave==5 then run.growth:gain(run.growth:need()-run.growth.xp-1) end
                    render(0)
                    assert(foe==run.boss and field.endlessBoss==foe and #foes==1)
                    bosses=bosses+1
                end
            end
            local weapon=p.w
            if bountyWeapon and wave>=6 and wave<=10 then p.w=bountyWeapon end
            damage(foe,p,1)
            p.w=weapon
        end
        update(1/90)
        assert(#run.survivalView.drops==0,"enemy death spawned ground food")
        if wave==5 and run.bossDefeated and run.screen=="upgrade" then bossUpgrade=true end
        pick()
        if frame%12==0 then render(1/90) end
        assert(#foes<=waves.maxAlive and p.hp>0)
        if plan.kind=="special" and wave~=run.wave then
            assert(run.kills==survivalKills[wave] and #foes==0 and not run.warningX)
            for _,shot in ipairs(shots) do assert(not shot.enemy) end
            survived=survived+1
        end
        if run.screen=="reward" then
            s.cooldown=.75
            if wave==10 then
                for id in ipairs(s.counts) do while s:give(id) do end end
            end
            local coins=s.wallet.balance
            assert(coins>0 and s.wallet.lastWave==wave)
            local hp,shield,kills,weapon,count=p.hp,s.shield,run.kills,p.w,s.total
            local maxhp,defense=p.maxhp,s.levels.defense
            assert(run.bossDefeated and run.completed==wave and s.counts[1]>initialFood)
            local expectedFood=wave==5 and run.rewardFood and 1 or 0
            assert(run.menuButtons[1].x==480 and run.primary.text=="领取并回城" and run.focus.current()==run.menuButtons[1])
            assert(run:saveLiving())
            local ledger=require("Game.endless-profile").open(run.store.dir)
            local cp=ledger.data.active.checkpoint
            assert(cp.screen=="reward" and cp.wave.wave==wave and cp.wave.bossDefeated and cp.wave.rewardFood==run.rewardFood)
            require("Game.endless-checkpoint").restore(run,cp,field.enterMap,field.spawnEnemy)
            assert(run.screen=="reward" and math.abs(s.shield-shield)<1e-6,("reward restore %s %.12f %.12f"):format(tostring(run.screen),s.shield,shield))
            local oldArena=arena
            for _=1,90 do update(1/90) end
            assert(run.wave==wave and run.screen=="reward")
            key("return");key("return");root:emit("KeyUp","return")
            assert(run.screen=="town" and run.wave==wave and #foes==0 and #shots==0)
            local elapsed,level,xp=run.stats.elapsed,run.growth.level,run.growth.xp
            local town=run.town
            for _=1,180 do update(1/90) end
            assert(run.stats.elapsed==elapsed and run.growth.xp==xp and run.growth.level==level)
            key("d");for _=1,2 do town:tick(.1) end
            root:emit("KeyUp","d")
            assert(town.near==1 and not town.held.d)
            key("f");assert(town.page==1);root:emit("KeyUp","f")
            local forge=require("Game.endless-forge")
            assert(forge.cap(run.completed)==(wave==5 and 3 or 6))
            assert(s.forge.weapon==(wave==5 and 0 or 1))
            local priorRatio=p.hp/p.maxhp
            assert(forge.equip(run,"medium") and math.abs(p.hp/p.maxhp-priorRatio)<1e-9)
            assert(forge.equip(run,"light") and s.stats.travel==1.08 and math.abs(p.hp/p.maxhp-priorRatio)<1e-9)
            local quote=forge.quote(run,"weapon")
            local price=forge.price("weapon",quote.level)
            assert(forge.buy(run,quote) and not forge.buy(run,quote))
            assert(s.wallet.balance==coins-price and math.abs(p.hp/p.maxhp-priorRatio)<1e-9)
            if wave==5 then assert(forge.buy(run,forge.quote(run,"armor"))) end
            coins,hp,maxhp=s.wallet.balance,p.hp,p.maxhp
            for _,id in ipairs({3,4,1,6}) do assert(forge.attackBonus(s.forge,id,false)>0) end
            print("ENDLESS: forge single debit, armor switch and persistent weapon rank PASS wave "..wave)
            key("escape");root:emit("KeyUp","escape")
            for i=1,6 do
                visit(i);assert(town.page==i)
                key("escape");root:emit("KeyUp","escape");assert(not town.page)
            end
            town:open(4)
            local board=run.bounties
            assert(#board.jobs==6 and board.wave==wave)
            if wave==5 then
                local chosen
                for i=1,5 do
                    local w=B.specs[board.jobs[i].kind][5]
                    if w then chosen,bountyWeapon=i,w;break end
                end
                assert(chosen and B.toggle(run,chosen))
                local second=chosen%5+1
                assert(B.toggle(run,second) and not B.toggle(run,second%5+1))
                assert(B.toggle(run,second) and B.toggle(run,second) and B.toggle(run,6))
                assert(B.collect(run)==0)
            else
                assert(#board.results==3 and B.unpaid(board) and not B.toggle(run,1))
                audit.receiptSnapshot=require("Game.endless-checkpoint").capture(run,{})
                local before=s.wallet.balance
                local added=B.collect(run)
                assert(added>=35 and s.wallet.balance==before+added and B.collect(run)==0)
                coins,hp,maxhp=s.wallet.balance,p.hp,p.maxhp
                print("ENDLESS: five offers, 2+1 lock, genuine weapon kills, wave 10 delivery and single payout PASS")
            end
            key("escape");root:emit("KeyUp","escape")
            town:open(4);assert(run.bounties==board)
            key("escape");root:emit("KeyUp","escape")
            town:open(3)
            key("s");root:emit("KeyUp","s");assert(town.inn.index==2)
            key("w");root:emit("KeyUp","w");assert(town.inn.index==1)
            local inn=require("Game.endless-inn")
            local purchaseId=1
            if wave==5 then
                while not inn.quote(run,purchaseId) and purchaseId<4 do purchaseId=purchaseId+1 end
                local qty=s.counts[purchaseId]
                local bill=assert(inn.quote(run,purchaseId))
                assert(inn.buy(run,bill) and not inn.buy(run,bill))
                assert(s.counts[purchaseId]==qty+1 and s.inn.remaining[purchaseId]==inn.stock[purchaseId]-1)
                p.hp=math.min(p.hp,p.maxhp*.95)
                local treatment=assert(inn.quote(run,"heal"))
                assert(inn.buy(run,treatment) and not inn.buy(run,treatment))
                assert(p.hp==p.maxhp and not inn.quote(run,"heal"))
                assert(s.wallet.balance==coins-bill.price-treatment.price)
                expectedFood=expectedFood+1
            else
                assert(s.inn.wave==10 and s.inn.remaining[1]==inn.stock[1] and not inn.quote(run,1))
            end
            coins,hp,maxhp=s.wallet.balance,p.hp,p.maxhp
            key("escape");root:emit("KeyUp","escape")
            assert(not run.routeId)
            town:open(5)
            town.atlas.choices[1]:emit("Tapped");assert(run.routeId=="qing_shi")
            key("d");root:emit("KeyUp","d");key("return");root:emit("KeyUp","return")
            assert(run.routeId=="dao_shi")
            local routes=require("Game.endless-routes")
            local offers=run.routeBoard.offers
            local target=wave==5 and 1 or 2
            town.atlas.choices[target]:emit("Tapped")
            local layout=routes.current(run.routeBoard)
            assert((wave==5 and layout.map.pieces or wave==10 and layout.theme=="dao_shi" and layout.map.pieces) and #offers==2 and not town.atlas.choices[3].touchEnabled)
            town.atlas.choices[3]:emit("Tapped")
            assert(run.routeBoard.selected==target and not run.routeBoard.locked)
            if wave==5 then
                local blocked={excludedJobs={}}
                for _,j in ipairs(board.jobs) do if j.selected then blocked.excludedJobs[j.kind]=true end end
                assert(not B.compatible(board,blocked) and B.compatible(board,layout))
            end
            key("escape");root:emit("KeyUp","escape")
            visit(6);key("d");root:emit("KeyUp","d");key("return");root:emit("KeyUp","return")
            assert(not town.page and run.wave==wave,"keyboard return to street")
            visit(6);key("a");root:emit("KeyUp","a");key("return");root:emit("KeyUp","return")
            assert(town.page==5,"keyboard focus on route book")
            key("escape");root:emit("KeyUp","escape");assert(town.page==6)
            key("tab");root:emit("KeyUp","tab");assert(town.page==5)
            key("escape");root:emit("KeyUp","escape")
            assert(town.page==6 and town.detail.text:find(layout.name) and run.routeBoard.offers==offers)
            key("escape");root:emit("KeyUp","escape")
            assert(run:saveLiving())
            local saved=require("Game.endless-profile").open(run.store.dir).data.active
            assert(saved.id==run.runId and saved.checkpoint.screen=="town")
            local checkpoint=require("Game.endless-checkpoint")
            assert(checkpoint.valid(saved.checkpoint))
            assert(saved.checkpoint.routeId==layout.theme)
            local probe=checkpoint.capture(run,{})
            probe.routeBoard.offers[1].layout="weapon_shops"
            assert(not checkpoint.valid(probe))
            probe.routeBoard=nil
            assert(checkpoint.valid(probe))
            checkpoint.restore(run,probe,field.enterMap,field.spawnEnemy)
            assert(routes.current(run.routeBoard)==layout)
            if wave==5 then audit.townSnapshot=saved.checkpoint end
            checkpoint.restore(run,saved.checkpoint,field.enterMap,field.spawnEnemy)
            assert(run.town.x==town.x and run.town.page==nil and run.stats.elapsed==elapsed)
            assert(s.inn.wave==wave and s.inn.remaining[purchaseId]==inn.stock[purchaseId]-(wave==5 and 1 or 0))
            run.menuButtons[1]:emit("Tapped");assert(run.screen=="town")
            visit(6);assert(run.wave==wave)
            key("return");key("return")
            print("ENDLESS: safe town, six entrances, cancel, checkpoint and single departure PASS wave "..wave)
            assert(not run.screen and run.wave==wave+1 and previousStage+1==run.plan.stage)
            assert(s.forge.weapon==wave//5 and s.forge.worn=="light" and not forge.buy(run,quote) and not forge.equip(run,"heavy"))
            local battleSave=checkpoint.capture(run,{})
            assert(run.routeId==layout.theme and battleSave.routeBoard.locked and checkpoint.valid(battleSave))
            checkpoint.restore(run,battleSave,field.enterMap,field.spawnEnemy)
            assert(run.plan.map==layout.map and run.bounties.map==arena)
            print("ENDLESS: two route choices, gate review, checkpoint and existing arena PASS wave "..wave)
            assert(run.bounties.locked and not B.toggle(run,1) and B.collect(run)==0)
            assert(s.wallet.balance==coins and s.wallet.lastWave==wave)
            assert(s==run.survival and p==s.player and math.abs(p.hp-hp)<1e-6 and math.abs(p.maxhp-maxhp)<1e-6 and p.w==weapon)
            assert(s.levels.defense==defense and math.abs(s.shield-shield-waves.rewardShield)<1e-6 and s.total==count+expectedFood and run.kills==kills)
            assert(s.cooldown==.75)
            assert(arena==layout.map.arena and backgrounds[arena].visible and not backgrounds[arena==2 and 3 or 2].visible)
            assert(p.x==run.plan.map.start and #foes==0 and #fallenRaiders==0 and #shots==0 and #fx==0 and #run.survivalView.drops==0)
            render(0)
            assert(not field.endlessBoss and run.warningView.flag.visible and not run.warningView.ground.visible)
            if wave==5 then
                local qty=s.counts[purchaseId]
                p.hp=p.maxhp*.45
                for _=1,4 do if s.selected~=purchaseId then key("q");release("q") end end
                key("e");release("e");assert(s.counts[purchaseId]==qty)
                s:tick(.8);key("e");release("e")
                assert(s.counts[purchaseId]==qty-1 and p.hp>p.maxhp*.45 and s.cooldown>0)
                print("ENDLESS: wave 5 weapon and armor forge, food purchase, paid heal, save, wave 6 Q/E and cooldown PASS")
            end
            previousStage=run.plan.stage
            changes=changes+1
            print("ENDLESS: boss reward and map "..oldArena.." -> "..arena..", hp="..hp.." food="..s.total)
        end
    end
    assert(run.wave==12 and run.completed==11 and survived==2 and elites==2 and bosses==2 and changes==2)
    assert(reachedCap and replanned and stageAnnouncement and bossUpgrade)
    p.hp=p.maxhp-10
    s:tick(2);assert(s:eat()>0)
    s.shield=0
    print("ENDLESS: timed withdrawal, spawn cap, safety recheck, elite, two Boss stages and budget wave 11 PASS")
end
checkEndlessWaves()
