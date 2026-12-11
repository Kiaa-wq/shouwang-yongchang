local Growth=require("Game.endless-growth")
local W={}
W.fallbackAttack=3
W.order={3,4,1,6}
W.rules={
    [1]={id="bowcraft",name="引弦",evolution="双星连矢",desc="弓伤 +3",requires="haste"},
    [6]={id="powder",name="精装火药",evolution="开花铳",desc="铳伤 +3",requires="fire"},
    [3]={id="spearcraft",name="凝锋",evolution="贯阵龙芒",desc="长枪伤害 +3",requires="strength"},
    [4]={id="bladecraft",name="淬刃",evolution="横斩破阵",desc="刀伤 +3",requires="defense"},
}
for _,weapon in ipairs(W.order) do
    local r=W.rules[weapon]
    Growth.register({id=r.id,name=r.name,text=r.desc,rarity=2,cap=4,weapon=weapon})
end
function W.reward(g)
    local current=g.s.player.w
    local function eligible(w)
        local r=W.rules[w]
        if not r or g.evolved[w] then return false end
        local rank=g:rank(r.id)
        return rank>=2 or rank>=1 and g:rank(r.requires)>0
    end
    if eligible(current) then return current end
    for _,w in ipairs(W.order) do if eligible(w) then return w end end
end
-- Only original confirmed hits enter here. Secondary strikes cannot call this function again.
function W.follow(weapon,source,v,foes,apply)
    if weapon==1 then return end
    local hits=0
    for _,other in ipairs(foes) do
        local dx=(other.x-v.x)*(source.dir or 1)
        local inRange=weapon==6 and math.abs(dx)<=100 or weapon==4 and math.abs(dx)<=82
            or weapon==3 and dx>=0 and dx<=(source.move and source.move.iceDragon and 220 or 155)
        if other~=v and other.hp>0 and inRange and math.abs((other.leapHeight or 0)-(v.leapHeight or 0))<70 then
            apply(other,weapon==6 and 16 or weapon==3 and 14 or 12)
            hits=hits+1
            if hits==2 then break end
        end
    end
end
return W
