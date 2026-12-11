local D, V = Dora, Dora.Vec2
local Turn = {}
local active = false
local paper = "Game/assets/images/ui/endless/upgrade_cards/backgrounds/paper.png"
local columns, rows = 36, 3
local pi, sin, cos = math.pi, math.sin, math.cos
local shades = {}
for value=0,255 do shades[value]=D.Color(0xff000000+value*0x010101) end

function Turn.busy()
    return active
end

-- The screen is the face of a flexible leaf. Once a point passes the crest
-- of the bend its paper underside faces the reader instead.
function Turn.play(change, backward)
    if active then return false end
    local view = D.View.size
    local w, h = math.floor(view.width), math.floor(view.height)
    if w < 1 or h < 1 then if change then change() end; return true end
    active = true
    local snapshot = D.RenderTarget(w,h)
    snapshot.camera = D.Director.currentCamera
    snapshot:renderWithClear(D.Director.entry,D.Color(0xff27231e))

    local layer = D.Node()
    layer.size = D.Size(w,h)
    layer.touchEnabled, layer.swallowTouches = true, true
    layer:addTo(D.Director.entry,10000)
    local shadow = D.DrawNode()
    shadow:addTo(layer)
    local front = D.Grid(snapshot.texture,columns,rows)
    local back = D.Grid(paper,columns,rows)
    for _,mesh in ipairs({front,back}) do
        mesh.anchor = V(0,0)
        mesh:addTo(layer)
    end
    local rim = D.DrawNode()
    rim:addTo(layer,3)
    -- Grid rows run top to bottom. Vertices are placed in layer coordinates.
    local radius = w*.092
    local sign = backward and -1 or 1
    local function screenX(x)
        return backward and w-x or x
    end
    local function bend(u,fold)
        if u<=fold then return u,0 end
        local angle=math.min(pi,(u-fold)/radius)
        return fold+radius*sin(angle)-math.max(0,u-fold-pi*radius),angle
    end
    local function paint(t)
        local smooth=t*t*(3-2*t)
        local middle=w-(2*w+pi*radius)*smooth*.5
        local tilt=.048*w*sin(pi*t)
        shadow:clear()
        rim:clear()
        local viewport=D.View.size
        layer.scaleX,layer.scaleY=viewport.width/w,viewport.height/h
        local spread=w*.04*sin(pi*t)
        local edgeBottom=screenX(middle-tilt*.5+radius)
        local edgeTop=screenX(middle+tilt*.5+radius)
        if spread>1 then
            for i=0,6 do
                local a,b=sign*spread*i/7,sign*spread*(i+1)/7
                shadow:drawPolygon({V(edgeBottom+a,0),V(edgeBottom+b,0),V(edgeTop+b,h),V(edgeTop+a,h)},
                    D.Color(math.floor((1-i/7)^2*55)*0x1000000+0x352414))
            end
        end
        local lastEdge
        for j=0,rows do
            local y=1-j/rows
            local fold=middle+tilt*(y-.5)
            local crease=fold+radius*pi*.5
            local function point(x,angle)
                local lift=h*(.5-y)*.12*sin(angle)
                return V(screenX(x),y*h+lift)
            end
            local edgeX,edgeAngle=bend(w,fold)
            local edge=point(edgeX,edgeAngle)
            if lastEdge and edgeAngle>.12 and edge.x>=0 and edge.x<=w then
                rim:drawSegment(lastEdge,edge,2,D.Color(0xd8796448))
                rim:drawSegment(lastEdge,edge,.8,D.Color(0xfff3dfb5))
            end
            lastEdge=edge
            for i=0,columns do
                local u=(backward and columns-i or i)*w/columns
                local xf,af=bend(math.min(u,crease),fold)
                local xb,ab=bend(math.max(u,crease),fold)
                front:setPos(i+1,j+1,point(xf,af))
                back:setPos(i+1,j+1,point(xb,ab))
                front:setColor(i+1,j+1,shades[math.floor(255-58*(1-cos(af)))])
                back:setColor(i+1,j+1,shades[math.floor(204+45*math.abs(cos(ab)))])
            end
        end
    end
    paint(0)
    local elapsed=0
    layer:schedule(function(dt)
        if change then
            local switch=change
            change=nil
            switch()
        end
        elapsed=elapsed+dt
        local t=math.min(1,elapsed/.58)
        if t==1 then
            layer:removeFromParent()
            active=false
            return true
        end
        paint(t)
        return false
    end)
    return true
end
return Turn

