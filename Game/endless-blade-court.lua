-- Front edges traced on the 1774 x 856 painting. Both ramps share the same
-- flat street underneath; pillars belong to the rear of the fighting lane.
local path="Game/assets/images/scenes/daoshi/"
local sx,sy=1152/1774,90/(856-718)
local height=(718-528)*sy
local left={kind="ramp",x=146*sx,w=(470-146)*sx,y=0,h=0,rise=height}
local deck={kind="deck",x=470*sx,w=(1304-470)*sx,y=height,h=0}
local right={kind="ramp",x=1304*sx,w=(1627-1304)*sx,y=height,h=0,rise=-height}
local map={id="blade_court",name="四方刀院",terrain="穿廊刀院 · 双坡回廊",arena=3,
    bounds={18,1134},camera={0,192},start=576,approach=282,bossApproach=340,
    art=path.."blade-court.jpg",preview=path.."blade-court-preview.jpg",
    road={{0,0},{1152,0}},deck=deck,ramp=left,eastRamp=right,
    pieces={left,deck,right,{kind="cargo",x=1067,y=0,w=56,h=69}}}
function map.draw(parent)
    local s=assert(Dora.Sprite(map.art))
    s.anchor=Dora.Vec2.zero;s.scaleX,s.scaleY=sx,sy;s:addTo(parent)
end
return map
