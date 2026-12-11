local json=require("json")
local path=require("Path")
local cfg=require("Game.endless-survival-config")
local P={}
P.__index=P
P.rewards={normal=5,special=10,elite=15,boss=50}
P.milestones={[5]=20,[10]=35,[20]=60,[50]=120,[100]=250}
local function initial()
    return {version=1,revision=0,serial=0,crystals=0,health=0,defense=0,best=0,
        unlocks={},cards={},evolutions={},achievements={},milestones={},history={}}
end
local function integer(x) return type(x)=="number" and x>=0 and x%1==0 and x<1e15 end
local function valid(d)
    if type(d)~="table" or d.version~=1 then return false end
    for k,v in pairs(initial()) do
        if d[k]==nil and k~="serial" and k~="revision" and k~="crystals" then d[k]=v end
        if type(v)=="number" and not integer(d[k]) then return false end
        if type(v)=="table" and type(d[k])~="table" then return false end
    end
    local a=d.active
    if a and (type(a)~="table" or not integer(a.id) or not integer(a.completed) or not integer(a.earned)) then return false end
    if a and a.checkpoint and not require("Game.endless-checkpoint").valid(a.checkpoint) then return false end
    for _,row in ipairs(d.history) do
        if type(row)~="table" or not integer(row.id) or not integer(row.wave) or not integer(row.completed)
            or type(row.reason)~="string" then return false end
        for _,k in ipairs({"level","kills","seconds","bosses","earned"}) do
            if row[k]~=nil and not integer(row[k]) then return false end
        end
        for _,k in ipairs({"taken","food","fire","healed"}) do
            if row[k]~=nil and (type(row[k])~="number" or not (row[k]>=0 and row[k]<1e18)) then return false end
        end
        if row.damage~=nil and type(row.damage)~="table" or row.build~=nil and type(row.build)~="table" then return false end
        for _,v in pairs(row.damage or {}) do if type(v)~="number" or not (v>=0 and v<1e18) then return false end end
        for _,v in ipairs(row.build or {}) do if type(v)~="string" then return false end end
        if row.cause~=nil and type(row.cause)~="string" then return false end
    end
    return true
end
function P.open(dir)
    local self=setmetatable({dir=dir or Dora.Content.writablePath},P)
    local found=false
    for slot=0,1 do
        local f=self:file(slot)
        if Dora.Content:exist(f) then
            found=true
            local ok,d=pcall(function() return json.decode(Dora.Content:load(f)) end)
            if ok and type(d)=="table" and type(d.version)=="number" and d.version>1 then self.readOnly=true end
            if ok and valid(d) and (not self.data or d.revision>self.data.revision) then self.data=d end
        end
    end
    if found and not self.data then self.readOnly=true end
    self.data=self.data or initial()
    if self.readOnly then self.error="存档版本或内容异常，已保护原档" end
    if self.data.active and not self.data.active.checkpoint then self:finish(self.data.active.id,"中断") end
    return self
end
function P:file(slot) return path(self.dir,"yongchang-endless-v1-"..slot..".json") end
function P:save()
    if self.readOnly then return false end
    local d=self.data
    local revision=d.revision+1
    d.revision=revision
    local ok,saved=pcall(function()
        local bytes=assert(json.encode(d))
        local file=self:file(revision%2)
        return Dora.Content:save(file,bytes) and Dora.Content:load(file)==bytes
    end)
    if ok and saved then self.error=nil;return true end
    d.revision=revision-1
    self.error="写入失败，本次进度暂存于内存"
    return false
end
function P:begin()
    local d=self.data
    if d.active then self:finish(d.active.id,"重新挑战") end
    d.serial=d.serial+1
    d.active={id=d.serial,completed=0,wave=1,earned=0,kills=0,level=1}
    self:save()
    return d.serial
end
function P:capture(id,summary)
    local a=self.data.active
    if not a or a.id~=id then return end
    for k,v in pairs(summary or {}) do
        if k~="completed" and k~="earned" and k~="id" then a[k]=v end
    end
    return a
end
function P:wave(id,w,kind,summary)
    local d=self.data
    local a=d.active
    if not a or a.id~=id or w~=a.completed+1 then return false end
    self:capture(id,summary)
    a.checkpoint=nil
    a.completed=w;d.best=math.max(w,d.best)
    a.earned=a.earned+P.rewards[kind]
    local token=tostring(w)
    if P.milestones[w] and not d.milestones[token] then
        d.milestones[token]=true;a.earned=a.earned+P.milestones[w]
    end
    if w>=5 then d.unlocks.bulwark=true end
    if w>=10 then d.unlocks.gold=true end
    if w==1 and not d.achievements.first then d.achievements.first=true;a.earned=a.earned+5 end
    if kind=="boss" and not d.achievements.boss then d.achievements.boss=true;a.earned=a.earned+15 end
    self:save()
    return true
end
function P:finish(id,reason,summary)
    local d=self.data
    local a=self:capture(id,summary)
    if not a then return end
    d.active=nil
    a.checkpoint=nil
    a.reason=reason
    d.crystals=d.crystals+a.earned
    table.insert(d.history,1,a)
    if #d.history>20 then table.remove(d.history) end
    self:save()
    return a
end
function P:cost(id)
    if not cfg.permanentCaps[id] or self.data[id]>=cfg.permanentCaps[id] then return end
    return (self.data[id]+1)*30
end
function P:buy(id)
    local d,cost=self.data,self:cost(id)
    if self.readOnly or not cost or d.active or d.crystals<cost then return false end
    d.crystals=d.crystals-cost;d[id]=d[id]+1
    if self:save() then return true end
    d.crystals=d.crystals+cost;d[id]=d[id]-1
    return false
end
local default
function P.current()
    if not default then default=P.open() end
    return default
end
return P
