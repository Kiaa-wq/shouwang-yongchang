Dora = {
    Vec2=function(x,y) return {x=x,y=y} end,
    Color=function(value) return value end,
}
local edge=require("Game.dao-edge")
local move={time=1,start=.2,contact=.55}
local hero={w=4,t=.42,move=move,hit={},state="light"}
local target={x=101,y=0,hp=10}
local blade={x=55,y=145,width=100,height=20,scaleX=.8,scaleY=1,
    anchor={x=.1,y=edge.gripY},angle=0}
local hits=0
local function hit(v,a)
    hits=hits+1
    assert(v==target and math.abs(a.contactX-(target.x-13))<1e-6)
    assert(a.contactHeight>=15 and a.contactHeight<=94)
end
edge.sample(hero,blade,{target},hit,1)
assert(hits==1)
blade.y=143
edge.sample(hero,blade,{target},hit,1.05)
assert(hits==1)
local polygons, strokes=0,0
edge.draw(hero,{
    drawPolygon=function(_,points,color) polygons=polygons+1;assert(#points==3 and color>>24>0) end,
    drawSegment=function(_,astart,finish,radius,color)
        strokes=strokes+1
        assert(astart.y~=finish.y and radius>0 and color>>24>0)
    end,
},1.05)
assert(polygons==4 and strokes==1)
print("Dao trail and hit share the swept edge and hit each target once")
