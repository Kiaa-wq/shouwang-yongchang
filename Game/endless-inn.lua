local cfg=require("Game.endless-survival-config")
local economy=require("Game.endless-economy")
local meals=require("Game.market-goods").stores.inn.items
local Inn={prices={meals[1].price,meals[2].price,meals[3].price,40},stock={4,3,2,1},percentPerCoin=5}
function Inn.valid(stock,completed)
    if type(stock)~="table" or type(stock.wave)~="number" or stock.wave%5~=0 or stock.wave<5
        or stock.wave>completed or type(stock.remaining)~="table" then return false end
    for i,limit in ipairs(Inn.stock) do
        local n=stock.remaining[i]
        if type(n)~="number" or n%1~=0 or n<0 or n>limit then return false end
    end
    return true
end
local function open(run)
    return run.screen=="town" and run.town and run.town.page==3 and not run.leaving
        and run.completed==run.wave and run.wave>=5 and run.survival.player.hp>0
end
function Inn.stockFor(run)
    if not open(run) then return end
    local s=run.survival
    if not s.inn or s.inn.wave~=run.completed then
        s.inn={wave=run.completed,remaining={table.unpack(Inn.stock)}}
    end
    return s.inn.remaining
end
function Inn.fee(p)
    if p.hp>=p.maxhp then return 0 end
    local units=(p.maxhp-p.hp)*100/(p.maxhp*Inn.percentPerCoin)
    -- Ignore floating-point noise when proportional HP changes land on a bracket boundary.
    return math.max(1,math.ceil(units-1e-12))
end
function Inn.quote(run,id)
    local stock=Inn.stockFor(run)
    if not stock then return nil,"当前无法交易" end
    local s=run.survival
    local price
    if id=="heal" then
        price=Inn.fee(s.player)
        if price==0 then return nil,"气血已满" end
    else
        local f=cfg.foods[id]
        if not f then return nil,"无此商品" end
        if stock[id]==0 then return nil,"本次售罄" end
        if s.counts[id]>=f.limit or s.total>=cfg.capacity then return nil,"食物栏已满" end
        price=Inn.prices[id]
    end
    if s.wallet.balance<price then return nil,"铜钱不足" end
    return {id=id,price=price,town=run.town,serial=s.wallet.invoices+1}
end
function Inn.buy(run,order)
    if not order or order.town~=run.town then return false end
    local nextOrder=Inn.quote(run,order.id)
    if not nextOrder or nextOrder.serial~=order.serial or nextOrder.price~=order.price then return false end
    local s=run.survival
    if not economy.spend(s,order.serial,order.price) then return false end
    if order.id=="heal" then
        -- Spending recalculates wealth bonuses first, preserving the injured HP ratio.
        s:heal(s.player.maxhp-s.player.hp)
    else
        s:give(order.id)
        s.inn.remaining[order.id]=s.inn.remaining[order.id]-1
    end
    return true
end
return Inn
