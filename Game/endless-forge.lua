local balance=require("Game.combat-balance")
local economy=require("Game.endless-economy")
local F={}
F.weaponKey={[3]="spear",[4]="blade",[1]="bow",[6]="gun"}
F.items={"weapon","armor"}
F.names={weapon="四兵合锻",spear="长枪",blade="双手刀",bow="弓",gun="火铳",armor="防具"}
F.armor={
    light={name="轻云衣",scale=.8,speed=1.08,tip="移速 +8%"},
    medium={name="百炼甲",scale=1,hp=.10,tip="最大气血 +10%"},
    heavy={name="玄铁甲",scale=1.25,speed=.95,push=.75,tip="移速 −5%　击退 −25%"},
}
function F.new()
    return {weapon=0,armor=0}
end
function F.cap(completed) return (completed//5)*3 end
function F.valid(f,completed)
    if type(f)~="table" or f.worn~=nil and not F.armor[f.worn] then return false end
    local keys=f.weapon~=nil and F.items or {"spear","blade","bow","gun","armor"}
    for _,k in ipairs(keys) do
        local n=f[k]
        if type(n)~="number" or n<0 or n%1~=0 or n>F.cap(completed) then return false end
    end
    return true
end
function F.restore(f)
    if not f then return F.new() end
    return {weapon=f.weapon or math.max(f.spear,f.blade,f.bow,f.gun),armor=f.armor,worn=f.worn}
end
-- Keep the checkpoint readable by the previous release. Runtime has one weapon rank.
function F.snapshot(f)
    local stored={armor=f.armor,worn=f.worn}
    for _,key in pairs(F.weaponKey) do stored[key]=f.weapon end
    return stored
end
function F.attackBonus(f,w,boss,level)
    local k=F.weaponKey[w]
    if not k then return 0 end
    return balance.againstRaider(w,boss,1,0)*.10*(level or f.weapon)
end
function F.defense(level,worn)
    return worn and (5+2*level)*F.armor[worn].scale or 0
end
function F.price(k,n)
    if k=="armor" then return 50+15*n end
    return 40+12*n
end
local function atSmith(run)
    return run.screen=="town" and run.town and run.town.page==1 and not run.leaving
        and run.wave==run.completed and run.completed>=5 and run.survival.player.hp>0
end
function F.equip(run,id)
    if not atSmith(run) or not F.armor[id] then return false end
    run.survival.forge.worn=id
    run.survival:rebuild()
    return true
end
function F.quote(run,k)
    if not atSmith(run) or (k~="weapon" and k~="armor") then return end
    local s=run.survival
    return {town=run.town,item=k,level=s.forge[k],serial=s.wallet.invoices+1}
end
function F.buy(run,q)
    if not q or not atSmith(run) or run.town~=q.town or (q.item~="weapon" and q.item~="armor") then return false end
    local s,k=run.survival,q.item
    local n=s.forge[k]
    if n~=q.level or n>=F.cap(run.completed) or k=="armor" and not s.forge.worn then return false end
    if not economy.spend(s,q.serial,F.price(k,n)) then return false end
    s.forge[k]=n+1
    s:rebuild()
    return true
end
return F
