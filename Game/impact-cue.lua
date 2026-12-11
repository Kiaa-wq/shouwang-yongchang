return function(attacker,result)
    local w=attacker.w
    local cue,frames=({[0]="fist-hit-real"})[w] or "thud",3
    if attacker.projectile then
        if w==1 then cue,frames="bow-hit-real",1
        elseif w==6 then cue,frames="gun-hit-real",3 end
    elseif w==3 then
        local move=attacker.move or {}
        cue="spear-hit-real"
        frames=(move.counter or move.lunge or move.turnStab or attacker.combo==3) and 3 or 2
    elseif w==4 then
        cue="dao-hit-real"
        frames=(attacker.state=="special" or (attacker.move and attacker.move.air)) and 5 or 4
    end
    if result=="break" then return cue,math.max(5,frames+1) end
    return cue,frames
end
