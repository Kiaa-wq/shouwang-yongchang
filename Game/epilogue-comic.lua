local D,V=Dora,Dora.Vec2

-- Points run round each panel from the lower left, in the reader's 960 x 540 canvas.
-- cropY is the fraction of the spare image height to cut from the top.
local panels={
    {points={V(16,151),V(500,151),V(580,522),V(16,522)},cropY=.40},
    {points={V(547,322),V(944,300),V(944,522),V(588,522)},cropY=.35},
    {points={V(509,151),V(944,151),V(944,291),V(545,313)},cropY=.78},
    {points={V(22,335),V(343,357),V(390,506),V(22,506)},cropY=.57},
    {points={V(48,139),V(399,139),V(343,349),V(48,328)},cropY=.73},
    {points={V(409,133),V(960,133),V(960,540),V(408,540),V(353,355)},cropY=.61},
}

local function addPanel(layer,index,reveal)
    local spec=panels[index]
    local left,right,bottom,top=960,0,540,0
    for _,pt in ipairs(spec.points) do
        left,right=math.min(left,pt.x),math.max(right,pt.x)
        bottom,top=math.min(bottom,pt.y),math.max(top,pt.y)
    end
    local parent=layer
    local wipe
    if reveal then
        wipe=D.DrawNode()
        parent=D.ClipNode(wipe)
        parent:addTo(layer)
    end
    local mask=D.DrawNode()
    mask:drawPolygon(spec.points,D.Color(0xffffffff))
    local clip=D.ClipNode(mask)
    clip:addTo(parent)
    local image=assert(D.Sprite("Game/assets/images/story/epilogue-"..index..".jpg"))
    local w,h=right-left,top-bottom
    local scale=math.max(w/image.width,h/image.height)
    local cropW,cropH=w/scale,h/scale
    image.textureRect=D.Rect((image.width-cropW)*.5,(image.height-cropH)*spec.cropY,cropW,cropH)
    image.size=D.Size(w,h)
    image.position=V(left+w/2,bottom+h/2)
    image:addTo(clip)

    local border=D.DrawNode()
    border:addTo(parent)
    for i,a in ipairs(spec.points) do
        local b=spec.points[i%#spec.points+1]
        border:drawSegment(a,b,1.35,D.Color(0xff332e2b))
    end
    if wipe then
        local finished=false
        return function(age)
            if finished then return end
            local t=math.min(1,age/.38)
            local edge=left-16+(w+34)*(1-(1-t)^2)
            wipe:clear()
            wipe:drawPolygon({V(left-24,bottom-3),V(edge,bottom-3),V(edge+11,top+3),V(left-24,top+3)},D.Color(0xffffffff))
            finished=t==1
        end
    end
end

return function(layer,panel,alreadyShown)
    local paper=assert(D.Sprite("Game/assets/images/ui/epilogue-paper.jpg"))
    paper.size=D.Size(960,540);paper.position=V(480,270);paper:addTo(layer)
    local first=panel<=3 and 1 or 4
    local reveal
    for i=first,panel do
        reveal=addPanel(layer,i,i==panel and not alreadyShown)
    end
    return reveal or function() end
end
