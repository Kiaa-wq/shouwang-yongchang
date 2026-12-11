-- Lay out the complete string once. Revealing a glyph never changes its position.
local M={}
function M.new(label,audible)
    label.batched=false
    local line,shown,length=nil,0,0
    return function(text,count)
        local before=text==line and shown or 0
        if text~=line then
            line=text;label.text=text;shown=label.characterCount
            -- Dora can expose a trailing glyph beyond the UTF-8 text.
            length=utf8.len(text)
        end
        count=math.min(count,length,label.characterCount)
        for i=math.min(shown,count)+1,math.max(shown,count) do
            local glyph=label:getCharacter(i)
            if glyph then glyph.visible=i<=count end
        end
        if audible and count>before then
            local first=utf8.offset(text,before+1)
            local finish=utf8.offset(text,count+1)
            if first and text:sub(first,(finish or #text+1)-1):find("%S") then
                require("Game.audio-settings").effect("dialogue-key")
            end
        end
        shown=count
    end
end
function M.play(label,text,owner)
    local reveal=M.new(label)
    local count=utf8.len(text)
    local age=0
    reveal(text,0)
    label:schedule(function(dt)
        if owner and not owner.visible then return false end
        age=age+dt
        local n=math.floor(age*24)
        reveal(text,n)
        return n>=count
    end)
end
return M
