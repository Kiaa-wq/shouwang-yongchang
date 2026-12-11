local D = Dora
local file = require("Path")(D.Content.writablePath, "yongchang-volume.txt")
local buses = {music = D.AudioBus(), effects = D.AudioBus()}
local levels = {music = 100, effects = 100}
if D.Content:exist(file) then
    local music, effects = (D.Content:load(file) or ""):match("^(%d+) (%d+)$")
    if music and effects then
        levels.music = math.min(100, tonumber(music))
        levels.effects = math.min(100, tonumber(effects))
    end
end
for channel, bus in pairs(buses) do bus.volume = levels[channel] / 100 end

local M = {}
function M.get(channel) return levels[channel] end
function M.set(channel, percent)
    levels[channel] = math.max(0, math.min(100, math.floor(percent + .5)))
    buses[channel].volume = levels[channel] / 100
end
function M.save()
    D.Content:save(file, string.format("%d %d", levels.music, levels.effects))
end
function M.effect(name)
    local source = D.AudioSource("Game/assets/audio/" .. name .. ".wav", true, buses.effects)
    if source then
        source:addTo(D.Director.entry)
        if not source:play() then source:removeFromParent() end
    end
end
local music
function M.playMusic(path)
    local nextTrack = D.AudioSource(path, true, buses.music)
    if not nextTrack then return false end
    nextTrack.looping = true
    nextTrack:addTo(D.Director.entry)
    if not nextTrack:playBackground() then
        nextTrack:removeFromParent()
        return false
    end
    if music then music:stop(.65) end
    music = nextTrack
    return true
end
return M
