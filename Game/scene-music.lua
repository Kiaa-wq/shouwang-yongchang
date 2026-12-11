local M={}
local current
function M.play(track)
    if track=="boss" then track="battle" end
    if current==track then return end
    if require("Game.audio-settings").playMusic("Game/assets/audio/"..track.."-score.mp3") then current=track end
end
function M.encounter(id)
    if not id then return "ordinary" end
    return "battle"
end
return M
