-- Exercised in the real endless scene before the standard combat regression.
do
    local E=require("Game.endless-economy")
    local G=require("Game.endless-growth")
    local C=require("Game.endless-checkpoint")
    local s,g=run.survival,run.growth
    local w=s.wallet
    local purse=campBag.coins
    local crystals=run.store.data.crystals
    assert(E.valid(w) and w.balance==0)
    run.survivalView.hideCoins=true
    local function foe(kind,elite,wave)
        return {kind=kind,x=p.x+50,hp=0,elite=elite,waveSpawn=wave}
    end
    local paid={}
    for _,row in ipairs({{"saber",false,2,4},{"bow",false,3,6},{"saber",true,15,30},{"boss",false,60,100}}) do
        local a=foe(row[1],row[2],1)
        local before=w.balance
        run:defeated(a)
        local gained=w.balance-before
        assert(gained>=row[3] and gained<=row[4])
        local kills=run.kills
        run:defeated(a)
        assert(w.balance==before+gained and run.kills==kills)
        paid[#paid+1]=gained
    end
    local before=w.balance
    run:defeated(foe("saber",false,nil));assert(w.balance==before)
    for _,v in ipairs(run.survivalView.coins) do assert(not v.node.visible) end
    assert(E.complete(s,1,"normal",s.damageTaken)==10 and E.complete(s,1,"normal",s.damageTaken)==0)
    assert(E.complete(s,4,"elite",s.damageTaken)==20 and E.complete(s,5,"boss",s.damageTaken)==50)
    assert(E.complete(s,6,"normal",s.damageTaken-1)==0)
    before=w.stage
    E.kill(s,foe("boss",false,11),3,11);assert(w.stage>before)
    assert(w.balance==w.base+w.stage+w.cards+w.challenge)
    local drawn={}
    local seed=98765
    local picker=G.new(s,function()
        seed=seed*48271%2147483647
        return seed/2147483647
    end,{})
    for i=1,1600 do for _,candidate in ipairs(picker:draw()) do drawn[candidate.id]=true end end
    for _,c in ipairs(E.cards) do
        assert(G.byId[c.id]==c and drawn[c.id])
        for i=1,c.cap+1 do g.pending=1;g:apply(c) end
        assert(g:rank(c.id)==c.cap)
    end
    before=w.cards
    for i=1,12 do E.kill(s,foe("saber",false,1),1,1) end
    assert(w.cards>before)
    w.balance=200;s:rebuild();p.hp=p.maxhp*.4
    local hp=p.maxhp
    local attack,armor=s.stats.wealthAttack,s:defense()
    assert(math.abs(attack-.22)<1e-8 and armor==8 and hp==130)
    p.w=6
    local target=field.spawnEnemy("saber",p.x+50)
    damage(target,p,1)
    assert(math.abs(target.maxhp-target.hp-28*1.22)<.001)
    assert(not E.spend(s,1,0) and not E.spend(s,1,201) and not E.spend(s,1,-1))
    assert(not E.spend(s,1,1,101) and not E.spend(s,1,0/0))
    assert(E.spend(s,1,100,10) and w.balance==110 and w.spent==90)
    assert(not E.spend(s,1,90) and w.spent==90 and math.abs(p.hp/p.maxhp-.4)<1e-8)
    assert(p.maxhp==115 and s:defense()==5 and math.abs(s.stats.wealthAttack-.11)<1e-8)
    E.kill(s,foe("boss",false,11),3,11);assert(math.abs(p.hp/p.maxhp-.4)<1e-8)
    p.hp=0;s:rebuild();assert(p.hp==0 and not E.spend(s,2,1))
    p.hp=1
    local cp=C.capture(run,{})
    assert(C.valid(cp))
    assert(not E.valid({balance=math.huge}))
    cp.wallet.balance=-1;assert(not C.valid(cp));cp.wallet=nil
    assert(C.valid(cp))
    reset(2,true)
    C.restore(run,cp,field.enterMap,field.spawnEnemy)
    assert(run.survival.wallet.balance==0)
    assert(campBag.coins==purse and run.store.data.crystals==crystals)
    print(("ENDLESS: economy single payouts %s; flawless 10/20/50; stage, cards, damage, spending, legacy checkpoint and isolation PASS"):format(table.concat(paid,"/")))
    run.survivalView.hideCoins=false
    reset(2,true)
end
