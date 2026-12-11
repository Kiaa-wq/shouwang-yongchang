-- Contact lines follow the two gallery lips, anvil and display counters in the painting.
local path="Game/assets/images/scenes/daoshi/"
local sx,sy=1152/1774,90/(887-741)
local function ledge(left,right,row)
    return {kind="platform",x=left*sx,w=(right-left)*sx,y=(741-row)*sy,h=0}
end
local function screen(x)
    return {kind="cargo",x=x*sx,w=52,y=0,h=157,art=path.."shop-partition.png"}
end
local west,east=ledge(355,740,390),ledge(1018,1414,390)
local anvil,brass=ledge(321,436,583),ledge(678,824,533)
local lacquer,workbench=ledge(847,1070,603),ledge(1219,1413,602)
local map={id="weapon_shops",name="连环兵器铺",terrain="三铺相连 · 双障木廊",arena=3,
    bounds={18,1134},camera={0,192},start=576,approach=280,bossApproach=340,
    art=path.."weapon-shops.jpg",preview=path.."weapon-shops-preview.jpg",
    road={{0,0},{1152,0}},dropPlatforms=true,
    pieces={west,east,anvil,brass,lacquer,workbench,screen(545),screen(1114)}}
function map.draw(parent)
    local art=assert(Dora.Sprite(map.art))
    art.anchor=Dora.Vec2.zero;art.scaleX,art.scaleY=sx,sy;art:addTo(parent)
end
local function platformAt(x,h)
    for _,b in ipairs(map.pieces) do
        if b.kind=="platform" and x>=b.x and x<=b.x+b.w and math.abs(b.y-h)<1 then return b end
    end
end
function map.route(e,p)
    if not p.grounded then return end
    local h=e.terrainHeight or 0
    local target=platformAt(p.x,p.alt)
    if target and p.alt>h+8 then
        if target==west or target==east then
            local step
            if target==west then step=e.x<west.x+west.w*.5 and anvil or brass
            else step=e.x<east.x+east.w*.5 and lacquer or workbench end
            return (math.max(step.x,target.x)+math.min(step.x+step.w,target.x+target.w))*.5,true
        end
        return p.x,true
    end
    local here=platformAt(e.x,h)
    if here and h>p.alt+12 then
        local l,r=here.x,here.x+here.w
        if math.abs(e.x-l)+math.abs(p.x-l)<math.abs(e.x-r)+math.abs(p.x-r) then return l-18 end
        return r+18
    end
end
return map
