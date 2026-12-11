-- Runs inside the temporary battle probe, with the normal player, damage and input handlers.
do
    local S=require("Game.endless-survival")
    local cfg=require("Game.endless-survival-config")
    local s,view=run.survival,run.survivalView
    -- Dora Vec2 stores screen coordinates as single-precision floats.
    local function near(a,b) assert(math.abs(a-b)<1e-4,("expected %g, got %g"):format(b,a)) end
    for _,v in ipairs({{100,0,100},{100,25,80},{100,50,60},{100,75,40},
        {100,100,20},{100,150,20},{100,200,20},{200,100,120},{200,200,40}}) do
        near(S.damageAfterDefense(v[1],v[2],0),v[3])
    end
    near(S.damageAfterDefense(100,150,.7),20)
    near(S.damageAfterDefense(100,0,.3),70)
    near(S.damageAfterDefense(-10,0,0),0)
    near(S.damageAfterDefense(0/0,0,0),0)
    assert(s:setLevel("defense",999));near(s.levels.defense,cfg.growth.defense.cap)
    assert(not s:setLevel("defense",math.huge))
    local enemy=raiders.spawn(root,"saber",p.x+55)
    damage(p,enemy,2);near(s.damageTaken,2)
    s.shield=1
    damage(p,enemy,2);near(s.damageTaken,3);near(s.shield,0)
    local hp=p.hp;p.state="dodge";p.t=0
    damage(p,enemy,2);near(p.hp,hp)
    p.state="idle";p.hp=50
    s:setLevel("health",2);near(p.maxhp,120);near(p.hp,60)
    s:setLevel("defense",2);s:setLevel("fortify",1);near(s:defense(),6.6)
    s:setLevel("lastStand",1);p.hp=30;near(s:defense(),9.9)
    s:setLevel("vitality",1);near(p.hp/p.maxhp,.25);near(s:defense(),11)
    s:setLevel("drain",8);s:setLevel("strength",3)
    p.w=6;near(s:baseAttack(),28)
    local before=p.hp
    damage(enemy,p,1);near(enemy.hp,69);near(p.hp-before,31*.08)
    enemy.hp=1;before=p.hp;damage(enemy,p,1);near(p.hp-before,.08)
    local profile={health=100,defense=2}
    local isolated=S.new({hp=100,maxhp=100},profile,math.random)
    near(isolated.player.maxhp,150);near(isolated:defense(),6)
    profile.health=0;near(isolated.permanent.health,5)
    print("SURVIVAL: defense table, mitigation floor, shield, dodge, growth and actual-damage drain PASS")
    -- Even a guaranteed roll must not put food on the ground after a kill.
    s.random=function() return 0 end
    foes[1]=enemy
    for id,ratio in ipairs({.25,.50,.75,.75}) do
        local meal=S.new({hp=1,maxhp=100},nil,math.random)
        assert(meal:give(id));near(meal:eat(),100*ratio)
        near(meal.shield,id==4 and 12 or 0)
        meal.cooldown=0;meal.player.hp=100;assert(meal:give(id))
        near(meal:eat(),0);near(meal.counts[id],1);near(meal.shield,id==4 and 12 or 0)
    end
    local hpBefore=p.hp
    update(1/90)
    for _=1,40 do update(1/90) end
    assert(enemy.defeatCounted and #view.drops==0 and s.total==0)
    -- Ground items already present in older saves can still be picked up.
    view:drop(1,enemy.x)
    p.x=enemy.x;update(1/90)
    assert(#view.drops==0 and s.counts[1]==1);near(p.hp,hpBefore)
    assert(s:give(2) and s:give(2))
    key("q");near(s.selected,2);key("q");near(s.selected,2);release("q")
    s:setLevel("nourishment",2)
    p.hp=p.maxhp-5
    p.state="idle";key("j");update(1/90)
    local state,elapsed=p.state,p.t
    assert(state=="light")
    key("e");near(p.hp,p.maxhp);near(s.lastMeal,5);near(s.counts[2],1)
    render(1/90);assert(view.feedback.visible and p.state==state and p.t==elapsed)
    release("e");p.hp=30;key("e");near(s.counts[2],1)
    s:tick(3);key("e");near(s.counts[2],1)
    release("e");key("e");near(p.hp,30+p.maxhp*.50*1.2);near(s.counts[2],0);release("e")
    s:tick(3);p.hp=p.maxhp;key("e");near(s.counts[1],1);release("e")
    p.hp=0;key("e");near(s.counts[1],1);release("e");p.hp=50
    key("escape");key("e");release("e");near(s.counts[1],1);key("escape")
    for i=1,cfg.foods[1].limit-1 do assert(s:give(1)) end
    assert(not s:give(1))
    for id=2,#cfg.foods do for _=1,cfg.foods[id].limit do s:give(id) end end
    near(s.total,cfg.capacity);assert(not s:give(4))
    view:drop(1,p.x);view:collect(s,1/90);assert(#view.drops==1)
    run:clearMap();assert(#view.drops==0 and s.total==cfg.capacity)
    s.random=function() return .5 end
    assert(not s:rollDrop("normal") and not s:rollDrop("elite") and s:rollDrop("boss") and s:rollDrop("special"))
    print("SURVIVAL: no kill food, legacy pickup, input repeat, cooldown, heal cap, map inventory and capacity PASS")
    -- Inspect emitted draw commands; the display reads each live sprite and actual HP each frame.
    local ink=view.bars
    local calls={}
    view.bars={clear=function() calls={} end,drawSegment=function(_,a,b,width,color)
        calls[#calls+1]={a=a,b=b,width=width,color=color}
    end}
    local second=raiders.spawn(root,"bow",400)
    second.elite=true
    enemy.hp=75;enemy.x=300;enemy.leapHeight=40;enemy.dir=-1
    raiders.draw(enemy);raiders.draw(second)
    s.flash=0
    local boss={hp=200,boss=true}
    assert(view:render(s,{enemy,second,boss},200,600,0,540,nil)==boss)
    assert(#calls==4);near(calls[2].b.x-calls[2].a.x,2*enemy.sprite.width*.12*.75)
    near(calls[2].a.y,enemy.sprite.y+enemy.sprite.height*.65)
    local green=calls[2].color:toARGB()
    enemy.hp=40;enemy.leapHeight=0;raiders.draw(enemy)
    view:render(s,{enemy,second},200,600,0,540,nil)
    assert(calls[2].color:toARGB()~=green and calls[2].a.y<220)
    local orange=calls[2].color:toARGB()
    enemy.hp=10;view:render(s,{enemy},200,600,0,540,nil)
    assert(calls[2].color:toARGB()~=orange)
    enemy.hp=0;view:render(s,{enemy,second},0,200,0,540,nil);assert(#calls==0)
    run:clearMap();assert(#calls==0)
    view.bars=ink;raiders.clear({second})
    reset(2,true)
    assert(run.survival.total==0 and run.survival.damageTaken==0 and run.survival:defense()==cfg.defense)
    print("SURVIVAL: simultaneous bars, health widths, colors, leap, culling, boss and reset PASS")
end
