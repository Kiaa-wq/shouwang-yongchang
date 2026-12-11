local M={}
M.materials={{key="iron",name="铁料",price=6,note="锻刀、制枪所用的熟铁。",mark="铁"},
    {key="wood",name="木料",price=4,note="纹理顺直，可作枪柄或弓身。",mark="木"},
    {key="thread",name="麻线",price=3,note="搓紧的麻线，可缠柄、制弦。",mark="线"}}
M.stores={
    forge={title="炉前兵谱",subtitle="铁匠铺　陈师傅",verb="委托锻造",accent=0xc47749,ink=0x312724,items={
        {name="双手砍刀",weapon=4,cost={2,0,0},mark="刀",art="great-dao",note="近身挥砍，可接冲锋重斩。"},
        {name="长枪",weapon=3,cost={1,2,0},mark="枪",art="fort-spear",note="长柄平刺，可接突进刺。"},
        {name="猎弓",weapon=1,cost={0,2,2},mark="弓",art="bow",note="拉开身位，以快射迎敌。"},
        {name="火铳",weapon=6,cost={3,2,0},mark="铳",art="handgonne",note="远处铳击，可在空中射击。"}}},
    inn={title="临海食单",subtitle="酒楼　掌柜",verb="买下打包",accent=0xb55840,ink=0x382625,items={
        {name="葱香炊饼",price=10,hp=25,atk=0,mark="饼",note="食用后恢复 25 点气血。"},
        {name="黄鱼羹",price=18,hp=50,atk=0,mark="羹",note="食用后恢复 50 点气血。"},
        {name="酱肉焖饭",price=25,hp=75,atk=0,mark="饭",note="食用后恢复 75 点气血。"}}},
    supplies={title="百货账簿",subtitle="杂货铺　店小二",verb="买入一份",accent=0x508478,ink=0x203432,items=M.materials}}
local slotOf={[3]="melee",[4]="melee",[1]="ranged",[6]="ranged"}
function M.attackBonus(bag)
    if not bag or not bag.upgrades then return 0 end
    local bonus=0
    for weapon in pairs(slotOf) do
        bonus=bonus+(bag.upgrades[weapon] or 0)
    end
    return bonus
end
local function equip(b,id)
    b[slotOf[id]]=id
    b.equipped=id
end
M.prices={[4]=30,[3]=24,[1]=28,[6]=45}
function M.directPrice(base)
    return math.ceil(base*6/5)
end
M.directUpgradePrice=M.directPrice(10+M.materials[1].price)
function M.buyWeapon(b,index)
    local item=M.stores.forge.items[index]
    if b.owned[item.weapon] then return "已拥有这件兵器" end
    local price=M.directPrice(M.prices[item.weapon])
    if b.coins<price then return "银钱不足，还差 "..(price-b.coins).." 文" end
    b.coins=b.coins-price;b.owned[item.weapon]=true;equip(b,item.weapon)
    return "已买下并佩带"..item.name
end
function M.ensure(s)
    local b=s.market or {};s.market=b
    if b.coins==nil then b.coins=45 end
    for _,m in ipairs(M.materials) do b[m.key]=b[m.key] or 0 end
    b.upgrades=b.upgrades or {}
    b.owned=b.owned or {};b.rewarded=b.rewarded or {}
    b.owned[5]=nil
    if b.equipped==5 then b.equipped=nil end
    if b.blade then b.owned[4]=true;b.equipped=b.equipped or 4;b.blade=nil end
    b.owned[3]=true
    if not b.melee then
        b.melee=b.owned[4] and 4 or 3
        b.ranged=b.owned[6] and 6 or b.owned[1] and 1 or nil
        if slotOf[b.equipped] and b.owned[b.equipped] then equip(b,b.equipped) end
    end
    b.equipped=b.equipped or b.melee
    if not b.food then
        b.food={}
        for i=1,b.meals or 0 do b.food[i]=1 end
        b.meals=nil
    end
    return b
end
function M.upgrade(b,index,direct)
    local item=M.stores.forge.items[index]
    if not b.owned[item.weapon] then return "请先锻造这件兵器" end
    local price=direct and M.directUpgradePrice or 10
    if b.coins<price then return "银钱不足，还差 "..(price-b.coins).." 文" end
    if not direct then
        if b.iron<1 then return "升级需铁料 1 份、银钱 10 文" end
        b.iron=b.iron-1
    end
    b.coins=b.coins-price
    b.upgrades[item.weapon]=(b.upgrades[item.weapon] or 0)+1
    return item.name.."已升级，全攻击加成 +"..M.attackBonus(b)
end
function M.trade(b,kind,i)
    local item=M.stores[kind].items[i]
    if kind=="forge" then
        if b.owned[item.weapon] then
            equip(b,item.weapon)
            return "已佩带"..item.name
        end
        local fee=math.ceil(M.prices[item.weapon]/2)
        if b.coins<fee then return "锻造工钱不足，还差 "..(fee-b.coins).." 文" end
        for j,m in ipairs(M.materials) do
            if b[m.key]<item.cost[j] then return m.name.."不足，还差 "..(item.cost[j]-b[m.key]).." 份" end
        end
        b.coins=b.coins-fee
        for j,m in ipairs(M.materials) do b[m.key]=b[m.key]-item.cost[j] end
        b.owned[item.weapon]=true;equip(b,item.weapon)
        return "已锻成并佩带"..item.name
    end
    if b.coins<item.price then return "银钱不足，还差 "..(item.price-b.coins).." 文" end
    b.coins=b.coins-item.price
    if kind=="inn" then table.insert(b.food,i);return item.name.."已打包，排在第 "..#b.food.." 份" end
    b[item.key]=b[item.key]+1
    return item.name.."已入袋，现有 "..b[item.key].." 份"
end
function M.consume(b)
    local i=b and table.remove(b.food,1)
    local meal=i and M.stores.inn.items[i]
    return meal and meal.hp or 0,meal and meal.atk or 0
end
return M
