local Focus = {}
local arrows = {left={-1,0},right={1,0},up={0,1},down={0,-1}}

Focus.wasd = {w=arrows.up,s=arrows.down,a=arrows.left,d=arrows.right}

function Focus.new(root, default, horizontalCycle, directions)
    local selected = default
    local actions = {}

    local function collect(node, items)
        if not node.visible then return end
        if node.touchEnabled or actions[node] then
            local center=node:convertToWorldSpace(Dora.Vec2(node.width/2,node.height/2))
            items[#items+1]={node=node,x=center.x,y=center.y,order=#items+1}
        end
        node:eachChild(function(child) collect(child,items);return false end)
    end

    local function choices()
        local items={}
        collect(root,items)
        local current, fallback
        for _, item in ipairs(items) do
            if item.node==selected then current=item end
            if item.node==default then fallback=item end
        end
        if not current then
            table.sort(items,function(a,b)
                if a.y~=b.y then return a.y>b.y end
                if a.x~=b.x then return a.x<b.x end
                return a.order<b.order
            end)
            current=fallback or items[1]
            selected=current and current.node or nil
        end
        return items,current
    end

    local function nav(dx,dy)
        local items,current=choices()
        if not current then return false end
        if horizontalCycle and dx~=0 then
            table.sort(items,function(a,b)
                if a.x~=b.x then return a.x<b.x end
                if a.y~=b.y then return a.y>b.y end
                return a.order<b.order
            end)
            for i,item in ipairs(items) do
                if item==current then selected=items[(i-1+dx)%#items+1].node;break end
            end
            return true
        end
        local nearest, score = nil, math.huge
        for _, item in ipairs(items) do
            local x,y=item.x-current.x,item.y-current.y
            local forward=x*dx+y*dy
            if forward>.1 then
                local side=math.abs(x*dy-y*dx)
                local distance=forward+2*side+side*side/(forward+1)
                if distance<score then nearest,score=item,distance end
            end
        end
        if nearest then selected=nearest.node end
        return true
    end

    local function confirm()
        local _, current=choices()
        if not current then return false end
        local node=current.node
        if actions[node] then actions[node]() else node:emit("Tapped") end
        return true
    end

    return {
        add=function(node,action) actions[node]=action end,
        reset=function() selected=default end,
        current=function() local _,item=choices();return item and item.node end,
        nav=nav,
        confirm=confirm,
        key=function(key)
            key=key:lower()
            local arrow=(directions or arrows)[key]
            if arrow then return nav(arrow[1],arrow[2]) end
            if key=="enter" or key=="return" then return confirm() end
            return false
        end,
    }
end

function Focus.paint(label, focused, normal, baseScale)
    local scale=(baseScale or 1)*(focused and 1.06 or 1)
    label.scaleX,label.scaleY=scale,scale
    label.color3=Dora.Color3(focused and 0xffc565 or normal)
end

return Focus
