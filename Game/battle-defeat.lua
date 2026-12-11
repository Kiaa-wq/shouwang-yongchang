local D,V=Dora,Dora.Vec2
local slip=require("Game.dialogue-slip")
local M={}

function M.menu(parent,retreat,retry)
    local layer=D.Node()
    layer:addTo(parent,120);layer.visible=false
    local actions={retreat,retry}
    local selected=2
    local buttons={}
    local function choose(i)
        if not layer.visible or require("Game.tide-transition").busy() then return end
        layer.visible=false
        require("Game.tide-transition").play(actions[i])
    end
    for i,title in ipairs({"返回城镇 [T]","重新挑战 [R]"}) do
        local x=250+(i-1)*246
        buttons[i]=slip.new(layer,x,305,title)
        local hit=D.Node();hit.size=D.Size(slip.width,slip.height)
        hit.position=V(x+slip.width/2,305+slip.height/2)
        hit:addTo(layer);hit.touchEnabled=true
        hit:slot("Tapped",function() choose(i) end)
    end
    return {
        show=function(visible)
            if not visible then selected=2 end
            layer.visible=visible
            for i,b in ipairs(buttons) do b.opacity=i==selected and 1 or .82 end
        end,
        key=function(k)
            if k=="a" or k=="left" then selected=1
            elseif k=="d" or k=="right" then selected=2
            elseif k=="t" then choose(1)
            elseif k=="r" then choose(2)
            elseif k=="return" or k=="enter" then choose(selected) end
        end
    }
end

function M.town(session,rejoin)
    session=session or {choices={},outcomes={}}
    session.townVitals=nil
    require("Game.story-town")(1,rejoin,session,false,true)
end
return M
