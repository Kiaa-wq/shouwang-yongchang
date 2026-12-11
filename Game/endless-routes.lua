local maps=require("Game.endless-waves").maps
local R={}
R.themes={"qing_shi","dao_shi"}
R.names={qing_shi="青石长街",dao_shi="狭巷刀市"}
-- A formal layout enters the pool only after its map and playtest are ready.
R.layouts={
    street_battle={theme="qing_shi",name="长街会战"},
    market_lane={theme="qing_shi",name="闹市货巷"}, -- Previous boards keep their original terrain and cargo positions.
    market_lane_v2={theme="qing_shi",name="闹市货巷"},
    tavern_end={theme="qing_shi",name="酒楼街尾"}, -- existing locked boards
    tavern_end_v2={theme="qing_shi",name="酒楼街尾"},
    blade_alley={theme="dao_shi",name="一线刀巷"},
    blade_court={theme="dao_shi",name="四方刀院"},
    weapon_shops={theme="dao_shi",name="连环兵器铺"},
    village_road={theme="qing_shi",name=maps[1].name,map=maps[1],legacy=true,tested=true},
    east_gate={theme="dao_shi",name=maps[2].name,map=maps[2],legacy=true,tested=true},
}
R.layouts.village_road.preview="Game/assets/images/scenes/stage-2.png"
R.layouts.east_gate.preview="Game/assets/images/scenes/stage-3.png"
R.layouts.village_road.terrain="宽阔村道"
R.layouts.east_gate.terrain="东门街道"
for id,map in pairs(require("Game.endless-street").maps) do
    local l=R.layouts[id]
    l.map,l.preview,l.terrain,l.tested=map,map.preview,map.terrain,true
end
local pool={qing_shi={"street_battle","market_lane_v2","tavern_end_v2"},dao_shi={"blade_alley","blade_court","weapon_shops"}}
local fallback={qing_shi="village_road",dao_shi="east_gate"}
-- Populate testedLayouts by layout ID after testing the specific variant on that layout.
R.risks={
    fire_street={theme="qing_shi",name="烈火长街",coins=1.35,xp=1.20,testedLayouts={}},
    blood_market={theme="dao_shi",name="血刃刀市",coins=1.35,xp=1.20,testedLayouts={}},
}
local function ready(id)
    local l=R.layouts[id]
    return l and l.tested and l.map
end
function R.create(wave,runId,legacyChoice)
    local board={wave=wave,offers={}}
    local seed=(wave*7919+runId*271)%2147483646+1
    local function pick(list)
        seed=seed*48271%2147483647
        return list[1+seed%#list]
    end
    local risky={}
    for i,theme in ipairs(R.themes) do
        local available={}
        local risk=i==1 and "fire_street" or "blood_market"
        local variants={}
        for _,id in ipairs(pool[theme]) do
            if ready(id) then
                available[#available+1]=id
                if R.risks[risk].testedLayouts[id] then variants[#variants+1]={layout=id,risk=risk} end
            end
        end
        local id=#available>0 and pick(available) or fallback[theme]
        board.offers[i]={layout=id}
        if #variants>0 then risky[#risky+1]=pick(variants) end
        if theme==legacyChoice then board.selected=i end
    end
    if #risky>0 then board.offers[3]=pick(risky) end
    return board
end
function R.current(board)
    local index=board.selected or board.wave//5%2+1
    local offer=board.offers[index]
    return R.layouts[offer.layout],offer
end
function R.valid(b,wave,inTown)
    if type(b)~="table" or type(b.wave)~="number" or b.wave<5 or b.wave%5~=0
        or type(b.offers)~="table" or (b.selected~=nil and (b.selected~=1 and b.selected~=2 and b.selected~=3 or not b.offers[b.selected])) then return false end
    if inTown then
        if b.wave~=wave or b.locked~=nil then return false end
    elseif b.locked~=true or wave<=b.wave or wave>b.wave+5 then return false end
    for i=1,3 do
        local o=b.offers[i]
        if i<=2 or o~=nil then
            if type(o)~="table" or not ready(o.layout) then return false end
            local l=R.layouts[o.layout]
            if i<=2 then
                if l.theme~=R.themes[i] or o.risk~=nil then return false end
            else
                local r=R.risks[o.risk]
                if not r or l.legacy or r.theme~=l.theme or not r.testedLayouts[o.layout] then return false end
            end
        end
    end
    if b.damage~=nil then
        local map=R.current(b).map
        if type(b.damage)~="table" or not b.locked or not map.pieces then return false end
        for k,hits in pairs(b.damage) do
            local i=tonumber(k)
            local p=i and map.pieces[i]
            if not p or tostring(i)~=k or p.kind~="cargo" or type(hits)~="number" or hits%1~=0 or hits<0 or hits>3 then return false end
        end
    end
    for i in pairs(b.offers) do if i~=1 and i~=2 and i~=3 then return false end end
    return true
end
function R.apply(plan,board,wave)
    if board and board.locked and wave>board.wave and wave<=board.wave+5 then
        local l,o=R.current(board)
        plan.map,plan.layoutId,plan.riskId=l.map,o.layout,o.risk
    end
end
-- Carry sub-unit rewards across kills and saves without multiplying other income.
function R.bonus(wallet,key,base,multiplier)
    if not multiplier then return 0 end
    local cents=base*math.floor((multiplier-1)*100+.5)+(wallet[key] or 0)
    wallet[key]=cents%100
    return cents//100
end
return R
