local D,V=Dora,Dora.Vec2
-- Coordinates follow the 960 x 540 composition, measured from its top left.
local skyline={{0,191},{354,196},{480,169},{520,166},{615,118},{708,105},{786,110},{853,88},{857,15},{927,12},{931,69},{960,66}}
local function smooth(x)
    x=math.max(0,math.min(1,x));return x*x*(3-2*x)
end
local function boundary(points,x)
    for i=2,#points do
        local a,b=points[i-1],points[i]
        if x<=b[1] then return a[2]+(b[2]-a[2])*(x-a[1])/(b[1]-a[1]) end
    end
    return points[#points][2]
end
-- Leave a full grid cell of still water between each moving patch and dry land.
local waterPatches={{287,362,119,65},{370,426,91,44},{446,327,23,23},
    {445,467,60,32},{605,515,168,20},{817,519,122,14},{921,490,30,13}}
local function patch(x,y,cx,cy,rx,ry)
    return smooth(2*(1-((x-cx)/rx)^2-((y-cy)/ry)^2))
end
return function(parent)
    local cols,rows=96,54
    local mesh=assert(D.Grid("Game/assets/images/ui/chapter-coast.jpg",cols,rows))
    local corner=mesh:getPos(1,1)
    local scale
    local function fit()
        local view=D.View.size
        local uiScale=math.min(view.width/960,view.height/540)
        if uiScale<=0 then return end
        scale=math.max((view.width+4)/(uiScale*2*math.abs(corner.x)),
            (view.height+4)/(uiScale*2*math.abs(corner.y)))
        mesh.scaleX,mesh.scaleY=scale,scale
    end
    mesh.position=V(480,270);mesh:addTo(parent);fit()
    local active={}
    for j=2,rows do
        for i=2,cols do
            local x,y=(i-1)*960/cols,(j-1)*540/rows
            local sky=smooth((boundary(skyline,x)-y-10)/30)
            -- Keep the sun and its rim fixed.
            sky=sky*smooth((math.sqrt((x-477)^2+(y-178)^2)-24)/27)
            local sea=0
            for _,zone in ipairs(waterPatches) do sea=math.max(sea,patch(x,y,table.unpack(zone))) end
            local boat=smooth((42-math.abs(x-413))/12)*smooth((40-math.abs(y-286))/12)
            -- A moving vertex affects all four adjacent 10px cells. Pin the
            -- complete foothill strip, including a cell beyond the waterline.
            if x>=335 and x<=475 and y>=154 and y<=262 then
                sky,sea,boat=0,0,0
            end
            local edge=smooth(math.min(x,960-x,y,540-y)/20)
            if sky+sea+boat>0 then
                local pt=mesh:getPos(i,j)
                active[#active+1]={i,j,pt.x,pt.y,sky*edge,sea*(1-boat)*edge,boat,x*.023+y*.09,x*.003+y*.013}
            end
        end
    end
    local elapsed,last=0,-1
    mesh:schedule(function(dt)
        fit()
        if not scale then return false end
        elapsed=elapsed+dt
        local frame=math.floor(elapsed*30)
        if frame==last then return false end
        last=frame
        local drift=5.5*math.sin(elapsed*.60)
        local bob=1.8*math.sin(elapsed*2.2)
        for _,a in ipairs(active) do
            local wave=math.sin(a[8]-elapsed*2.4)
            local cloud=math.sin(elapsed*.48+a[9])-math.sin(a[9])
            local dx=a[5]*7*cloud+a[6]*2.7*wave+a[7]*drift
            local dy=a[5]*.8*cloud+a[6]*1.3*math.cos(a[8]-elapsed*2.4)+a[7]*bob
            mesh:setPos(a[1],a[2],V(a[3]+dx/scale,a[4]+dy/scale))
        end
        return false
    end)
    return mesh
end
