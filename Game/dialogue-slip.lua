local D,V=Dora,Dora.Vec2
local M={width=214,height=30}
    function M.new(layer,x,choiceY,title)
        local choiceW,choiceH=M.width,M.height
        local n=D.DrawNode();n.position=V(x,choiceY);n:addTo(layer)
        local function strip(y,w,h,margin,tint)
            n:drawPolygon({V(margin,y+h/2),V(margin+6,y),V(w-6,y),V(w,y+h/2),V(w-6,y+h),V(margin+6,y+h)},D.Color(tint))
        end
        strip(-2,choiceW,choiceH,0,0xbb111b1a)
        strip(0,choiceW,choiceH,0,0xff9d7849)
        strip(1,choiceW-1,choiceH-2,1,0xffecdbb4)
        local cy=choiceH/2
        n:drawPolygon({V(12,cy),V(18,cy-6),V(24,cy),V(18,cy+6)},D.Color(0xff9e4936))
        n:drawSegment(V(16,cy),V(20,cy),.8,D.Color(0xfff7dec1))
        local text=D.Label("Game/assets/fonts/sarasa-mono-sc-regular.ttf",17)
        text.text=title;text.color3=D.Color3(0x362c24);text.position=V(choiceW/2,cy);text:addTo(n)
        local scale=math.min(1,(choiceW-62)/math.max(text.width,1))
        text.scaleX,text.scaleY=scale,scale
        return n
    end
return M
