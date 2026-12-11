-- Keep contacts from every physics substep until the renderer has seen them.
-- The actor clears this chain on every new action.
local M={duration=.80,shake=.48,stopFrames=4}

function M.contact(actor,x,y,clock)
    local previous=actor.iceDragonHit
    actor.iceDragonHit={
        x=x,y=y,dir=actor.dir,time=clock,
        previous=previous
    }
end

return M
