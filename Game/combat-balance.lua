local B={health=100}
local goods=require("Game.market-goods")
function B.playerBonus(player,attacker,bag,food)
    if attacker~=player and not (attacker.projectile and not attacker.enemyShot) then return 0 end
    return goods.attackBonus(bag)+(food or 0)
end
local enemyWeaponDamage={[1]=13,[3]=9,[4]=10,[6]=25}
function B.againstPlayer(attacker,impact)
    if attacker.boss then return 13 end
    if attacker.raider or attacker.enemyShot then return assert(enemyWeaponDamage[attacker.w]) end
    return impact
end
local playerWeaponDamage={[1]=16,[3]=12.5,[4]=17,[6]=28}
function B.againstRaider(weapon,boss,impact,bonus)
    local base=playerWeaponDamage[weapon]
    if not base then return 17+math.min(3,math.max(0,impact-1))+(bonus or 0) end
    return base*(boss and .5 or 1)+(bonus or 0)
end
return B
