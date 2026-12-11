-- Runs from the normal lobby in a disposable game profile.
if audit.entries==1 then
    local UI=require("Game.endless-card-view")
    local G=require("Game.endless-growth")
    local weapons=require("Game.endless-weapons")
    D.App.winSize=D.Size(1280,720);D.sleep(.4)
    key("4")
    local captured=false
    for frame=1,18000 do
        local enemy=foes[1]
        if enemy and p.state=="idle" then p.dir=enemy.x>=p.x and 1 or -1;key("j") end
        step()
        if run.kills==2 and not captured then
            D.sleep(.45)
            assert(run.growth.xp==16 and run.growth:need()==20)
            assert(math.abs(run.experience.amount-.8)<.015)
            assert(run.survival.wallet.balance>0)
            audit.capture("经验条-实机");captured=true
        end
        if run.screen=="upgrade" then break end
    end
    assert(captured and run.screen=="upgrade" and run.growth.level==2 and run.growth.xp==4)
    D.sleep(.48)
    local hand=run.cards
    local waveTime=run.wait
    audit.capture("三选一-实机")
    assert(run.wait==waveTime and run.experience.node.visible)
    D.App.winSize=D.Size(800,600);D.sleep(.35);audit.capture("三选一-4比3")
    D.App.winSize=D.Size(1440,900);D.sleep(.35)
    local options={}
    for _,c in ipairs(G.cards) do options[#options+1]=c end
    for _,c in ipairs(G.supplies) do options[#options+1]=c end
    options[#options+1]=UI.reward(nil,weapons)
    for _,id in ipairs(weapons.order) do options[#options+1]=UI.reward(id,weapons) end
    local page=D.Node();page.size=D.Size(960,540);page.position=D.Vec2(480,270);page:addTo(hud.layer,200)
    local shade=D.DrawNode();shade:addTo(page)
    shade:drawPolygon({D.Vec2(0,0),D.Vec2(960,0),D.Vec2(960,540),D.Vec2(0,540)},D.Color(0xff322b22))
    local title=UI.label(page,UI.font.title,34,480,468,0xffdfa1)
    local function gallery(entries,name,heading)
        title.text=heading
        local nodes={}
        local five=#entries==5
        for i,c in ipairs(entries) do
            local view=UI.newCard(page);view:bind(c,run.growth:rank(c.id));view:light(.8,0,false)
            local scale=five and .83 or 1.12
            view.node.scaleX,view.node.scaleY=scale,scale
            view.node.position=D.Vec2(480+(i-(#entries+1)/2)*(five and 184 or 258),250)
            nodes[#nodes+1]=view.node
        end
        D.sleep(.05);audit.capture(name)
        for _,n in ipairs(nodes) do n:removeFromParent() end
    end
    gallery({G.byId.richBlade,G.byId.goldBell,G.byId.magnate},"经济强化-实机","经济强化 · 持币成长")
    gallery({G.byId.defense,G.byId.lastStand,G.byId.drain,G.byId.resistance,G.byId.inferno},"五档稀有度","强化手札 · 五档品阶")
    for i=1,#options,3 do
        local entries={}
        for j=i,math.min(#options,i+2) do entries[#entries+1]=options[j] end
        gallery(entries,("全卡面-%02d"):format((i+2)//3),"强化手札 · "..((i+2)//3).." / "..math.ceil(#options/3))
    end
    page:removeFromParent()
    local choice=run.choice;local count=#run.growth.history
    choice.cards[2].node:emit("MouseMove");assert(choice.selected==2)
    choice.cards[2].node:emit("Tapped");choice.cards[3].node:emit("Tapped")
    key("return");release("return")
    D.sleep(.23)
    assert(not run.screen and #run.growth.history==count+1 and run.growth.history[#run.growth.history]==hand[2].name)
    print(("ENDLESS: real XP 16/20 -> Lv2 4/26, all %d illustrations, five tiers, hover, one claim and three window sizes PASS"):format(#options))
    local cp=assert(audit.townSnapshot)
    require("Game.endless-checkpoint").restore(run,cp,field.enterMap,field.spawnEnemy)
    D.App.winSize=D.Size(1280,720);D.sleep(.4);audit.capture("永昌驿站-古镇长街")
    visit(5);D.sleep(.25);audit.capture("江湖舆图-两地与风险席")
    key("escape");root:emit("KeyUp","escape")
    visit(4);D.sleep(.25);audit.capture("江湖悬赏榜-领取")
    key("escape");root:emit("KeyUp","escape")
    require("Game.endless-checkpoint").restore(run,assert(audit.receiptSnapshot),field.enterMap,field.spawnEnemy)
    visit(4);D.sleep(.25);audit.capture("江湖悬赏榜-交付")
    local B=require("Game.endless-bounties")
    local E=require("Game.endless-economy")
    run.survival.levels.bountyBonus=1
    local expected=0
    for _,r in ipairs(run.bounties.results) do
        if r.done then expected=expected+math.floor(B.specs[r.kind][4]*1.25+.5) end
    end
    assert(B.collect(run)==expected and B.collect(run)==0)
    local settled=require("Game.endless-checkpoint").capture(run,{})
    require("Game.endless-checkpoint").restore(run,settled,field.enterMap,field.spawnEnemy)
    run.town:open(4);assert(B.collect(run)==0)
    key("escape");root:emit("KeyUp","escape")
    run.town:open(5);run.town.atlas.choices[2]:emit("Tapped")
    key("escape");root:emit("KeyUp","escape")
    run.town:open(6);key("return");release("return")
    assert(run.wave==11 and run.plan.layoutId==run.routeBoard.offers[2].layout and arena==3)
    D.sleep(.15);audit.capture("出城实景-"..run.plan.map.name)
    require("Game.endless-checkpoint").restore(run,cp,field.enterMap,field.spawnEnemy)
    visit(3)
    local inn=require("Game.endless-inn")
    local s=run.survival
    p.hp=p.maxhp*.65
    run.town.inn:select(4);D.sleep(.2);audit.capture("江湖食铺-补给")
    run.town.inn:select(5);D.sleep(.2);audit.capture("江湖食铺-疗伤")
    assert(inn.fee({hp=95,maxhp=100})==1 and inn.fee({hp=94.99,maxhp=100})==2)
    assert(inn.fee(p)==7)
    s.wallet.balance=0
    assert(not inn.quote(run,1) and not inn.quote(run,"heal"))
    s.wallet.balance=101;s.levels.longevity=1;s:rebuild();p.hp=p.maxhp*.65
    local oldMax=p.maxhp
    key("return");key("return");assert(run.town.inn.pending and s.wallet.balance==101)
    root:emit("KeyUp","return");key("return");root:emit("KeyUp","return")
    assert(s.wallet.balance==94 and p.hp==p.maxhp and p.maxhp<oldMax)
    local oldHp=p.hp;p.hp=0
    assert(not inn.quote(run,1) and not inn.quote(run,"heal"));p.hp=oldHp
    local qty=s.counts[4];s.counts[4]=0;s.total=s.total-qty
    local remaining=s.inn.remaining[4]
    for i=1,remaining do assert(inn.buy(run,inn.quote(run,4))) end
    assert(not inn.quote(run,4))
    key("escape");root:emit("KeyUp","escape");run.town:open(3)
    assert(s.inn.remaining[4]==0)
    key("escape");root:emit("KeyUp","escape")
    require("Game.endless-checkpoint").restore(run,cp,field.enterMap,field.spawnEnemy)
    s.wallet.balance=math.max(100,s.wallet.balance);s:rebuild()
    print("ENDLESS: inn fee brackets, stock, insolvency, death, key repeat and wealth HP recalculation PASS")
    visit(1)
    local shop=run.town.shop
    shop:select("weapon")
    key("d");root:emit("KeyUp","d");assert(shop.item=="armor")
    key("a");root:emit("KeyUp","a")
    key("return");key("return");assert(shop.pending and shop.item=="weapon")
    root:emit("KeyUp","return")
    shop:select("weapon");D.sleep(.25);audit.capture("铁匠铺-武器锻造")
    shop:select("armor");shop.armorButtons.heavy:emit("Tapped")
    D.sleep(.25);audit.capture("铁匠铺-三种护甲")
    local F=require("Game.endless-forge")
    local s=run.survival
    s.wallet.balance=1500;s:rebuild()
    for _,k in ipairs(F.items) do
        shop:select(k)
        while s.forge[k]<3 do
            local price=F.price(k,s.forge[k])
            local before=s.wallet.balance
            shop.buy:emit("Tapped");shop.confirm:emit("Tapped");shop.confirm:emit("Tapped")
            assert(s.wallet.balance==before-price)
        end
        assert(not F.buy(run,F.quote(run,k)))
    end
    assert(s.stats.push==.75 and s.stats.travel==.95 and F.defense(s.forge.armor,"heavy")==13.75)
    s.wallet.balance=0;run.completed=10;run.wave=10
    assert(not F.buy(run,F.quote(run,"armor")))
    run.completed=5;run.wave=5
    key("escape");root:emit("KeyUp","escape")
    key("d");D.sleep(1);root:emit("KeyUp","d")
    visit(6);D.sleep(.2);audit.capture("永昌驿站-出城确认")
    key("return");release("return");assert(run.wave==6 and not run.town)
    D.sleep(.15);audit.capture("出城实景-"..run.plan.map.name);audit.capture("江湖悬赏榜-战斗进度")
    for _,id in ipairs({3,4,1,6}) do
        p.w=id
        local enemy=field.spawnEnemy("saber",p.x+55)
        local before=enemy.hp
        -- Isolate normal forged damage from random cards for this comparison.
        run.growth.levels={};run.growth.bossAttack=0
        s.levels={};s:rebuild()
        damage(enemy,p,1)
        local base=require("Game.combat-balance").againstRaider(id,false,1,0)
        assert(math.abs(before-enemy.hp-base*1.3)<1e-6,"forged weapon "..id)
        field.withdraw()
    end
    reset(2,true);assert(run.survival.forge.weapon==0 and not run.survival.forge.worn)
    print("ENDLESS: forge UI purchases for combined weapons and armor, caps, insufficient funds, four actual hits and new run PASS")
    assert(not run.bounties)
    run:startWave(6);field.enterMap(run.plan.map);run.wait=100
    local bow={kind="bow",count=0,selected=true}
    local food={kind="fast",count=0,selected=true}
    local clean={kind="clean",count=0,selected=true}
    run.bounties={wave=5,map=run.plan.map.arena,locked=true,jobs={bow,food,clean},results={}}
    p.w=1;p.dir=1
    local target=field.spawnEnemy("saber",p.x+240);target.hp=1;target.waveSpawn=6
    key("j")
    local switched=false
    for frame=1,360 do
        step()
        if not switched and #shots>0 then p.w=6;switched=true end
        if target.defeatCounted then break end
    end
    assert(switched and target.bountyWeapon==1 and bow.count==1,"in-flight arrow ownership")
    run:defeated(target);assert(bow.count==1)
    B.kill(run,{waveSpawn=6,hp=0});assert(bow.count==1)
    local injured=run.survival
    injured.shield=100;injured:takeDamage(10)
    B.finishWave(run);assert(food.count==1 and clean.count==1)
    food.count,clean.count=0,0
    injured.shield=0;injured:takeDamage(40)
    assert(injured:give(1));injured.selected=1;key("e");release("e")
    B.finishWave(run);assert(food.count==0 and clean.count==0)
    run.completed=10;B.arrive(run,{arena=2})
    assert(not B.unpaid(run.bounties) and #run.bounties.results==3)
    assert(not B.valid({jobs={},results={}}))
    reset(2,true)
    print("ENDLESS: real arrow after weapon switch, single death, shield, actual HP loss, eating, expiry and reset PASS")
end
