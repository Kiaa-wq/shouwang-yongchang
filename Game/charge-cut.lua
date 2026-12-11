local D = Dora
local palette = require("Game.charge-cut-palette")
local phases = {
    {"charge", 0, .29}, {"wrap", 0, .32}, {"rush", .16, .70},
    {"cuts", .28, .54}, {"finisher", .46, .85}, {"impact", .61, .92},
    {"after", .74, 1},
}
if palette.bladeDirectory then
    table.insert(phases, 4, {"blades", 16/56, 55/56, 39, 6})
end
local bladeTracks = {blades=true, cuts=true, finisher=true, after=true}
local width, height = 456, 246
local size = D.Size(width, height)

return function()
    local sprites = {}
    return function(body, progress, contact)
        for index, phase in ipairs(phases) do
            local sprite = sprites[index]
            if progress and progress >= phase[2] and progress < phase[3] then
                if not sprite then
                    local directory = bladeTracks[phase[1]] and palette.bladeDirectory or palette.directory
                    sprite = assert(D.Sprite("Game/assets/images/characters/chen/dadao/" .. directory .. "/" .. phase[1] .. ".png"))
                    sprite.anchor = D.Vec2(190 / width, 35 / height)
                    sprite:addTo(body.parent)
                    sprite.order = phase[1] == "wrap" and body.order + 1 or body.order - 10 + index
                    sprites[index] = sprite
                end
                local count, columns = phase[4] or 12, phase[5] or 4
                local cel = math.min(count-1, math.floor(count * (progress - phase[2]) / (phase[3] - phase[2])))
                sprite.textureRect = D.Rect(cel % columns * width, cel // columns * height, width, height)
                sprite.size = size
                sprite.position = body.position
                sprite.scaleX = body.scaleX < 0 and -.8 or .8
                sprite.scaleY = .8
                local key=phase[1]
                if contact and (key=="cuts" or key=="finisher" or key=="blades" or key=="impact") then
                    contact((bladeTracks[key] and palette.bladeDirectory or palette.directory).."/"..key,cel,sprite)
                end
            elseif sprite then
                sprite:removeFromParent()
                sprites[index] = nil
            end
        end
    end
end
