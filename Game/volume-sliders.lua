local D,V=Dora,Dora.Vec2
local audio=require("Game.audio-settings")
local skin=require("Game.endless-ui-skin")

return function(parent,left,right,y,width)
    local root=D.Node();root:addTo(parent)
    local paints={}
    local function slider(channel,caption,x)
        skin.label(root,caption,x,y,14,0x513a2a).anchor=V(0,.5)
        local value=skin.label(root,"",x+width+119,y,13,0x553a25)
        value.anchor=V(1,.5)
        local track=D.Node();track.size=D.Size(width+20,28)
        track.position=V(x+66+width/2,y);track:addTo(root)
        track.touchEnabled,track.swallowTouches=true,true
        local ink=D.DrawNode();ink:addTo(track)
        local function paint()
            local percent=audio.get(channel)
            local tip=10+width*percent/100
            ink:clear()
            ink:drawSegment(V(10,14),V(10+width,14),2,D.Color(0xff9d896a))
            if percent>0 then ink:drawSegment(V(10,14),V(tip,14),2,D.Color(0xff965736)) end
            ink:drawDot(V(tip,14),5.5,D.Color(0xff65432c))
            ink:drawDot(V(tip,14),3.5,D.Color(0xffffd99b))
            value.text=percent.."%"
        end
        local function adjust(touch)
            audio.set(channel,(touch.location.x-10)*100/width)
            paint()
        end
        track:slot("TapBegan",adjust)
        track:slot("TapMoved",adjust)
        track:slot("TapEnded",function()
            audio.save()
            if channel=="effects" then audio.effect("menu-confirm") end
        end)
        paints[#paints+1]=paint
        paint()
    end
    slider("music","背景音乐",left)
    slider("effects","游戏音效",right)
    return {node=root,refresh=function() for _,paint in ipairs(paints) do paint() end end}
end
