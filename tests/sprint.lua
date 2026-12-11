local sprint = require("Game.sprint")

local function player(weapon)
    return {w=weapon, state="idle", grounded=true, land=0, t=0}
end

local function startRun(actor)
    sprint.press(actor, "d", 0)
    sprint.release(actor, "d")
    sprint.press(actor, "d", .12)
    assert(sprint.update(actor, 1, false, nil, .01) and actor.runDir == 1)
end

local hero = player(3)
startRun(hero)
assert(sprint.attackFromRun(hero, 1))
sprint.beginAttack(hero, "lunge", true)
hero.state, hero.t = "special", .49
assert(not sprint.update(hero, 1, false, nil, .1) and hero.runDir == nil)
assert(sprint.attackFromRun(hero, -1), "a pressed direction can buffer the next lunge")
assert(sprint.resumeAfterAttack(hero, -1, false, nil, .70))
assert(hero.runDir == -1 and not hero.resumeRun)

hero = player(4)
startRun(hero)
sprint.beginAttack(hero, "light", sprint.attackFromRun(hero, 1))
hero.state, hero.t = "light", .21
assert(not sprint.resumeAfterAttack(hero, 0, false, nil, .6) and hero.resumeRun)
hero.t = .5
assert(not sprint.resumeAfterAttack(hero, 0, false, nil, .6) and not hero.resumeRun)

hero = player(3)
startRun(hero)
sprint.launch(hero)
hero.grounded = false
sprint.beginAttack(hero, "light", sprint.attackFromRun(hero, 1))
hero.state, hero.t, hero.move = "light", .6, {air=true}
assert(not sprint.resumeAfterAttack(hero, 1, false, nil, .9) and hero.resumeRun)
hero.state, hero.grounded, hero.land = "idle", true, .10
assert(not sprint.resumeAfterAttack(hero, 1, false, nil, .9) and hero.resumeRun)
hero.land = 0
assert(sprint.resumeAfterAttack(hero, 1, false, nil, .9) and hero.runDir == 1)

for _, case in ipairs({{4,"light",false}, {3,"sweep",true}, {4,"diagonal",true}, {5,"light",true}}) do
    hero = player(case[1])
    sprint.beginAttack(hero, case[2], case[3])
    hero.state, hero.t = "light", .48
    assert(not sprint.resumeAfterAttack(hero, 1, false, nil, .6) and not hero.runDir)
end

print("sprint attack continuation, guardrails and airborne recovery checked")
