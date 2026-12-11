-- Trace the front lip of each surface in the authored 1774 x 887 street painting.
-- Ground-level feet sit at row 747. Contacts, art and enemy waypoints share these units.
local D=Dora
local sx,sy=1152/1774,90/(887-747)
local function ledge(kind,left,right,row)
    return {kind=kind,x=left*sx,w=(right-left)*sx,y=(747-row)*sy,h=0}
end
local step=ledge("stone",1018,1204,621)
local low=ledge("annex",638,1148,455)
local roof=ledge("roof",27,909,258)
local path="Game/assets/images/scenes/daoshi/"
local map={id="blade_alley",name="一线刀巷",terrain="磨刀石阶 · 双层瓦顶",arena=3,
    bounds={18,1134},camera={0,192},start=783,approach=275,bossApproach=340,
    art=path.."blade-alley.jpg",preview=path.."blade-alley-preview.jpg",
    road={{0,0},{1152,0}},pieces={step,low,roof,{kind="cargo",x=969,y=0,w=78,h=72}},
    roofCamera=true}
local function overlap(a,b)
    return (math.max(a.x,b.x)+math.min(a.x+a.w,b.x+b.w))*.5
end
local climbLow,climbRoof=overlap(step,low),overlap(low,roof)
function map.route(e,p)
    if not p.grounded then return end
    local h=e.terrainHeight or 0
    if p.alt>=step.y-1 and h<step.y-1 then return climbLow,true end
    if p.alt>=low.y-1 and h<low.y-1 then return climbLow,true end
    if p.alt>=roof.y-1 and h<roof.y-1 then return climbRoof,true end
    if h>p.alt+20 then
        -- Drop at the east edge of the current ledge onto the next lower one.
        for _,b in ipairs(map.pieces) do
            if b.kind~="cargo" and math.abs(h-b.y)<.1 and e.x>=b.x and e.x<=b.x+b.w then
                return b.x+b.w+18,false
            end
        end
    end
end
function map.draw(parent)
    -- Only the sky above the buildings stretches, providing headroom when the camera rises.
    local function strip(row,height,bottom,displayHeight)
        local sprite=assert(D.Sprite(map.art))
        sprite.textureRect=D.Rect(0,row,1774,height);sprite.size=D.Size(1774,height)
        sprite.anchor=D.Vec2.zero;sprite.position=D.Vec2(0,bottom)
        sprite.scaleX,sprite.scaleY=sx,displayHeight/height
        sprite:addTo(parent)
    end
    local cut=90
    local bottomHeight=(887-cut)*sy
    strip(cut,887-cut,0,bottomHeight)
    strip(0,cut,bottomHeight,cut*sy+85)
end
return map
