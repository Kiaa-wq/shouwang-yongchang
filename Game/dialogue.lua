-- Reveal complete UTF-8 characters on a time-based cadence.
local M={}
local pause={["，"]=.18,["："]=.20,["。"]=.32,["！"]=.32,["？"]=.32}
function M.new()
    return {line="",offset=1,wait=0}
end
function M.read(state,line,dt)
    if state.line~=line then state.line=line;state.offset=1;state.wait=0 end
    state.wait=state.wait-dt
    local typed=false
    while state.offset<=#line and state.wait<=0 do
        local last=(utf8.offset(line,2,state.offset) or (#line+1))-1
        local ch=line:sub(state.offset,last)
        if not pause[ch] and not ch:match("^%s$") then typed=true end
        state.offset=last+1
        state.wait=state.wait+.085+(pause[ch] or 0)
    end
    return line:sub(1,state.offset-1),state.offset>#line,typed
end
return M
