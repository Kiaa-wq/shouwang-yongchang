local M={weapons={3,4,1,6},names={[3]="长枪",[4]="双手刀",[1]="弓",[6]="火铳"},rerolls=1,
    routes=require("Game.endless-martial-routes"),nodes={},effects={}}
for _,route in ipairs(M.routes) do
    for tier,entry in ipairs(route.tiers) do
        local id=route.id.."."..tier
        M.nodes[id]={id=id,weapon=route.weapon,branch=route.id,route=route.name,tier=tier,
            name=entry[1],description=entry[2],requires=tier>1 and route.id.."."..(tier-1) or nil,
            nextName=route.tiers[tier+1] and route.tiers[tier+1][1]}
    end
end
-- Combat reads the learned node IDs. Only register after its attack handler and artwork exist.
function M.register(id,effect)
    assert(M.nodes[id] and not M.effects[id],"unknown or duplicate martial node")
    assert(type(effect)=="table" and type(effect.apply)=="function" and type(effect.art)=="string"
        and effect.art~="" and type(effect.trigger)=="string" and type(effect.coefficient)=="number"
        and type(effect.limit)=="number" and effect.limit>0,"incomplete martial implementation")
    M.effects[id]=effect
    M.registryVersion=(M.registryVersion or 0)+1
end
function M.new() return {claimed=0,learned={}} end
function M.available(g)
    return math.max(0,math.floor((g.level-g.pending)/5)-g.martial.claimed)
end
function M.pool(g,weapon)
    local list={}
    for _,route in ipairs(M.routes) do
        if route.weapon==weapon then
            for tier=1,#route.tiers do
                local id=route.id.."."..tier
                if not g.martial.learned[id] then
                    if M.effects[id] then list[#list+1]=id end
                    break
                end
            end
        end
    end
    return list
end
function M.screen(g)
    if next(M.effects) and M.available(g)>0 then
        local empty=g.emptyMartialPool
        if not empty or empty.state~=g.martial or empty.count~=g.martial.claimed or empty.version~=M.registryVersion then
            for _,w in ipairs(M.weapons) do if #M.pool(g,w)>0 then return "martial" end end
            g.emptyMartialPool={state=g.martial,count=g.martial.claimed,version=M.registryVersion}
        end
    end
    if g.pending>0 then return "upgrade" end
end
local function take(g,list)
    return table.remove(list,math.min(#list,1+math.floor(g.random()*#list)))
end
local function draw(g,pool,first)
    local ids=first and {first} or {}
    while #ids<3 and #pool>0 do ids[#ids+1]=take(g,pool) end
    return ids
end
function M.choose(g,w)
    if M.available(g)==0 or g.martial.draft then return false end
    local pool=M.pool(g,w)
    if #pool==0 then return false end
    g.martial.draft={weapon=w,ids=draw(g,pool),rerolls=M.rerolls}
    return true
end
function M.reroll(g)
    local d=g.martial.draft
    if not d or d.rerolls<1 then return false end
    local offered,other={},{}
    for _,id in ipairs(d.ids) do offered[id]=true end
    local pool=M.pool(g,d.weapon)
    for _,id in ipairs(pool) do if not offered[id] then other[#other+1]=id end end
    if #other==0 then return false end
    local first=take(g,other)
    for i,id in ipairs(pool) do if id==first then table.remove(pool,i);break end end
    d.ids=draw(g,pool,first);d.rerolls=d.rerolls-1
    return true
end
function M.claim(g,id,draft)
    local s=g.martial
    if not draft or draft~=s.draft or M.available(g)==0 or s.learned[id] or not M.effects[id] then return false end
    for _,offered in ipairs(draft.ids) do
        if offered==id then
            local node=M.nodes[id]
            if node.requires and not s.learned[node.requires] then return false end
            s.draft=nil;s.claimed=s.claimed+1;s.learned[id]=true
            M.effects[id].apply(g,node)
            return true
        end
    end
    return false
end
function M.valid(s,level,pending)
    if s==nil then return true end -- Older saves bank their reached milestones.
    if type(s)~="table" or type(s.learned)~="table" or type(s.claimed)~="number" then return false end
    local count=0
    for id,v in pairs(s.learned) do
        local n=M.nodes[id]
        if not n or v~=true or n.requires and not s.learned[n.requires] then return false end
        count=count+1
    end
    local earned=math.floor((level-pending)/5)
    if count~=s.claimed or count>earned then return false end
    local d=s.draft
    if d==nil then return true end
    if type(d)~="table" or count>=earned or not M.names[d.weapon] or type(d.ids)~="table"
        or #d.ids<1 or #d.ids>3 or type(d.rerolls)~="number" or d.rerolls%1~=0
        or d.rerolls<0 or d.rerolls>M.rerolls then return false end
    local seen={}
    for _,id in ipairs(d.ids) do
        local n=M.nodes[id]
        if not n or n.weapon~=d.weapon or seen[id] or s.learned[id] or n.requires and not s.learned[n.requires] then return false end
        seen[id]=true
    end
    return true
end
require("Game.endless-martial-combat").register(M)
return M
