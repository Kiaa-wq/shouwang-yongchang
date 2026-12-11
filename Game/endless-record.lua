local R={}
R.weapons={[1]="弓",[3]="长枪",[4]="双手刀",[6]="火铳"}
function R.new() return {elapsed=0,bosses=0,damage={},fire=0,food=0,lastHit="—"} end
function R.hit(stats,weapon,amount)
    local name=R.weapons[weapon] or "空手"
    stats.damage[name]=(stats.damage[name] or 0)+math.max(0,amount)
end
function R.details(row)
    local damage=row.damage or {}
    local parts={}
    for _,id in ipairs({3,4,1,6}) do
        local name=R.weapons[id]
        parts[#parts+1]=name.." "..math.floor(damage[name] or 0)
    end
    return table.concat({
        ("存活 %d:%02d　等级 %d　击败 %d　首领 %d"):format((row.seconds or 0)//60,(row.seconds or 0)%60,row.level or 1,row.kills or 0,row.bosses or 0),
        table.concat(parts,"　").."　火伤 "..math.floor(row.fire or 0),
        ("承伤 %d　恢复 %d　食物恢复 %d　深渊结晶 +%d"):format(math.floor(row.taken or 0),math.floor(row.healed or 0),math.floor(row.food or 0),row.earned or 0),
        row.coins and ("铜钱 %d 文　击杀 %d　阶段加成 %d　卡牌 %d　挑战 %d　悬赏 %d"):format(row.coins,row.coinBase or 0,row.coinStage or 0,row.coinCards or 0,row.coinChallenge or 0,row.coinBounty or 0) or nil,
    },string.char(10))
end
function R.build(g)
    local names={}
    local counts={}
    for _,name in ipairs(g.history) do
        if not counts[name] then names[#names+1]=name end
        counts[name]=(counts[name] or 0)+1
    end
    for i,name in ipairs(names) do names[i]=name.."×"..counts[name] end
    return names
end
return R
