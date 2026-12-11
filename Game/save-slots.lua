local json=require("json")
local path=require("Path")
local M={}
-- Preserve sparse numeric inventory and weapon keys across JSON object encoding.
local function keys(value,reading)
    if type(value)~="table" then return value end
    local result={}
    for k,v in pairs(value) do
        local key=k
        if reading and type(k)=="string" and k:match("^#%d+$") then key=tonumber(k:sub(2))
        elseif not reading and type(k)=="number" then key="#"..k end
        result[key]=keys(v,reading)
    end
    return result
end
local function file(i)
    assert(i==1 or i==2 or i==3)
    return path(Dora.Content.writablePath,"yongchang-slot-"..i..".json")
end
function M.read(i)
    local f=file(i)
    if not Dora.Content:exist(f) then return end
    local ok,data=pcall(function() return keys(json.decode(Dora.Content:load(f)),true) end)
    if ok and type(data)=="table" and data.slot==i and data.page and data.phase then return data end
end
function M.write(s,phase,page)
    if not s.slot then return end
    s.phase,s.page=phase,page
    assert(Dora.Content:save(file(s.slot),assert(json.encode(keys(s,false)))),"存档写入失败")
end
return M
