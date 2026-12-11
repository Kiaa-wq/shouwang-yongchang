local P={duration=3}
function P.hit(p,impact)
    if p.hp<=0 then p.armorLeft=nil;p.poise=0;return false end
    if p.armorLeft then return true end
    p.poise=(p.poise or 0)+impact*16
    if p.poise<100 then return false end
    p.poise=0
    p.armorLeft=P.duration
    p.hitSpeed=0
    return true
end
function P.tick(p,dt)
    if p.armorLeft then
        p.armorLeft=p.armorLeft-dt
        if p.armorLeft<=0 then p.armorLeft=nil end
    else p.poise=math.max(0,(p.poise or 0)-dt*6) end
end
return P
