local meals=require("Game.market-goods").stores.inn.items
return {
    health=require("Game.combat-balance").health, defense=2, attackBonus=0,
    lowHealth=.35, drainPerSecond=.05,
    -- Levels add within a source. Each source has its own cap; percentages apply after flat gains.
    growth={
        health={hp=.10,cap=20}, defense={armor=2,cap=40}, fortify={armorPercent=.10,cap=10},
        nourishment={food=.10,cap=10}, lastStand={lowArmor=3,cap=10},
        drain={steal=.01,cap=8}, vitality={hp=.05,armor=1,cap=10},
        resistance={reduction=.05,cap=14}, strength={attack=1,cap=20},
    },
    permanentCaps={health=5,defense=5},
    foods={
        {name=meals[1].name,icon=1,heal=.25,limit=6,weight=55},
        {name=meals[2].name,icon=2,heal=.50,limit=5,weight=30},
        {name=meals[3].name,icon=3,heal=.75,limit=3,weight=13},
        {name="金汤焖饭",icon=3,tint=0xffce60,heal=.75,shield=12,limit=2,weight=2},
    },
    dropChance={boss=1,special=1},
    capacity=12,cooldown=2,maxDrops=24,dropLifetime=35,pickupRadius=36,
}
