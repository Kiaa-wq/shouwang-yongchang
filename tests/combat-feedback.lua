local draws = {}
Dora = {
    Vec2 = function(x, y) return {x = x, y = y} end,
    Color = function(value) return value end,
}
local node = {}
function node:drawSegment(from, to, radius, color)
    assert(radius > 0 and color >> 24 > 0)
    draws[#draws + 1] = {"segment", from, to, radius, color}
end
function node:drawDot(point, radius, color)
    assert(radius > 0 and color >> 24 > 0)
    draws[#draws + 1] = {"dot", point, radius, color}
end
function node:drawPolygon(vertices, color)
    assert(#vertices >= 3 and color >> 24 > 0)
    draws[#draws + 1] = {"polygon", vertices, color}
end

local feedback = require("Game.combat-feedback")
local shapes = {}
for _, kind in ipairs({"hit", "wood", "block", "parry", "break", "execute", "player"}) do
    local queue = {}
    feedback.contact(queue, kind, 120, 160, 1, 4, -.5)
    assert(#queue == 1 and queue[1].feedback)
    local effect = queue[1]
    assert(effect.x == 120 and effect.y == 160 and effect.life > 0)
    draws = {}
    feedback.draw(node, effect)
    assert(#draws > 2, kind)
    local signature = tostring(#draws) .. "/" .. tostring(draws[1][#draws[1]])
    assert(not shapes[signature], kind .. " is indistinguishable from " .. tostring(shapes[signature]))
    shapes[signature] = kind
    effect.life = 0
    draws = {}
    feedback.draw(node, effect)
    assert(#draws == 0, "expired " .. kind)
end

local first
for _, direction in ipairs({1, -1}) do
    local queue = {}
    feedback.shot(queue, 6, 120, 160, direction)
    assert(#queue == 1)
    draws = {}
    feedback.draw(node, queue[1])
    local tip = draws[1][2][2].x
    if first then
        assert(math.abs((first + tip) / 2 - 120) < .001 and first > 120 and tip < 120)
    end
    first = tip
end

for _, weapon in ipairs({1, 6}) do
    local queue = {}
    feedback.shot(queue, weapon, 120, 160, 1)
    assert(#queue == 1)
end
local queue = {}
feedback.shot(queue, 3, 120, 160, 1)
assert(#queue == 0)
feedback.land(queue,120,90,-1,400)
assert(#queue==1 and queue[1].style.touchdown)
draws={}
feedback.draw(node,queue[1])
assert(#draws>12,"touchdown needs a dust ring and non-overlapping particles")
for _, shape in ipairs(draws) do
    if shape[1]=="dot" then assert(shape[2].y-shape[3]>=90) end
end

print("Combat, guard and landing effects checked")
