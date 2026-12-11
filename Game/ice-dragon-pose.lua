local tip=require("Game.spear-tips").lunge
local M={}

function M.frame(layer,phase)
    local t=(phase-layer.delay)/layer.duration
    if t<0 or t>1 then return end
    local frame=math.min(7.99999,t*8*layer.speed)
    local index=math.floor(frame)
    local blend=math.min(1,(frame-index)/.48)
    local alpha=layer.opacity*math.min(1,math.max(0,(1-phase)/.07))
    return index,blend*blend*(3-2*blend),alpha
end

function M.offset(layer,cel,index)
    if layer.file=="lance" then
        local current,baked=tip[cel+1],tip[index+1]
        return layer.x+2*(current[1]-layer.scale*baked[1]),
            layer.y+2*(current[2]-layer.scale*baked[2])
    end
    return layer.x,layer.y
end
return M
