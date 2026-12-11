local D=Dora
local tips=require("Game.spear-tips").air
local layers={"echo","wings","shards","edge","flash"}
local path="Game/assets/images/characters/chen/spear/air-frost/split/"
return function()
    local sprites={}
    local ghosts={}
    local last
    local function clearGhosts()
        for i=#ghosts,1,-1 do ghosts[i].sprite:removeFromParent();ghosts[i]=nil end
        last=nil
    end
    return function(actor,body,cel,clock,active,contact)
        if not active then
            clearGhosts()
            for i=#sprites,1,-1 do sprites[i]:removeFromParent();sprites[i]=nil end
            return
        end
        if last and (last.actor~=actor or cel<last.cel or last.sx*body.scaleX<0) then clearGhosts() end
        local interval=actor.move.time/16
        if cel==15 then
            clearGhosts()
        else
            if last and last.cel~=cel and clock-last.time<interval*2 then
                local ghost
                if #ghosts==2 then ghost=table.remove(ghosts,1).sprite
                else
                    ghost=assert(D.Sprite(path.."shaft-continuous.png"))
                    ghost:addTo(body.parent)
                end
                ghost.anchor=body.anchor
                ghost.size=body.size
                ghost.textureRect=D.Rect(last.cel%4*512,last.cel//4*384,512,384)
                ghost.position=D.Vec2(last.x,last.y)
                ghost.scaleX,ghost.scaleY=last.sx,last.sy
                ghosts[#ghosts+1]={sprite=ghost,time=last.time,pose=last}
            end
            for j=#ghosts,1,-1 do
                local g=ghosts[j]
                local age=math.max(0,clock-g.time)/interval
                if age>=2 then g.sprite:removeFromParent();table.remove(ghosts,j)
                else
                    local pose=g.pose
                    local past,current=tips[pose.cel+1],tips[cel+1]
                    g.sprite.textureRect=D.Rect(cel%4*512,cel//4*384,512,384)
                    g.sprite.position=D.Vec2(pose.x+2*(past[1]-current[1])*body.scaleX,pose.y+2*(past[2]-current[2])*body.scaleY)
                    g.sprite.order=body.order+1
                    g.sprite.opacity=.55*(1-age/2)^.7*(cel==14 and .5 or 1)
                end
            end
            last={actor=actor,cel=cel,x=body.x,y=body.y,sx=body.scaleX,sy=body.scaleY,time=clock}
        end
        local tip=tips[cel+1]
        for i,name in ipairs(layers) do
            local s=sprites[i]
            if not s then
                s=assert(D.Sprite(path..name..".png"))
                s:addTo(body.parent)
                s.anchor=D.Vec2(150/448,175/300)
                sprites[i]=s
            end
            s.order=body.order+i+1
            s.textureRect=D.Rect(cel%4*448,cel//4*300,448,300)
            s.size=D.Size(448,300)
            s.scaleX,s.scaleY=body.scaleX,body.scaleY
            s.position=D.Vec2(body.x+2*tip[1]*body.scaleX,body.y+2*tip[2]*body.scaleY)
        end
        if contact then contact("air",cel,sprites[4]) end
        return sprites[4]
    end
end
