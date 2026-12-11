local Tavern={}
local map={id="tavern_end_v2",name="酒楼街尾",arena=2,bounds={18,1710},camera={0,768},approach=305,bossApproach=380}
Tavern.map=map
local D=Dora
local sx,sy=1728/2172,450/634
local function ledge(name,left,right,y,endY)
    local part={kind=name,x=left*sx,w=(right-left)*sx,y=(634-y)*sy,h=0}
    if endY then part.rise=(y-endY)*sy end
    return part
end
local stone=ledge("stone",944,1100,565)
local lower=ledge("lowRoof",641,1001,457)
local porch=ledge("porch",377,727,378)
local upper=ledge("upperRoof",375,610,163,244)
local gate=ledge("gate",1656,2143,566)
local lip=ledge("sideRoof",0,268,339)
local jars={kind="cargo",x=393*sx,w=153*sx,y=0,h=88*sy}
map.terrain="错落酒檐 · 茶摊院门"
local art="Game/assets/images/scenes/qingshi/tavern/"
map.art,map.preview=art.."street.jpg",art.."preview.jpg"
map.start=928
map.pieces={stone,lower,porch,upper,gate,lip,jars}
map.road={{0,0},{1728,0}}
function Tavern.mount(parent,damage)
    local node=D.Node();node:addTo(parent,1)
    local function draw(path,left,top,w,h,x,y,width,height)
        local n=assert(D.Sprite(path))
        n.textureRect=D.Rect(left,top,w,h);n.size=D.Size(w,h)
        n.anchor=D.Vec2.zero;n.position=D.Vec2(x,y)
        n.scaleX,n.scaleY=width/w,height/h
        n:addTo(node)
        return n
    end
    local scaleY=sy*2172/1774
    local bottom=90-(887-806)*scaleY
    draw(map.art,0,863,1774,24,0,0,1728,bottom)
    draw(map.art,0,0,1774,887,0,bottom,1728,887*scaleY)
    local t={root=node,map=map,nodes={},damage=damage}
    for i in ipairs(map.pieces) do t.nodes[i]={visible=(damage[tostring(i)] or 0)<3} end
    t.cleared=draw(art.."cleared.jpg",0,0,180,116,383*sx,540-649*sy,180*sx,116*sy)
    t.cleared.visible=not t.nodes[#map.pieces].visible
    return t
end
function Tavern.ledge(p)
    if not p.grounded or p.hp<=0 then return end
    for _,b in ipairs(map.pieces) do
        if b~=jars and p.x>=b.x and p.x<=b.x+b.w
            and math.abs(p.alt-b.y-(b.rise or 0)*(p.x-b.x)/b.w)<.02 then return b end
    end
end
-- Enemies use the overlap between the tiled annex and terrace as a landing on the way up.
function Tavern.route(e,p)
    if e.boss or not p.grounded then return end
    local h=e.terrainHeight or 0
    if p.alt-h>90 and p.x<lower.x+lower.w then
        if p.alt>porch.y+60 and h>=porch.y-2 then return 445,true end
        if h<porch.y-2 then return math.max(520,math.min(570,p.x)),true end
    elseif h-p.alt>55 and e.x<=lower.x+lower.w then
        return lower.x+lower.w+20,false
    end
end
return Tavern
