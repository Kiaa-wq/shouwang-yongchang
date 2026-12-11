local S={dodgeSpeed=630}
local dirs={a=-1,left=-1,d=1,right=1}
function S.press(p,key)
    local dir=dirs[key]
    if not dir then return end
    p.held=p.held or {}
    if p.held[key] then return end
    p.held[key]=true
    p.runAttackSpent=nil
    if p.grounded and p.state=="idle" then p.runDir=dir end
end
function S.release(p,key)
    if p.held then p.held[key]=nil end
    if dirs[key] and dirs[key]==p.runDir then p.runDir=nil end
end

local function melee(p)
    return p.w == 0 or p.w == 3 or p.w == 4
end

function S.launch(p)
    p.airRun = p.runDir ~= nil
end

function S.attackFromRun(p, axis)
    if not melee(p) then return false end
    if not p.grounded then return axis~=0 and (p.airRun or p.resumeRun or p.runDir==axis) end
    return not p.runAttackSpent and axis ~= 0
        and p.runDir == axis
end

function S.beginAttack(p, action, fromRun)
    if fromRun and p.grounded then p.runAttackSpent=true end
    p.queuedRunAttack = nil
    p.resumeRun = melee(p) and fromRun and (action == "light" or action == "lunge" or action == "runPunch") or nil
end

function S.interrupt(p)
    p.runDir, p.resumeRun, p.airRun, p.queuedRunAttack = nil, nil, nil, nil
end

-- Keep contact, projectile release and the airborne follow-through before accepting a link.
function S.recoveryTime(p, finish, nextAction)
    local move=p.move
    if move then
        local lastContact=move.tailEnd or (move.air and .83) or (move.spin and .82) or (move.contact+.09)
        return finish*math.max(.60,lastContact+.025)
    end
    if p.w==1 or p.w==6 then
        -- The ranged roll hands off to its automatic shot at the end of the
        -- animation. Let resolve perform that handoff before movement can cancel.
        if p.state=="special" then return math.huge end
        if p.state=="light" and not p.releaseShown then return math.huge end
        if nextAction=="special" then return 0 end
        local release=p.shotWind or 0
        return math.max(release+.03,finish*(p.w==6 and .72 or .70))
    end
    return math.max(.40,finish*.62)
end

function S.resumeAfterAttack(p, axis, blocked, nextWeapon, finish)
    if not p.resumeRun or not p.grounded or p.land > 0 then return false end
    if p.state ~= "idle" then
        if p.state ~= "light" and p.state ~= "special" then return false end
        if p.move and p.move.air then return false end
        if p.t < S.recoveryTime(p, finish) then return false end
    end
    p.resumeRun = nil
    if axis == 0 or blocked or nextWeapon then return false end
    p.runDir = axis
    return true
end

function S.update(p,axis,guard,queued,dt)
    if p.state=="idle" and not guard and not queued then
        p.runDir=axis~=0 and axis or nil
        if p.runDir then p.runAttackSpent=nil end
    else
        p.runDir=nil
    end
    local target=p.runDir and 1 or 0
    p.runBlend=(p.runBlend or 0)+(target-(p.runBlend or 0))*(1-math.exp(-16*dt))
    return p.runDir~=nil
end
-- A grounded melee opener advances independently of input and hit confirmation.
function S.startAttackStep(p,state)
    p.attackStepLeft=nil
    if state=="light" and p.grounded and melee(p) and p.weaponAction=="attack" then
        p.attackStepLeft=10
        p.attackStepDir=p.dir
    end
end

function S.advanceAttackStep(p,dt)
    if not p.attackStepLeft or not p.grounded then return end
    local distance=math.min(p.attackStepLeft,50*dt)
    p.x=p.x+p.attackStepDir*distance
    p.attackStepLeft=p.attackStepLeft-distance
    if p.attackStepLeft<=0 then p.attackStepLeft=nil end
end
return S
