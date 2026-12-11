local stamina={}
stamina.max=100
stamina.cost=25

function stamina.gain(p,points)
    p.stamina=math.min(stamina.max,(p.stamina or stamina.max)+points)
end

function stamina.spend(p)
    local available=p.stamina or stamina.max
    if available<stamina.cost then return false end
    p.stamina=available-stamina.cost
    return true
end

function stamina.tick(p,dt)
    if p.hp<=0 or (p.stamina or stamina.max)>=stamina.max then
        p.staminaClock=0
        return
    end
    local elapsed=(p.staminaClock or 0)+dt
    local points=math.floor(elapsed)
    p.staminaClock=elapsed-points
    if points>0 then stamina.gain(p,points) end
end

return stamina
