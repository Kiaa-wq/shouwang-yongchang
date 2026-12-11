local Routes=require("Game.endless-routes")
local E={}
E.limit=999999999
E.ranges={saber={2,4},bow={3,6},gun={3,6},elite={15,30},boss={60,100}}
E.stagePercent=10
E.mutationBonus=8
E.flawless={normal=10,elite=20,boss=50}
local bountyCard={id="bountyBonus",name="重赏之下",rarity=3,cap=1,bounty=25,art="Game/assets/images/story/warehouse-ledger.png"}
E.cards={
    bountyCard,
    {id="prosper",name="招财进宝",rarity=1,cap=5,income=10},
    {id="trader",name="生财有道",rarity=2,cap=3,income=20},
    {id="windfall",name="横财",rarity=2,cap=3,double=10},
    {id="richBlade",name="财大气粗",rarity=3,cap=2,unit=50,steps=20,attack=2},
    {id="goldBell",name="金钟护体",rarity=3,cap=2,unit=100,steps=20,armor=1},
    {id="longevity",name="富贵长生",rarity=3,cap=2,unit=100,steps=20,health=5},
    {id="magnate",name="富甲天下",rarity=5,cap=1,unit=100,steps=20,attack=3,armor=1,health=5},
}
for _,c in ipairs(E.cards) do
    c.economy=true
    if c.unit then
        c.text=("每%d文 · 最多%d档"):format(c.unit,c.steps)
        local parts={}
        if c.attack then parts[#parts+1]="攻+"..c.attack.."%" end
        if c.armor then parts[#parts+1]="防+"..c.armor end
        if c.health then parts[#parts+1]="血+"..c.health end
        c.value=table.concat(parts," ")
    elseif c.bounty then c.text="悬赏铜钱奖励";c.value="+"..c.bounty.."%"
    else
        c.text=c.double and "击杀铜钱翻倍概率" or "击杀铜钱收益"
        c.value="+"..(c.double or c.income).."%"
    end
end
local function integer(n)
    return type(n)=="number" and n>=0 and n<=E.limit and n%1==0
end
function E.new(seed)
    return {balance=0,spent=0,invoices=0,base=0,stage=0,cards=0,challenge=0,
        seed=seed%2147483646+1,remainder=0,lastWave=0}
end
function E.valid(w)
    if type(w)~="table" or w.bounty~=nil and not integer(w.bounty) then return false end
    for _,k in ipairs({"balance","spent","invoices","base","stage","cards","challenge","lastWave","remainder"}) do
        if not integer(w[k]) then return false end
    end
    for _,key in ipairs({"riskCoinCarry","riskXpCarry"}) do
        if w[key]~=nil and (not integer(w[key]) or w[key]>=100) then return false end
    end
    return type(w.seed)=="number" and w.seed%1==0 and w.seed>0 and w.seed<2147483647 and w.remainder<100
end
local function roll(w)
    w.seed=w.seed*48271%2147483647
    return w.seed/2147483647
end
function E.bonuses(levels,balance)
    local attack,armor,hp,income,double=0,0,0,0,0
    for _,c in ipairs(E.cards) do
        local n=math.min(c.cap,levels[c.id] or 0)
        income=income+n*(c.income or 0)
        double=double+n*(c.double or 0)
        if c.unit then
            local stacks=n*math.min(c.steps,balance//c.unit)
            attack=attack+stacks*(c.attack or 0)
            armor=armor+stacks*(c.armor or 0)
            hp=hp+stacks*(c.health or 0)
        end
    end
    return attack/100,armor,hp,income,double
end
local function credit(w,key,amount)
    local paid=math.min(amount,E.limit-w.balance)
    w.balance=w.balance+paid
    w[key]=math.min(E.limit,w[key]+paid)
end
function E.bountyValue(s,amount)
    local rank=math.min(bountyCard.cap,s.levels[bountyCard.id] or 0)
    return math.floor(amount*(100+bountyCard.bounty*rank)/100+.5)
end
function E.awardBounty(s,amount)
    local w=s.wallet
    local before=w.balance
    w.bounty=w.bounty or 0
    credit(w,"bounty",E.bountyValue(s,amount))
    s:rebuild()
    return w.balance-before
end
function E.kill(s,foe,stage,wave,risk)
    local range=E.ranges[foe.elite and "elite" or foe.kind]
    if not range or not wave or foe.waveSpawn~=wave or foe.coinPaid or foe.hp>0 then return 0 end
    foe.coinPaid=true
    local w=s.wallet
    local before=w.balance
    local base=range[1]+math.floor(roll(w)*(range[2]-range[1]+1))
    local riskCoins=Routes.bonus(w,"riskCoinCarry",base,risk and risk.coins)
    if foe.endlessBoss then base=base+E.mutationBonus*#foe.endlessBoss.names end
    local stageBonus=math.floor(base*math.min(stage-1,100)*E.stagePercent/100+.5)
    local _,_,_,income,double=E.bonuses(s.levels,before)
    local cents=(base+stageBonus)*(100+income)
    if double>0 and roll(w)*100<double then cents=cents*2 end
    cents=cents+w.remainder
    w.remainder=cents%100
    credit(w,"base",base+riskCoins)
    credit(w,"stage",stageBonus)
    credit(w,"cards",cents//100-base-stageBonus)
    s:rebuild()
    return w.balance-before
end
function E.complete(s,wave,kind,startDamage)
    local w=s.wallet
    if wave<=w.lastWave then return 0 end
    w.lastWave=wave
    local before=w.balance
    if s.damageTaken==startDamage then credit(w,"challenge",E.flawless[kind] or 0) end
    if w.balance~=before then s:rebuild() end
    return w.balance-before
end
-- Call only after validating the purchase. Serial numbers are local to the current run.
function E.spend(s,serial,price,discount)
    local w=s.wallet
    discount=discount or 0
    if not integer(serial) or serial~=w.invoices+1 or not integer(price) or price==0
        or not integer(discount) or discount>=100 then return false end
    local cost=math.ceil(price*(100-discount)/100)
    if cost>w.balance or s.player.hp<=0 then return false end
    w.balance=w.balance-cost
    w.invoices=serial
    w.spent=math.min(E.limit,w.spent+cost)
    s:rebuild()
    return true
end
return E
