-- Runs inside main.lua in the disposable Dora SSR project.
if audit.entries==1 then
    local routes=require("Game.endless-routes")
    local cp=require("Game.endless-checkpoint")
    local function enter(id)
        reset(2,true)
        run.routeBoard=routes.create(5,run.runId)
        local theme=routes.layouts[id].theme
        local slot=theme=="dao_shi" and 2 or 1
        run.routeBoard.offers[slot].layout=id
        run.routeBoard.selected,run.routeBoard.locked=slot,true
        run.routeId=theme;run.completed=5
        run:startWave(6);field.enterMap(run.plan.map)
        run.wait=1000
    end
    -- Spawn underneath the player's position, on the opposite side of the one-way slope.
    for _,case in ipairs({{"blade_court","ramp"},{"blade_court","eastRamp"},{"market_lane_v2","ramp"}}) do
        enter(case[1])
        local b=field.terrain.map[case[2]]
        p.x,p.alt,p.grounded=b.x+.53*b.w,b.y+.53*b.rise,true
        local e=field.spawnEnemy("shield_footman",p.x+2)
        local started=false
        for _=1,3600 do
            update(1/90)
            if e.state=="guard" then started=true;break end
        end
        assert(started and e.terrainHeight>20 and math.abs(e.x-p.x)<=48,"under-ramp pursuit "..case[1]..case[2])
    end
    enter("street_battle")
    p.x,p.alt,p.grounded=840,0,true;run.survival.shield=5000
    local walker=field.spawnEnemy("shield_footman",790)
    for _=1,3 do
        -- A shield absorbs damage but the hero may still be in hit recovery.
        for recovery=1,180 do
            if p.state=="idle" and p.grounded then break end
            update(1/90)
        end
        key("space");release("space")
        local apex=0
        for frame=1,125 do
            update(1/90)
            apex=math.max(apex,p.alt)
            assert(math.abs(walker.terrainHeight)<.01,"flat pursuit mirrored a player jump")
        end
        assert(apex>100 and p.grounded,"player must complete each comparison jump")
    end
    print("ENDLESS: both court toes and market ramp reach melee; three flat jumps stay grounded PASS")
    do
        enter("street_battle")
        local t=field.terrain
        -- Start underneath each upper fighting surface and require sustained contact.
        for _,target in ipairs({{450,273},{495,249-116*130/213},{605,133},{890,241}}) do
            field.withdraw()
            p.x,p.alt,p.grounded=target[1],target[2],true
            run.survival.shield=9000
            local e=field.spawnEnemy("shield_footman",855)
            local landed,attacked=false,false
            for tick=1,4200 do
                update(1/90)
                if math.abs(e.x-target[1])<55 and e.terrainVy==0 and
                    math.abs(e.terrainHeight-target[2])<32 and e.terrainHeight>100 then landed=true end
                if landed and e.state=="slash" then attacked=true;break end
            end
            assert(landed and attacked,"bridge melee at x "..target[1])
        end
        local function corpse(kind,x,alt,air)
            enter("street_battle");run.wait=999;p.x=865;p.alt=0;p.grounded=true
            local e=field.spawnEnemy(kind,x)
            e.terrainHeight,e.leapHeight=alt+air,alt+air
            local hit={x=x-10,dir=1,w=4}
            assert(raiders.hit(e,hit,1,0))
            raiders.draw(e)
            assert(math.abs(e.sprite.y-90-alt-air)<.1,"hurt pose lost its floor")
            e.hp=1;assert(raiders.hit(e,hit,1,0));raiders.draw(e)
            assert(math.abs(e.sprite.y-90-alt-air)<.1,"lethal hit lost its floor")
            for i=1,130 do
                update(1/90);render(0)
                assert(e.sprite.y>=90+alt-.05,"corpse passed its supporting surface")
            end
            assert(math.abs(e.sprite.y-90-alt)<.05,("corpse %.2f expected %.2f; overlay %s"):format(e.sprite.y,90+alt,tostring(run.screen)))
        end
        corpse("saber",390,field.street.ground(t.map,390),0)
        corpse("shield_footman",490,249-116*125/213,0)
        corpse("bamboo_spear",910,241,0)
        corpse("saber",930,241,38)
        print("ENDLESS: bridge, stairs, landing and gallery melee; grounded hurt, death and airborne corpse contact PASS")
    end
    local function testShieldFootman()
        local function reach(a,state,limit)
            for _=1,limit do
                if a.state==state then return end
                update(1/90);render(1/90)
            end
            error("footman expected "..state.." got "..a.state)
        end
        for _,id in ipairs({"blade_alley","blade_court"}) do
            enter(id)
            assert(run.plan.group[1]=="shield_footman")
            assert(require("Game.endless-waves").plan(6).group[1]=="saber")
            local map=field.terrain.map
            p.x=id=="blade_alley" and 485 or 575
            p.alt=id=="blade_alley" and map.pieces[3].y or map.deck.y;p.grounded=true
            local e=field.spawnEnemy(run.plan.group[1],id=="blade_alley" and 786 or 62)
            run.survival.shield=5000
            reach(e,"guard",4200)
            assert(math.abs(e.terrainHeight-p.alt)<1,"shield pursuit")
            local hp=e.hp
            local hit={w=3,x=e.x+e.dir*22}
            assert(not raiders.hit(e,hit,1,0) and e.hp==hp)
            local dir=e.dir
            reach(e,"windup",80);assert(e.dir==dir)
            local shield=run.survival.shield
            if id=="blade_court" then
                D.App.winSize=D.Size(1280,720);field.camera=clamp(e.x-480,0,192)
                render(0);audit.capture("刀盾步卒-放盾起刀")
            end
            reach(e,"recover",110)
            assert(run.survival.shield<shield,("swing missed %s x %.1f %.1f h %.1f %.1f shield %.1f/%.1f state %s"):format(id,e.x,p.x,e.terrainHeight,p.alt,shield,run.survival.shield,p.state))
            assert(raiders.hit(e,hit,1,0) and e.hp<hp,"front recovery counter")
            reach(e,"guard",300);hp=e.hp
            hit.x=e.x-e.dir*22
            assert(raiders.hit(e,hit,1,0) and e.hp<hp,"back guard contact")
            reach(e,"windup",350);p.x=e.x-e.dir*30
            shield=run.survival.shield;reach(e,"recover",110)
            assert(run.survival.shield==shield,"turn lock")
            local save=cp.capture(run,foes);assert(cp.valid(save))
            cp.restore(run,save,field.enterMap,field.spawnEnemy)
            e=assert(foes[1]);assert(e.footman)
            assert(e.state=="recover" and raiders.hit(e,hit,1,e.maxhp+100) and e.hp==0)
            update(1/90);assert(#foes==0,"footman death cleanup")
        end
        print("ENDLESS: SHIELD front/back guard, telegraph, locked swing, recovery, two elevated pursuits, checkpoint and death PASS")
    end
    testShieldFootman()
    local function testBambooSpear()
        local S=require("Game.endless-bamboo-spear")
        local function step()
            update(1/90);render(1/90)
        end
        local function reach(e,state,limit)
            for _=1,limit do
                if e.state==state then return end
                step()
            end
            error("bamboo expected "..state.." got "..e.state)
        end
        local function start()
            enter("blade_court");run.announcement=nil
            assert(run.plan.group[3]=="bamboo_spear" and require("Game.endless-waves").plan(6).group[3]=="saber")
            run.survival.shield=5000
            p.x,p.alt,p.grounded,p.dir=610,0,true,-1
            local e=field.spawnEnemy(run.plan.group[3],500)
            reach(e,"windup",100)
            return e
        end
        D.App.winSize=D.Size(1280,720);D.sleep(.4)
        for _,offset in ipairs({S.reach+2,-32,S.reach-2}) do
            local e=start()
            local dir=e.dir
            p.x=e.x+dir*offset
            local before=run.survival.shield
            reach(e,"slash",65)
            assert(run.survival.shield==before and e.dir==dir,"bamboo telegraph or turning")
            step()
            local first=run.survival.shield
            assert((first<before)==(offset>0 and offset<S.reach),"bamboo tip boundary")
            if first<before then
                local save=cp.capture(run,foes);assert(cp.valid(save))
                cp.restore(run,save,field.enterMap,field.spawnEnemy);e=assert(foes[1])
                assert(e.spearman and e.struck and e.state=="slash")
                field.camera=clamp(e.x-480,0,192);render(0);audit.capture("竹枪突卒-突刺")
            end
            reach(e,"recover",60)
            assert(e.dir==dir and run.survival.shield==first,"bamboo duplicate hit")
        end
        local e=start()
        reach(e,"slash",65)
        p.alt=120;p.grounded=false
        local before=run.survival.shield
        for _=1,9 do step() end
        assert(before==run.survival.shield,"bamboo hit above shaft")
        reach(e,"recover",50)
        p.x,p.alt,p.grounded,p.dir,p.w=e.x+160,0,true,-1,6
        key("j");release("j");reach(e,"hurt",150)
        assert(e.hp>0 and e.hp<e.maxhp and e.stunLeft>0,"actual player hit")
        local save=cp.capture(run,foes);assert(cp.valid(save))
        field.camera=clamp(e.x-480,0,192);render(0);D.sleep(.19);audit.capture("竹枪突卒-受击")
        cp.restore(run,save,field.enterMap,field.spawnEnemy);e=assert(foes[1])
        assert(e.spearman and e.state=="hurt" and e.stunLeft>0,"hurt resume")
        reach(e,"idle",180)
        assert(raiders.hit(e,p,1,e.maxhp+100) and e.hp==0 and e.state=="down")
        step();assert(#foes==0,"bamboo death cleanup")
        enter("blade_court")
        p.x,p.alt,p.grounded=575,field.terrain.map.deck.y,true
        e=field.spawnEnemy("bamboo_spear",62)
        reach(e,"windup",4200)
        assert(math.abs(e.terrainHeight-p.alt)<1,"bamboo elevated pursuit")
        print("ENDLESS: BAMBOO telegraph, direction lock, tip inside/outside, overhead evade, single hit, recovery, player strike, hurt resume, pursuit and death PASS")
    end
    testBambooSpear()
    local function testCrossbow()
        local function ticks(n)
            for _=1,n do update(1/90);render(1/90) end
        end
        local function reach(e,state,count)
            for _=1,count do
                if e.state==state then return end
                ticks(1)
            end
            error(("crossbow expected %s got %s x=%.1f h=%.1f target=%.1f/%.1f"):format(state,e.state,e.x,e.terrainHeight,p.x,p.alt))
        end
        enter("blade_court");assert(run.plan.group[2]=="bow")
        enter("tavern_end_v2");run.announcement=nil
        assert(run.plan.group[2]=="crossbowman" and require("Game.endless-waves").plan(6).group[2]=="bow")
        run.survival.shield=5000
        p.x,p.alt,p.grounded,p.dir=1100,0,true,-1
        local e=field.spawnEnemy(run.plan.group[2],730)
        reach(e,"windup",500)
        assert(math.abs(e.terrainHeight-field.terrain.map.pieces[1].y)<1,("crossbow position %.1f %.1f expected height %.1f target %.1f %.1f"):format(e.x,e.terrainHeight,field.terrain.map.pieces[1].y,p.x,p.alt))
        local dir,shield=e.dir,run.survival.shield
        field.camera=clamp(e.x-420,0,768);render(0);audit.capture("机关弩手-低台瞄准")
        assert(#shots==0 and e.state=="windup","early release")
        reach(e,"release",90)
        assert(#shots==1 and shots[1].crossbow and e.dir==dir,"single bolt")
        render(0);audit.capture("机关弩手-发射")
        reach(e,"reload",40)
        ticks(55);assert(#shots==0 and run.survival.shield<shield,"clear bolt missed")
        local save=cp.capture(run,foes);assert(cp.valid(save))
        cp.restore(run,save,field.enterMap,field.spawnEnemy);e=assert(foes[1])
        assert(e.crossbow and e.state=="reload" and math.abs(e.t-save.foes[1].bowState.t)<.001)
        render(0);audit.capture("机关弩手-装填")
        -- Hit from the same platform with an actual player attack during reload.
        p.x,p.alt,p.grounded,p.dir,p.w=e.x+38,e.terrainHeight,true,-1,4
        key("j");release("j");reach(e,"hurt",60)
        assert(e.hp<e.maxhp and e.stunLeft>0)
        render(0);audit.capture("机关弩手-受击")
        assert(raiders.hit(e,p,1,e.maxhp+100));ticks(8);assert(#foes==0)
        enter("market_lane_v2");run.announcement=nil;run.survival.shield=5000
        local t=field.terrain
        p.x,p.alt,p.grounded=912,t.map.deck.y,true
        e=field.spawnEnemy("crossbowman",676)
        e.terrainHeight,e.leapHeight=p.alt,p.alt
        reach(e,"windup",90);p.x=1060
        shield=run.survival.shield
        reach(e,"release",90);ticks(75)
        assert((t.damage["2"] or 0)==1 and #shots==0 and run.survival.shield==shield,"cargo did not intercept")
        local start=e.x
        reach(e,"windup",650)
        assert(e.x>start+3,"crossbow must move to find a clear shot")
        p.x=e.x-100
        reach(e,"release",90);assert(e.dir==1 and #shots==1 and shots[1].v>0,"aim lock")
        print("ENDLESS: CROSSBOW Qing-only wave, low platform, aim lock, one real bolt, cargo intercept, reposition, reload counter, checkpoint and death PASS")
    end
    testCrossbow()
    local function testTwinSaber()
        local function capture(name)
            -- The director reads the rendered scene asynchronously. Hold this combat tick
            -- while it takes the screenshot so the next assertion observes the same combo.
            render(0)
            field.testStill=true
            audit.capture(name)
            field.testStill=nil
        end
        local function ticks()
            update(1/90);render(1/90)
        end
        local function waitFor(e,state,cut)
            for _=1,800 do
                if e.state==state and (not cut or e.duelCut==cut) then return end
                ticks()
            end
            error(("duelist expected %s/%s got %s/%s"):format(state,tostring(cut),e.state,tostring(e.duelCut)))
        end
        local function start(gap)
            enter("street_battle")
            run:startWave(8);run.wait=1000;run.announcement=nil
            assert(run.plan.group[5]=="twin_saber" and require("Game.endless-waves").plan(8).group[5]=="saber")
            p.x,p.alt,p.grounded,p.dir=830,0,true,-1
            run.survival.shield=5000
            return field.spawnEnemy(run.plan.group[5],p.x-gap)
        end
        local e=start(12)
        waitFor(e,"windup")
        local hits,shield=0,run.survival.shield
        for _=1,220 do
            ticks()
            if run.survival.shield~=shield then
                assert(e.duelCut==hits+1 and e.struck,"duplicate or reordered hit")
                hits=hits+1;shield=run.survival.shield
                if hits==1 then
                    local c=cp.capture(run,foes);assert(cp.valid(c))
                    cp.restore(run,c,field.enterMap,field.spawnEnemy);e=assert(foes[1])
                    assert(e.duelist and e.duelCut==1 and e.struck,"lost combo phase")
                end
            end
            if e.state=="recover" then break end
        end
        assert(hits==3 and e.state=="recover","three separate contacts before recovery: "..hits)
        local dur=require("Game.endless-dual-saber").recovery
        for _=1,38 do ticks() end
        assert(e.state=="recover" and e.t<dur and run.survival.shield==shield)
        p.x,p.alt,p.dir,p.w=e.x+34,0,-1,4
        key("j");release("j");waitFor(e,"hurt")
        assert(e.hp<e.maxhp and e.stunLeft>0,"missing actual recovery counter")
        capture("双刀客-刀击后仰")
        assert(raiders.hit(e,p,1,e.maxhp+100) and e.state=="down")
        for _=1,18 do ticks() end
        assert(#foes==0,"death cleanup")
        e=start(80);waitFor(e,"windup")
        assert(e.x>p.x and e.dir==-1,"flank must cross on foot")
        p.x=e.x+32;shield=run.survival.shield
        local names={"双刀客-第一斩","双刀客-第二斩","双刀客-第三斩"}
        local seen=0
        for _=1,150 do
            ticks()
            assert(e.dir==-1,"turned during the locked combo")
            assert(run.survival.shield==shield,"damaged a target behind the locked combo")
            if e.state=="slash" and e.duelCut~=seen then
                assert(e.duelCut==seen+1,"skipped or restarted a cut")
                seen=e.duelCut
                capture(names[seen])
                assert(e.state=="slash" and e.duelCut==seen,"capture advanced combat")
            elseif e.state=="recover" then break end
        end
        assert(seen==3 and e.state=="recover","incomplete three-cut sequence")
        capture("双刀客-收招")
        enter("blade_alley");run:startWave(8);assert(run.plan.group[5]=="twin_saber")
        print("ENDLESS: DUEL three distinct hits, saved cut, recovery counter, hurt, death, flank on foot, locked direction and both map pools PASS")
    end
    testTwinSaber()
    local function testPorter()
        local function tick() update(1/90);render(1/90) end
        local function reach(e,state)
            for _=1,600 do
                if e.state==state then return end
                tick()
            end
            error(("porter expected %s got %s at %.1f/%.1f"):format(state,e.state,e.x,e.terrainHeight))
        end
        local function snap(name)
            render(0);field.testStill=true
            audit.capture("搬山力士-"..name);field.testStill=nil
        end
        local function start(x,hero)
            enter("street_battle");run:startWave(8);run.wait=1000;run.announcement=nil
            assert(run.plan.group[8]=="mountain_porter" and require("Game.endless-waves").plan(8).group[8]=="saber")
            p.x,p.alt,p.dir,p.grounded=hero,0,-1,true
            run.survival.shield=5000
            return field.spawnEnemy(run.plan.group[8],x)
        end
        local e=start(730,840);reach(e,"windup");snap("举锤")
        reach(e,"slam")
        assert(e.quake and run.survival.shield==5000,"shock must travel first")
        for _=1,12 do tick() end
        snap("落锤与冲击波")
        local c=cp.capture(run,foes);assert(cp.valid(c))
        local waveX=e.quake.x
        cp.restore(run,c,field.enterMap,field.spawnEnemy);e=assert(foes[1])
        assert(e.porter and e.quake.x==waveX and e.state=="slam","resume shock position")
        local hits,last=0,run.survival.shield
        for _=1,100 do
            tick()
            if last~=run.survival.shield then hits=hits+1;last=run.survival.shield end
            if not e.quake then break end
        end
        assert(hits==1 and not e.quake,"single travelling shock hit")
        e=start(737,775);reach(e,"slam")
        assert(run.survival.shield<5000 and e.quake.spent,"direct hammer contact")
        last=run.survival.shield
        for _=1,77 do tick() end
        assert(run.survival.shield==last and e.state=="recover","hammer and wave doubled up")
        e=start(730,840);reach(e,"slam");key("space");release("space")
        local jumped=false
        for _=1,100 do tick();jumped=jumped or p.alt>50;if not e.quake then break end end
        assert(jumped and run.survival.shield==5000,"real jump did not clear wave")
        e=start(889,1080);reach(e,"windup");reach(e,"slam")
        assert(not e.quake and field.terrain.damage["2"]==3 and not field.terrain.nodes[2].visible,"hammer must break cargo")
        assert(field.terrain.nodes[1].visible and run.survival.shield==5000,"fixed gallery or protected player damaged")
        c=cp.capture(run,foes);assert(cp.valid(c));cp.restore(run,c,field.enterMap,field.spawnEnemy)
        e=assert(foes[1]);assert(field.terrain.damage["2"]==3 and not field.terrain.nodes[2].visible)
        snap("货箱破坏")
        reach(e,"recover")
        p.x,p.alt,p.dir,p.w=e.x-155,0,1,6
        key("j");release("j");reach(e,"hurt")
        assert(e.hp<e.maxhp and e.stunLeft>0,"counter during recovery")
        for _=1,22 do tick() end
        snap("受击")
        assert(raiders.hit(e,p,1,e.maxhp+100));for _=1,18 do tick() end
        assert(#foes==0,"porter death cleanup")
        enter("blade_court");run:startWave(8);assert(run.plan.group[8]=="mountain_porter")
        print("ENDLESS: PORTER both pools, telegraph, hammer, single travelling front, mid-flight save, jump, cargo only, persistent destruction, counter and death PASS")
    end
    testPorter()
    local function testWeapons(id)
        run.survival.shield=5000
        for i=1,4 do field.spawnEnemy(i%2==0 and "bow" or "saber",p.x+200+i*25) end
        local frames={}
        local last=D.App.runningTime
        for frame=1,180 do
            D.sleep(0)
            local now=D.App.runningTime;frames[frame]=(now-last)*1000;last=now
        end
        table.sort(frames)
        print(("ENDLESS: STREET-FRAME %s samples=180 p50=%.2f p95=%.2f p99=%.2f ms"):format(id,frames[90],frames[171],frames[179]))
        for _,w in ipairs({3,4,1,6}) do
            enter(id);run.wait=.01;p.w=w;run.survival.shield=5000
            for frame=1,24000 do
                local enemy=foes[1]
                if enemy and enemy.hp>0 then
                    local dx=enemy.x-p.x
                    field.testAxis=math.abs(dx)>((w==1 or w==6) and 190 or 33) and (dx>0 and 1 or -1) or 0
                    if p.state=="idle" then
                        p.dir=dx>=0 and 1 or -1
                        if math.abs(dx)<((w==1 or w==6) and 380 or 95) or field.street.block(field.terrain,p.x,p.x+p.dir*80,p.alt,0) then key("j") end
                    end
                else field.testAxis=0 end
                update(1/90)
                if frame%3==0 then render(1/90) end
                if run.screen=="upgrade" or run.screen=="martial" then key("return");release("return");render(.2) end
                if run.wave==7 then break end
            end
            field.testAxis=nil
            if run.wave~=7 then
                for _,enemy in ipairs(foes) do
                    print(("ENDLESS: stalled %s/%d %s x=%.1f h=%.1f player x=%.1f h=%.1f enemy hp=%.1f player hp=%.1f state=%s"):format(id,w,tostring(enemy.ranged),enemy.x,enemy.terrainHeight or 0,p.x,p.alt,enemy.hp,p.hp,enemy.state))
                end
            end
            assert(run.wave==7,id.." weapon "..w)
        end
    end
    for _,id in ipairs({"street_battle","market_lane_v2","tavern_end","tavern_end_v2","blade_alley"}) do
        enter(id)
        local t=field.terrain
        local crate
        for i,b in ipairs(t.map.pieces) do
            if b.kind=="cargo" then crate=i end
            for _,x in ipairs({24,480,860,t.map.bounds[2]-30}) do
                local spawn=assert(require("Game.endless-waves").position(t.map,x,1,true))
                assert(math.abs(spawn-x)>=165 and not field.street.block(t,spawn,spawn,0,7))
            end
            if b.y==0 and b.kind=="table" or b.kind=="eaves" and b.y==60 then
                p.x=b.x+b.w/2;p.alt=0;p.vy=0;p.grounded=true
                key("space");release("space")
                for _=1,145 do update(1/90) end
                assert(p.grounded and p.alt==b.y+b.h,"low platform "..id)
            end
        end
        if id=="tavern_end" then
            p.x,p.alt,p.vy,p.grounded=540,90,0,true
            field.testAxis=-1;key("space");release("space")
            for _=1,100 do update(1/90) end
            field.testAxis=nil
            assert(p.grounded and p.alt==173,"upper eave")
        end
        local box=t.map.pieces[crate]
        p.alt,p.vy,p.grounded=0,0,true
        p.x=box.x+box.w+35
        local shooter=field.spawnEnemy("bow",box.x-95)
        shooter.dir=1
        local hp=p.hp
        enemyShot(shooter,shooter.x+10,90+box.y+box.h*.55)
        for frame=1,36 do update(1/90);render(1/90) end
        assert((t.damage[tostring(crate)] or 0)==1 and p.hp==hp,"arrow cover "..id)
        enter(id);t=field.terrain
        p.x=box.x+box.w+130
        local hunter=field.spawnEnemy("saber",box.x-80)
        for frame=1,1200 do
            update(1/90)
            if hunter.x>box.x+box.w+10 then break end
        end
        assert(hunter.x>box.x+box.w+10,("enemy crossing %s x=%.1f box=%.1f altitude=%.1f state=%s player=%.1f screen=%s"):format(id,hunter.x,box.x,hunter.terrainHeight or 0,hunter.state,p.x,tostring(run.screen)))
        enter(id);t=field.terrain
        p.x=box.x-35;p.alt=0;p.grounded=true;p.vx=0
        field.testAxis=1
        for _=1,90 do update(1/90) end
        field.testAxis=nil
        assert(p.x<box.x and p.x>box.x-12,"crate side")
        p.dir=1;p.w=3
        for frame=1,700 do
            if p.state=="idle" then key("j") end
            update(1/90);render(1/90)
            if not t.nodes[crate].visible then break end
        end
        assert(not t.nodes[crate].visible,"spear failed to break cargo "..id)
        local saved=cp.capture(run,{})
        assert(cp.valid(saved),"terrain checkpoint")
        cp.restore(run,saved,field.enterMap,field.spawnEnemy)
        assert(not field.terrain.nodes[crate].visible)
        run:startWave(7);assert(run.plan.layoutId==id and not field.terrain.nodes[crate].visible)
        enter(id)
        local focus=t.map.pieces[id=="tavern_end" and 2 or 1]
        p.x=focus.x+focus.w/2;p.alt=focus.y+focus.h;p.grounded=true
        field.camera=math.max(0,math.min(768,p.x-480));render(0);D.sleep(.2)
        audit.capture(routes.names[routes.layouts[id].theme].."-"..t.map.name)
        if id=="street_battle" then
            enter(id)
            run.announcement=nil
            run.warningX=nil
            D.App.winSize=D.Size(1280,720);D.sleep(.3)
            p.x,p.alt,p.grounded=1030,241,true
            run.wait=0
            update(1/90)
            local spawnX=assert(run.warningX)
            assert(run.warningSurface=="gallery" and math.abs(spawnX-p.x)>=165)
            for _=1,15 do update(1/90) end
            field.camera=400;render(0)
            assert(run.warningView.ground.visible and run.warningView.ground.x==spawnX and run.warningView.ground.y==331)
            audit.capture("会馆二楼-刷怪预警")
            local pending=cp.capture(run,{})
            assert(cp.valid(pending))
            p.x=spawnX;run.wait=0;update(1/90)
            assert(#foes==0 and run.index==1 and not run.warningX and not run.warningSurface,"unsafe balcony spawn")
            cp.restore(run,pending,field.enterMap,field.spawnEnemy)
            assert(run.warningSurface=="gallery" and run.warningX==spawnX)
            for _=1,120 do update(1/90);if #foes>0 then break end end
            local arriving=assert(foes[1])
            assert(run.index==2 and math.abs(arriving.x-spawnX)<3 and arriving.terrainHeight==241)
            run.wait=1000
            for _=1,24 do update(1/90) end
            field.camera=400;render(0)
            assert(not run.warningView.ground.visible and arriving.terrainHeight==241)
            audit.capture("会馆二楼-敌人生成")
            p.alt,p.grounded=0,true
            for _=1,1400 do
                update(1/90)
                if arriving.terrainHeight<60 then break end
            end
            assert(arriving.terrainHeight<60,"balcony enemy did not reach court")
            local waves=require("Game.endless-waves")
            local _,bossSurface=waves.position(run.plan.map,p.x,1,true,true)
            assert(not bossSurface)
            print("ENDLESS: balcony warned floor, safe cancellation, checkpoint, spawn, descent and ground Boss PASS")
            enter(id)
            run.announcement=nil
            local function walkTo(x)
                for _=1,2400 do
                    local dx=x-p.x
                    field.testAxis=math.abs(dx)<4 and 0 or (dx>0 and 1 or -1)
                    update(1/90)
                    if math.abs(dx)<4 and math.abs(p.vx)<1 and p.grounded then break end
                end
                field.testAxis=nil
                assert(math.abs(p.x-x)<10,("walk %.1f target %.1f"):format(p.x,x))
            end
            D.App.winSize=D.Size(1280,720);D.sleep(.3)
            local sequence=0
            local function jumpOnto(alt)
                key("space");release("space")
                for i=1,7 do
                    sequence=sequence+1
                    audit.capture(("长廊起跳-%02d"):format(sequence))
                    D.sleep(.04)
                end
                for _=1,130 do update(1/90) end
                assert(p.grounded and math.abs(p.alt-alt)<1,("landing %.1f expected %.1f"):format(p.alt,alt))
            end
            -- Start on the low court and use both original Space jumps.
            walkTo(635)
            field.camera=275;render(0);D.sleep(.2)
            audit.capture("长廊起跳-00")
            jumpOnto(133);jumpOnto(241)
            walkTo(1135);assert(p.grounded and p.alt==241)
            field.camera=p.x-510;render(0);D.sleep(.2)
            audit.capture("会馆二楼-长廊站立")
            local balconySave=cp.capture(run,{})
            assert(cp.valid(balconySave))
            cp.restore(run,balconySave,field.enterMap,field.spawnEnemy)
            for _=1,12 do update(1/90) end
            assert(p.grounded and p.alt==241)
            local pursuer=field.spawnEnemy("saber",810)
            for _=1,1500 do
                update(1/90)
                if pursuer.x>750 and math.abs(pursuer.terrainHeight-241)<1 then break end
            end
            assert(pursuer.x>750 and math.abs(pursuer.terrainHeight-241)<1,"gallery pursuit")
            field.withdraw()
            walkTo(1260);assert(p.grounded and math.abs(p.alt-field.street.ground(run.plan.map,p.x))<.02)
            walkTo(1590);assert(p.grounded and p.alt==121)
            -- Test downhill tracking every tick, before reaching the tea bundle.
            field.testAxis=-1
            for frame=1,500 do
                update(1/90)
                assert(p.grounded and math.abs(p.alt-field.street.ground(run.plan.map,p.x))<.02,"downhill feet")
                if p.x<1160 then break end
            end
            field.testAxis=nil
            assert(p.x<1160 and p.alt<17)
            print("ENDLESS: low court -> stone landing -> second floor, gallery walk/save, east ascent and descent PASS")
            for _,point in ipairs({{18,"西街"},{864,"会馆"},{1710,"东街"}}) do
                p.x,p.alt,p.vy,p.grounded=point[1],0,0,true
                for frame=1,160 do update(1/90);render(1/90) end
                assert(field.camera>=0 and field.camera<=768)
                if p.x==18 then assert(field.camera<1) elseif p.x==1710 then assert(field.camera>767) end
                D.sleep(.12);audit.capture("长街会战-"..point[2])
            end
            p.x,p.dir,p.w=850,1,3
            field.camera=400
            field.spawnEnemy("saber",955)
            render(0);D.sleep(.22);key("j");D.sleep(.16)
            audit.capture("长街会战-实战")
            enter(id)
        end
        testWeapons(id)
        print("ENDLESS: STREET "..id.." platforms, crate contact, saved destruction, safe spawn and wave 6 all four weapons PASS")
    end
    local function fight(wave)
        for frame=1,36000 do
            if run.screen=="reward" or run.wave~=wave then return end
            if run.screen=="upgrade" or run.screen=="martial" then key("return");release("return");render(.2) end
            local foe=foes[1]
            if foe and foe.hp>0 then
                local dx=foe.x-p.x
                field.testAxis=math.abs(dx)>190 and (dx>0 and 1 or -1) or 0
                if p.state=="idle" then
                    p.dir=dx>=0 and 1 or -1
                    if math.abs(dx)<420 or field.terrain and field.street.block(field.terrain,p.x,p.x+p.dir*80,p.alt,0) then key("j") end
                end
            else field.testAxis=0 end
            update(1/90);if frame%3==0 then render(1/90) end
        end
        local f=foes[1] or {}
        error(("layout stalled wave %d at %.0f/%.0f, foe %.0f/%.0f hp %.0f screen %s"):format(wave,p.x,p.alt,f.x or 0,f.terrainHeight or 0,f.hp or 0,tostring(run.screen)))
    end
    local function enterFromTown(layoutId)
        local slot=routes.layouts[layoutId].theme=="dao_shi" and 2 or 1
        for _=1,32 do
            reset(2,true)
            if routes.create(5,run.runId).offers[slot].layout==layoutId then break end
        end
        assert(routes.create(5,run.runId).offers[slot].layout==layoutId)
        for i,kind in ipairs({"normal","normal","special","elite"}) do
            assert(run.store:wave(run.runId,i,kind,{}))
        end
        run.completed=4;run:startWave(5);field.enterMap(run.plan.map)
        p.w=6;run.survival.shield=5000
        fight(5);field.testAxis=nil
        assert(run.screen=="reward")
        key("return");release("return")
        assert(run.screen=="town" and run.routeBoard.offers[slot].layout==layoutId)
        visit(5);run.town.atlas.choices[slot]:emit("Tapped")
        assert(routes.current(run.routeBoard).map.id==layoutId)
        render(0);D.sleep(.15);audit.capture(layoutId.."-驿站选图")
        key("escape");root:emit("KeyUp","escape")
        visit(6);key("return");release("return")
        assert(run.wave==6 and not run.screen and run.plan.layoutId==layoutId)
    end
    local function finishStage(layoutId,cargo,second)
        key("4");release("4")
        for wave=6,10 do
            assert(run.wave==wave and run.plan.layoutId==layoutId and not field.terrain.nodes[cargo].visible)
            if second then assert(not field.terrain.nodes[second].visible) end
            fight(wave)
            print("ENDLESS: "..layoutId.." cleared wave "..wave)
        end
        field.testAxis=nil
        assert(run.screen=="reward" and run.completed==10)
        key("return");release("return");assert(run.screen=="town" and run.routeBoard.wave==10)
        print("ENDLESS: "..layoutId.." town selection, five-wave lock and Boss return PASS")
    end
    local function testMarket()
        run.wait=15 -- allow the movement and checkpoint checks before the first spawn
        local function ticks(n) for _=1,n do update(1/90) end end
        p.x,p.alt,p.vx,p.vy,p.grounded=860,0,0,0,true
        key("space");release("space");ticks(124)
        assert(p.grounded and p.alt==169)
        field.camera=380;render(0);D.sleep(.12);audit.capture("正式货巷-台上")
        key("s");release("s");ticks(95);assert(p.grounded and p.alt==0)
        render(0);D.sleep(.12);audit.capture("正式货巷-台下")
        key("space");release("space");ticks(124);assert(p.alt==169 and p.grounded)
        -- Break the elevated crate with the equipped weapon, then reload its disk checkpoint.
        key("1");release("1");p.x=917;p.dir=1 -- use the horizontal spear strike at crate height
        for frame=1,600 do
            if p.state=="idle" then key("j") end
            update(1/90);render(1/90)
            if not field.terrain.nodes[2].visible then break end
        end
        assert(not field.terrain.nodes[2].visible)
        key("escape");assert(run:saveLiving())
        local disk=assert(require("Game.endless-profile").open(run.store.dir).data.active.checkpoint)
        assert(cp.valid(disk) and disk.streetHeight==169 and disk.routeBoard.damage["2"]==3)
        run.store.data.active.checkpoint=disk;run.resume=true;reset(2,true);ticks(3)
        assert(run.wave==6 and p.grounded and p.alt==169 and not field.terrain.nodes[2].visible)
        key("s");release("s");ticks(95)
    end
    local function testTavern()
        local m=assert(field.terrain.map)
        local stone,low,porch,upper,gate=table.unpack(m.pieces,1,5)
        local function tick(n) for _=1,n do update(1/90) end;render(0) end
        local function walk(x)
            for _=1,2600 do
                local dx=x-p.x
                field.testAxis=math.abs(dx)>3 and (dx>0 and 1 or -1) or 0
                update(1/90)
                if math.abs(dx)<=4 and math.abs(p.vx)<1 and p.grounded then break end
            end
            field.testAxis=nil
            assert(math.abs(p.x-x)<9,("walk to %.0f stopped at %.0f"):format(x,p.x))
        end
        local function jump(b)
            key("space");release("space");tick(135)
            local want=b.y+(b.rise or 0)*(p.x-b.x)/b.w
            assert(p.grounded and math.abs(p.alt-want)<.05,("landed at %.0f/%.1f, expected %s %.1f"):format(p.x,p.alt,b.kind,want))
        end
        local function snap(name)
            field.camera=clamp(p.x-480,0,768);for _=1,35 do render(1/90) end;D.sleep(.14)
            audit.capture("正式酒楼-"..name)
        end
        run.wait=1000;run.announcement=nil
        walk(850);jump(stone);walk(779);jump(low);walk(543);jump(porch)
        snap("01-登上酒楼露台")
        walk(445);jump(upper);walk(380)
        assert(p.grounded and p.alt>300)
        snap("02-西侧高檐")
        assert(run:saveLiving())
        local roof=assert(require("Game.endless-profile").open(run.store.dir).data.active.checkpoint)
        assert(cp.valid(roof) and roof.streetHeight>300)
        run.store.data.active.checkpoint=roof;run.resume=true;reset(2,true);tick(3)
        assert(run.plan.layoutId=="tavern_end_v2" and p.grounded and math.abs(p.alt-roof.streetHeight)<.1)
        snap("读档后高檐")
        assert(field.terrain.cameraLift>50,"roof camera headroom")
        print("ENDLESS: TAVERN: stone -> low roof -> balcony -> upper sloping eave by walk and jump PASS")
        local hunter=field.spawnEnemy("saber",850)
        for i=1,3500 do update(1/90);if math.abs(p.alt-hunter.terrainHeight)<12 and math.abs(p.x-hunter.x)<100 then break end end
        assert(math.abs(p.alt-hunter.terrainHeight)<12,("enemy pursuit x%.0f h%.1f target %.1f"):format(hunter.x,hunter.terrainHeight,p.alt))
        field.withdraw()
        key("s");release("s");tick(130)
        assert(p.grounded and math.abs(p.alt-porch.y)<.05,"upper roof drop to balcony")
        walk(460);key("s");release("s");tick(130);assert(p.grounded and p.alt==0)
        p.dir=-1;p.w=3
        for _=1,800 do
            if p.state=="idle" then key("j") end
            update(1/90);render(1/90)
            if not field.terrain.nodes[7].visible then break end
        end
        assert(not field.terrain.nodes[7].visible and run.routeBoard.damage["7"]==3,"wine jars")
        tick(100);walk(1020);assert(p.alt==0);walk(1270);assert(p.alt==0)
        walk(1480);jump(gate);snap("03-茶摊与院门石台")
        assert(run:saveLiving())
        local disk=assert(require("Game.endless-profile").open(run.store.dir).data.active.checkpoint)
        assert(cp.valid(disk));cp.restore(run,disk,field.enterMap,field.spawnEnemy);tick(3)
        assert(p.grounded and math.abs(p.alt-gate.y)<.01 and not field.terrain.nodes[7].visible)
        key("s");release("s");tick(100);assert(p.grounded and p.alt==0)
        print("ENDLESS: TAVERN: enemy roof pursuit, S descent, breakable wine jars, open street, gate jump and disk checkpoint PASS")
        run.wait=.1
    end

    enterFromTown("market_lane_v2");testMarket();finishStage("market_lane_v2",2)
    enterFromTown("tavern_end_v2");testTavern();finishStage("tavern_end_v2",7)
    enterFromTown("blade_alley")
    do
        run.wait=1000
        local step,annex,roof=table.unpack(field.terrain.map.pieces,1,3)
        local function walk(x)
            for _=1,1600 do
                local dx=x-p.x
                field.testAxis=math.abs(dx)>3 and (dx>0 and 1 or -1) or 0
                update(1/90)
                if math.abs(dx)<=4 and math.abs(p.vx)<1 and p.grounded then break end
            end
            field.testAxis=nil;assert(math.abs(p.x-x)<8,"alley walk")
        end
        local function land(keyName,height)
            key(keyName);release(keyName)
            for _=1,145 do update(1/90);render(1/90) end
            assert(p.grounded and math.abs(p.alt-height)<.1,("alley %s height %.1f expected %.1f"):format(keyName,p.alt,height))
        end
        walk(705);land("space",step.y);land("space",annex.y)
        walk(500);land("space",roof.y);walk(245)
        for _=1,55 do render(1/90) end
        D.sleep(.15);audit.capture("一线刀巷-主屋瓦顶")
        assert(run:saveLiving())
        local disk=assert(require("Game.endless-profile").open(run.store.dir).data.active.checkpoint)
        assert(cp.valid(disk));run.store.data.active.checkpoint=disk;run.resume=true;reset(2,true)
        for _=1,8 do update(1/90) end
        assert(run.plan.layoutId=="blade_alley" and p.grounded and math.abs(p.alt-roof.y)<.1)
        local hunter=field.spawnEnemy("saber",790)
        for _=1,4500 do
            update(1/90)
            if math.abs((hunter.terrainHeight or 0)-roof.y)<1 and math.abs(hunter.x-p.x)<100 then break end
        end
        assert(math.abs(hunter.terrainHeight-roof.y)<1 and math.abs(hunter.x-p.x)<100,
            ("alley roof pursuit x %.1f h %.1f"):format(hunter.x,hunter.terrainHeight))
        walk(500);land("s",annex.y);walk(705);land("s",step.y);land("s",0)
        for _=1,3800 do update(1/90);if hunter.terrainHeight<1 then break end end
        assert(hunter.terrainHeight<1,"alley ground pursuit");field.withdraw()
        local waves=require("Game.endless-waves")
        local map=field.terrain.map
        assert(waves.position(map,p.x,-1)<p.x-waves.safeDistance and waves.position(map,p.x,1)>p.x+waves.safeDistance-1)
        run.wait=.1
        print("ENDLESS: ALLEY stone, annex and main roof, S descent, enemy ascent/descent, safe sides and disk checkpoint PASS")
    end
    -- The separate obstacle probe above checks actual weapon destruction. Here keep it intact while fighting.
    key("4");release("4")
    for wave=6,10 do
        assert(run.wave==wave and run.plan.layoutId=="blade_alley");fight(wave)
    end
    field.testAxis=nil;assert(run.screen=="reward" and run.completed==10)
    key("return");release("return");assert(run.screen=="town" and run.routeBoard.wave==10)
    print("ENDLESS: ALLEY town selection and five waves through Boss return PASS")
    enter("blade_court");testWeapons("blade_court")
    enterFromTown("blade_court")
    do
        local map=field.terrain.map
        run.wait=1000;run.announcement=nil
        local function ticks(n)
            for _=1,n do update(1/90);render(1/90) end
        end
        local function walk(x,upper)
            for _=1,2400 do
                local dx=x-p.x
                field.testAxis=math.abs(dx)>3 and (dx>0 and 1 or -1) or 0
                update(1/90)
                local want=upper and field.street.floor(field.terrain,p.x,map.deck.y) or 0
                assert(p.grounded and math.abs(p.alt-want)<.08,
                    ("court contact x %.1f height %.2f expected %.2f"):format(p.x,p.alt,want))
                if math.abs(dx)<4 and math.abs(p.vx)<1 then break end
            end
            field.testAxis=nil;assert(math.abs(p.x-x)<9,"court walk")
        end
        local function snap(name)
            field.camera=clamp(p.x-480,0,192);render(0);D.sleep(.15);audit.capture("穿廊刀院-"..name)
        end
        walk(610,false)
        key("space");release("space");ticks(135);assert(math.abs(p.alt-map.deck.y)<.02)
        snap("廊上");assert(run:saveLiving())
        local disk=assert(require("Game.endless-profile").open(run.store.dir).data.active.checkpoint)
        assert(cp.valid(disk))
        run.store.data.active.checkpoint=disk;run.resume=true;reset(2,true);ticks(3)
        assert(run.plan.layoutId==map.id and math.abs(p.alt-map.deck.y)<.02)
        key("s");release("s");ticks(125);assert(p.grounded and p.alt==0);snap("廊下")
        walk(68,false);walk(575,true);walk(1048,true)
        -- Clear the east supply crate from the street and finish crossing the right toe.
        walk(1058,true);p.dir=1;p.w=3
        for _=1,800 do
            if p.state=="idle" then key("j") end
            ticks(1);if not field.terrain.nodes[4].visible then break end
        end
        assert(not field.terrain.nodes[4].visible,"east supply crate")
        ticks(100);walk(1100,true);walk(575,true)
        snap("双坡回廊")
        local west=field.spawnEnemy("saber",58)
        local east=field.spawnEnemy("saber",1100)
        for _=1,3000 do
            update(1/90)
            if math.abs(west.x-p.x)<80 and math.abs(east.x-p.x)<80 then break end
        end
        for _,e in ipairs({west,east}) do
            assert(math.abs(e.x-p.x)<82 and math.abs(e.terrainHeight-map.deck.y)<.1,
                ("court pursuit x%.1f height%.2f"):format(e.x,e.terrainHeight))
        end
        key("s");release("s");ticks(120);assert(p.grounded and p.alt==0)
        walk(680,false);snap("避开夹击")
        for _=1,3600 do
            update(1/90)
            if west.terrainHeight<1 and east.terrainHeight<1 and math.abs(west.x-p.x)<85 and math.abs(east.x-p.x)<85 then break end
        end
        for _,e in ipairs({west,east}) do
            assert(e.terrainHeight<1 and math.abs(e.x-p.x)<85,
                ("court lower pursuit x%.1f height%.2f"):format(e.x,e.terrainHeight))
        end
        field.withdraw();run.wait=.1
        print("ENDLESS: COURT four weapons, west/east ramps, deck and passage, two pursuers, Space/S, cargo and disk checkpoint PASS")
    end
    finishStage("blade_court",4)
    enter("weapon_shops");testWeapons("weapon_shops")
    enterFromTown("weapon_shops")
    do
        local map=field.terrain.map
        local west,east,anvil,brass,lacquer,bench,lwall,rwall=table.unpack(map.pieces)
        run.wait=1000;run.announcement=nil
        local function ticks(n)
            for _=1,n do update(1/90);render(1/90) end
        end
        local function walk(x)
            for _=1,2200 do
                local dx=x-p.x
                field.testAxis=math.abs(dx)>3 and (dx>0 and 1 or -1) or 0
                update(1/90)
                if math.abs(dx)<=4 and math.abs(p.vx)<1 and p.grounded then break end
            end
            field.testAxis=nil
            assert(math.abs(p.x-x)<8,("shop walk stopped at %.1f / %.1f"):format(p.x,x))
        end
        local function land(k,height)
            key(k);release(k);ticks(140)
            assert(p.grounded and math.abs(p.alt-height)<.1,("shop %s landed %.1f expected %.1f"):format(k,p.alt,height))
        end
        local function snap(name)
            field.camera=clamp(p.x-480,0,192);render(0);D.sleep(.15);audit.capture("连环兵器铺-"..name)
        end
        local function restore()
            assert(run:saveLiving());local disk=assert(require("Game.endless-profile").open(run.store.dir).data.active.checkpoint)
            assert(cp.valid(disk));run.store.data.active.checkpoint=disk;run.resume=true;reset(2,true);ticks(4)
            assert(run.plan.layoutId==map.id)
        end
        snap("两扇隔板")
        walk(452);land("space",brass.y);land("space",west.y);walk(255);snap("西廊绕行")
        local hunter=field.spawnEnemy("saber",200)
        for _=1,2400 do
            update(1/90)
            if math.abs(hunter.x-p.x)<80 and math.abs(hunter.terrainHeight-west.y)<1 then break end
        end
        assert(math.abs(hunter.x-p.x)<80 and math.abs(hunter.terrainHeight-west.y)<1,"west loft pursuit")
        field.withdraw()
        land("s",anvil.y);land("s",0)
        field.testAxis=1;ticks(160);field.testAxis=nil
        assert(p.x<lwall.x and p.x>lwall.x-12,"intact west wall collision")
        local shooter=field.spawnEnemy("bow",lwall.x+lwall.w+83)
        shooter.dir=-1;local hp=p.hp
        enemyShot(shooter,shooter.x-8,90+57);ticks(42);field.withdraw()
        assert(field.terrain.damage["7"]==1 and p.hp==hp and field.terrain.nodes[8].visible,"first wall intercept")
        restore();assert(field.terrain.damage["7"]==1 and field.terrain.nodes[7].visible)
        local function strike(index,dir)
            key("1");release("1");p.dir=dir
            for _=1,750 do
                if p.state=="idle" then key("j") end
                ticks(1);if not field.terrain.nodes[index].visible then break end
            end
            assert(not field.terrain.nodes[index].visible and field.terrain.damage[tostring(index)]==3,"shop wall "..index)
            ticks(110)
        end
        strike(7,1);restore()
        assert(not field.terrain.nodes[7].visible and field.terrain.nodes[8].visible,"independent screens")
        assert(field.street.trace(field.terrain,200,58,960,58)==8)
        walk(674);land("space",lacquer.y);land("space",east.y);walk(848)
        land("s",bench.y);land("s",0)
        walk(rwall.x+rwall.w+15);strike(8,-1)
        restore();assert(not field.street.trace(field.terrain,60,55,1090,55),"opened ground shot")
        walk(110);walk(600);assert(p.grounded and p.alt==0)
        snap("拆板贯通")
        local bow=field.spawnEnemy("bow",840);bow.dir=-1
        local shield=run.survival.shield;hp=p.hp
        enemyShot(bow,bow.x-8,90+57)
        for _=1,120 do ticks(1);if run.survival.shield<shield or p.hp<hp then break end end
        assert(run.survival.shield<shield or p.hp<hp,"shot through the cleared shop")
        field.withdraw();run.wait=.1
        print("ENDLESS: SHOPS west/east bypasses, pursuit, two independent screens, actual shot blocked/clear, partial and broken disk saves PASS")
    end
    finishStage("weapon_shops",7,8)
    enter("weapon_shops")
    assert(field.terrain.nodes[7].visible and field.terrain.nodes[8].visible,"new stage has fresh screens")
    -- A previously locked street stays on the original collision and cargo indices.
    enter("market_lane")
    assert(not field.terrain.map.deck and field.terrain.map.pieces[2].x==793)
    field.street.hit(field.terrain,2,3)
    local old=cp.capture(run,{})
    assert(cp.valid(old))
    cp.restore(run,old,field.enterMap,field.spawnEnemy)
    assert(run.plan.layoutId=="market_lane" and not field.terrain.nodes[2].visible)
    print("ENDLESS: MARKET original layout checkpoint PASS")
    enter("tavern_end")
    local legacy=field.terrain.map.pieces[2]
    p.x,p.alt=legacy.x+legacy.w/2,legacy.y+legacy.h
    field.street.hit(field.terrain,3,3)
    local prior=cp.capture(run,{})
    assert(cp.valid(prior))
    cp.restore(run,prior,field.enterMap,field.spawnEnemy)
    assert(run.plan.layoutId=="tavern_end" and p.alt==90 and not field.terrain.nodes[3].visible)
    print("ENDLESS: TAVERN original eave and broken cargo restored PASS")
    -- Scripted gate visits can finish in a single engine frame. Let their page
    -- turn release input before the following save-and-return journey.
    while require("Game.endless-page-turn").busy() do D.sleep(0) end
    reset(2,true)
end
