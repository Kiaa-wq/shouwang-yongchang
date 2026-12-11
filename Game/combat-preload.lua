local D = Dora
local M = {}
local ready = false
local images = "Game/assets/images/"
local hero = images .. "characters/chen/"

local function combatFiles()
    local files = {}
    local function named(folder, names)
        for name in names:gmatch("%S+") do
            files[#files + 1] = folder .. name .. ".png"
        end
    end
    local function folderFiles(folder, extension)
        local count = #files
        for _, name in ipairs(D.Content:getFiles(folder)) do
            if name:sub(-#extension) == extension and not name:match("%.stage%.") then
                files[#files + 1] = folder .. name
            end
        end
        assert(#files > count, "No combat assets in " .. folder)
    end

    named(hero, "movement punch punch-run punch-air hurt-unarmed death-unarmed jump-up jump-forward reactions reactions-rear dodge unarmed-upper unarmed-lower unarmed-stride unarmed-rear")
    -- Runtime atlases only. Source paintings and unpacked ice-dragon sheets also
    -- live under chen, so recursively loading the whole tree wastes GPU memory.
    for _, dir in ipairs({
        "standing", "bow", "handgonne", "spear", "spear/cold-edge",
        "spear/ice-dragon/packed", "dadao", "dadao/run-cut-fx", "dadao/run-two-fx",
    }) do
        folderFiles(hero .. dir .. "/", ".png")
    end
    named(hero .. "spear/air-frost/split/", "echo wings shards edge flash shaft-continuous")
    named(hero .. "dadao/combo-effects/", "combo-1-selected lieyang-pojun")
    local palette = require("Game.charge-cut-palette")
    folderFiles(hero .. "dadao/" .. palette.directory .. "/", ".png")
    if palette.bladeDirectory then
        folderFiles(hero .. "dadao/" .. palette.bladeDirectory .. "/", ".png")
    end
    for _, dir in ipairs({"effects/bow", "effects/handgonne", "equipment", "characters/finisher", "training"}) do
        folderFiles(images .. dir .. "/", ".png")
    end
    -- A first strike also wakes waiting opponents in training, which can
    -- switch their animation page in the very same frame as the player.
    local raider = images .. "characters/raider/"
    named(raider, "shield-footman-motion bamboo-spearman-motion crossbowman-motion twin-saber-motion mountain-porter-motion")
    for _, kind in ipairs({"saber", "gun", "bow", "boss"}) do
        local dir = raider .. "hd/" .. kind .. "/"
        named(dir, kind == "gun" and "movement-volley" or "0 1 2 3")
        named(dir, "6 7 8 9 10 11 13 14 15")
    end
    folderFiles("Game/assets/audio/", ".wav")
    return files
end

-- Use the same texture loader as combat. Yield between uploads so the title
-- can paint progress, and only keep the cached texture, not a sprite per cel.
function M.load(progress)
    if ready then return true end
    local files = combatFiles()
    local staging = D.Node()
    staging.visible = false
    staging:addTo(D.Director.entry)
    for index, path in ipairs(files) do
        local loaded
        if path:sub(-4) == ".png" then
            local sprite = D.Sprite(path)
            loaded = sprite ~= nil
            if sprite then
                sprite.visible = false
                sprite:addTo(staging)
                sprite:removeFromParent()
            end
        else
            loaded = D.Cache:loadAsync(path)
        end
        if not loaded then
            staging:removeFromParent()
            return false, path
        end
        progress(index / #files)
        D.sleep(0)
    end
    staging:removeFromParent()
    ready = true
    return true
end

return M
