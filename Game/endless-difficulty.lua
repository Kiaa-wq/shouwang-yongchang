local Waves=require("Game.endless-waves")
local M={}
local traits={
    {"frost","极寒","element"},{"flame","烈焰","element"},{"storm","雷霆","element"},
    {"rage","狂暴","stance"},{"armor","重装","stance"},{"regen","再生","body"},
    {"summon","召唤","company"},{"double","分身","company"},
    {"quake","震荡","pattern"},{"volley","弹幕","pattern"},
}
function M.scales(w)
    local n,k=math.min(w-1,49),math.max(w-50,0)
    return 1+.055*n+.0018*n*n+.23*k,1+.025*n+.00035*n*n+.06*k,1+.35*(1-math.exp(-(w-1)/25))
end
function M.threat(w)
    return w<=10 and "普通" or w<=20 and "危险" or w<=30 and "灾厄" or w<=50 and "噩梦" or "深渊"
end
function M.spawn(enemy,w,random)
    local hp,attack,speed=M.scales(w)
    enemy.endlessAttack,enemy.endlessSpeed=attack,speed
    if enemy.boss then
        local b={phase=1,wait=3,flags={},names={},casts=0}
        enemy.endlessBoss=b
        local candidates={table.unpack(traits)}
        for _=1,math.min(3,math.max(0,math.floor(w/5)-3)) do
            local trait=candidates[1+math.floor(random()*#candidates)]
            b.flags[trait[1]]=true;b.names[#b.names+1]=trait[2]
            for i=#candidates,1,-1 do if candidates[i][3]==trait[3] then table.remove(candidates,i) end end
        end
        if b.flags.armor then hp=hp*1.20 end
    end
    enemy.maxhp=math.max(1,math.floor(enemy.maxhp*hp+.5));enemy.hp=enemy.maxhp
end
function M.tick(a,p,dt,w,map,alive,spawn,hit)
    local b=a.endlessBoss
    local ratio=a.hp/a.maxhp
    b.phase=math.max(b.phase,(w>=15 and ratio<=.30) and 3 or (w>=10 and ratio<=.70) and 2 or 1)
    if b.flags.regen then a.hp=math.min(a.maxhp,a.hp+dt*a.maxhp*.003) end
    if b.phase==1 and #b.names==0 then return end
    b.wait=b.wait-dt
    if b.wait>0 then return end
    if b.mark then
        local mark=b.mark
        b.mark=nil
        if mark.add then
            if alive<Waves.maxAlive and math.abs(p.x-mark.x)>=Waves.safeDistance then spawn(mark.add,mark.x) end
        elseif math.abs(p.x-mark.x)<=mark.radius and (p.alt or 0)<mark.height+(mark.base or 0) then
            local hp=p.hp
            hit(p,a,2)
            if b.flags.frost and p.hp<hp then p.endlessChill=1.5 end
        end
        b.wait=math.max(2.4,6-b.phase-(b.flags.rage and .6 or 0))
        return
    end
    b.casts=b.casts+1
    local summon=(b.flags.summon or b.flags.double) and b.casts%2==1 and alive<Waves.maxAlive
    local x=summon and Waves.position(map,p.x,1,false) or p.x
    b.mark={x=x,radius=summon and 26 or b.flags.quake and 95 or b.flags.flame and 82 or b.phase==3 and 70 or 50,
        height=b.flags.storm and 190 or b.flags.volley and 130 or 65,
        add=summon and (b.flags.double and "elite" or "bow") or nil,
        color=b.flags.frost and 0xffa3edff or b.flags.storm and 0xffd2a4ff or 0xffff9150}
    if map.road then b.mark.base=require("Game.endless-street").ground(map,x) end
    b.wait=b.flags.frost and 1.45 or b.flags.volley and .85 or 1.1
end
function M.draw(ink,boss)
    ink:clear()
    local mark=boss and boss.hp>0 and boss.endlessBoss and boss.endlessBoss.mark
    if not mark then return end
    local v,c=Dora.Vec2,Dora.Color(mark.color)
    local y=92+(mark.base or 0)
    ink:drawSegment(v(mark.x-mark.radius,y),v(mark.x+mark.radius,y),3,c)
    for _,side in ipairs({-1,1}) do
        local x=mark.x+side*mark.radius
        ink:drawSegment(v(x,y),v(x-side*7,y+10),2,c)
    end
end
return M
