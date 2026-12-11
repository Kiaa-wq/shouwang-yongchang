-- Isolated Dora SSR runtime only. Test implementations never enter the shipped registry.
if audit.entries==1 then
    reset(2,true)
    local M=require("Game.endless-martial")
    local C=require("Game.endless-checkpoint")
    local F=require("Game.endless-forge")
    local g=run.growth
    local nodeCount=0
    for _ in pairs(M.nodes) do nodeCount=nodeCount+1 end
    local retail=M.effects
    local count=0
    for _ in pairs(retail) do count=count+1 end
    assert(#M.routes==16 and nodeCount==48 and count==8)
    M.effects={} -- Exercise the no-candidate and future-tier cases in isolation.
    g.level=4;g:gain(g:need())
    assert(g.pending==1 and M.screen(g)=="upgrade")
    run:afterGrowth();run.choice:choose(1);run.choice:update(.2)
    assert(not run.screen and M.available(g)==1 and g.martial.claimed==0)
    local registered={}
    for _,route in ipairs(M.routes) do
        if route.weapon==1 or route.id=="spear_giant" then
            for tier=1,2 do
                local id=route.id.."."..tier
                M.register(id,{art="Game/assets/images/ui/endless/upgrade_cards/illustrations/bowcraft.png",
                    trigger="test",coefficient=1,limit=1,apply=function(growth) growth.s.shield=growth.s.shield+1 end})
                registered[#registered+1]=id
            end
        end
    end
    reset(2,true);g=run.growth;p.w=3;g.level=4
    run:startWave(5);run.completed=4;run.bossDefeated=true;run.index=#run.plan.group+1
    local total=0
    for lvl=4,9 do total=total+20+6*(lvl-1) end
    g:gain(total+7)
    assert(g.level==10 and g.pending==6 and g.xp==7)
    local function ordinary()
        assert(run.screen=="upgrade")
        local index=run.choice.selected
        key("right");assert(run.choice.selected==index)
        key("d");release("d");assert(run.choice.selected==index%3+1)
        key("a");release("a");assert(run.choice.selected==index)
        key("return");release("return");run.choice:update(.2)
    end
    run:advance(0,p.x,0,field.spawnEnemy,field.withdraw);ordinary()
    assert(run.screen=="martial" and g.pending==5)
    D.sleep(.18);audit.capture("武学突破-测试选兵")
    key("d");key("return");key("return");release("return")
    local d=assert(g.martial.draft)
    assert(d.weapon==1 and p.w==3 and #d.ids==3 and g.martial.claimed==0)
    local old={}
    for _,id in ipairs(d.ids) do assert(M.nodes[id].tier==1);old[id]=true end
    key("r");assert(not old[d.ids[1]] and d.rerolls==0 and not M.reroll(g))
    D.sleep(.18);audit.capture("武学突破-测试秘籍")
    local first=d.ids[1]
    key("escape");release("escape")
    assert(run.screen=="paused" and run:saveLiving())
    local saved=require("Game.endless-profile").open(run.store.dir).data.active.checkpoint
    assert(C.valid(saved) and saved.screen=="martial")
    C.restore(run,saved,field.enterMap,field.spawnEnemy)
    g=run.growth;d=g.martial.draft
    assert(run.screen=="martial" and d.weapon==1 and d.rerolls==0 and d.ids[1]==first)
    local shield=g.s.shield
    key("return");key("return");release("return")
    assert(g.s.shield==shield+1 and g.martial.claimed==1 and not M.claim(g,first,d))
    local nextId=M.nodes[first].branch..".2"
    local pool=M.pool(g,1)
    local unlocked=false
    for _,id in ipairs(pool) do if id==nextId then unlocked=true end;assert(id~=first) end
    assert(unlocked)
    for i=1,5 do ordinary() end
    assert(run.screen=="martial" and M.available(g)==1)
    key("return");release("return")
    assert(#g.martial.draft.ids==1 and not M.reroll(g))
    key("return");release("return")
    assert(not run.screen and g.martial.claimed==2 and #g.history==6)
    run:advance(0,p.x,0,field.spawnEnemy,field.withdraw)
    assert(run.screen=="reward" and run.wave==5)
    g:gain(g:need());update(.01);ordinary()
    assert(run.screen=="reward");run.menuButtons[1]:emit("Tapped")
    assert(run.screen=="town" and run.wave==5)
    run.town:open(1)
    local cp=C.capture(run,{})
    cp.forge={spear=1,blade=0,bow=3,gun=2,armor=2,worn="heavy"}
    assert(C.valid(cp));C.restore(run,cp,field.enterMap,field.spawnEnemy)
    assert(g.s.forge.weapon==3 and g.s.forge.armor==2 and g.s.forge.worn=="heavy")
    local compatible=C.capture(run,{}).forge
    for _,k in pairs(F.weaponKey) do assert(compatible[k]==3) end
    cp.forge.bow=4;assert(not C.valid(cp))
    assert(F.restore(nil).weapon==0 and not F.quote(run,"spear"))
    run.town:open(1)
    local x=run.town.x
    g.level=14;g:gain(g:need());update(.01);ordinary()
    assert(run.screen=="martial")
    key("return");release("return")
    local townSave=C.capture(run,{})
    assert(C.valid(townSave))
    C.restore(run,townSave,field.enterMap,field.spawnEnemy)
    key("return");release("return")
    assert(run.town and run.town.page==1 and run.wave==5 and run.town.x==x)
    run:show(nil);run:startWave(6)
    assert(g.martial.claimed==3 and g.martial.learned[first] and p.w==3)
    M.effects=retail
    reset(2,true)
    assert(run.growth.martial.claimed==0 and next(run.growth.martial.learned)==nil)
    print("ENDLESS: martial 48 nodes, empty pool protection, 4-10 overflow, ordinary rewards, non-equipped weapon, prerequisites, reroll, saved draft, double confirm, boss and town return, inheritance and legacy forge PASS")
end
