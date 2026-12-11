local W={
    interval=1.5, preparation=2, safeDistance=165, maxAlive=4, maxQueue=60,
    eliteHealth=1.5, rewardShield=12,
    maps={
        {name="上金村道",arena=2,start=320,bounds={-915,1875},camera={-960,960},approach=305,bossApproach=380},
        {name="永昌东门",arena=3,start=180,bounds={-675,1635},camera={-720,720},approach=330,bossApproach=400},
    },
}
local cycle={"normal","normal","special","elite","boss"}
W.labels={normal="清剿",special="生存",elite="精英围攻",boss="首领战"}
local fixed={
    {"saber"},{"saber","bow"},
    {"saber","bow","saber","saber","bow","saber","saber","bow"},
    {"elite","saber"},{"boss"},
    {"saber","bow","saber"},{"saber","gun","saber","bow"},
    {"bow","saber","gun","saber","saber","bow","gun","saber","bow","saber","gun","saber","bow","gun"},
    {"elite","bow","saber"},{"boss"},
}
W.cost={saber=2,bow=3,gun=3,elite=8}
local pool={"saber","saber","saber","bow","gun"}
function W.plan(wave,random)
    local kind=cycle[(wave-1)%#cycle+1]
    local stage=math.ceil(wave/#cycle)
    local plan={kind=kind,stage=stage,map=W.maps[(stage-1)%#W.maps+1],
        seconds=kind=="special" and math.min(45,30+3*(stage-1)) or nil}
    plan.maxAlive=wave==3 and 1 or wave==8 and 3 or W.maxAlive
    plan.interval=wave==3 and 3 or W.interval
    if fixed[wave] or kind=="boss" then
        plan.group=fixed[wave] or {"boss"}
        return plan
    end
    local n=wave-1
    plan.budget=math.min(300,math.floor(10+2.2*n+.055*n*n+.5))
    local left=plan.budget
    local group={}
    if kind=="elite" then
        local count=stage>=5 and 2 or 1
        for _=1,count do group[#group+1]="elite";left=left-W.cost.elite end
    end
    while #group<W.maxQueue and left>=W.cost.saber do
        local pick=pool[math.floor(random()*#pool)+1]
        if W.cost[pick]>left then pick="saber" end
        group[#group+1]=pick
        left=left-W.cost[pick]
    end
    plan.group,plan.spent=group,plan.budget-left
    return plan
end

function W.position(map,playerX,side,boss,preferGallery)
    local g=map.gallery
    if preferGallery and g and not boss then
        local left,right=g.x+44,g.x+g.w-44
        for _,dir in ipairs({side,-side}) do
            local x=math.max(left,math.min(right,playerX+dir*map.approach))
            if math.abs(x-playerX)>=W.safeDistance then return x,g.kind end
        end
    end
    local lo,hi=map.bounds[1]+24,map.bounds[2]-24
    local offset=boss and map.bossApproach or map.approach
    for _=1,2 do
        local x=math.min(hi,math.max(lo,playerX+side*offset))
        if math.abs(x-playerX)>=W.safeDistance then
            if map.pieces then return require("Game.endless-street").spawn(map,x,playerX,W.safeDistance) end
            return x
        end
        side=-side
    end
end
return W
