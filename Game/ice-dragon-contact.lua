local style=require("Game.ice-dragon-style")
local contours=require("Game.ice-dragon-contours")
local pose=require("Game.ice-dragon-pose")

-- Clip a transformed strip's centre line to the same hurtbox as the physical spear.
local function clip(start,delta,low,high,t0,t1)
    if math.abs(delta)<.00001 then
        if start<low or start>high then return 1,0 end
        return t0,t1
    end
    local a,b=(low-start)/delta,(high-start)/delta
    return math.max(t0,math.min(a,b)),math.min(t1,math.max(a,b))
end

local function touch(rows,alpha,layer,cel,index,scale,actor,v)
    if alpha*255<32 then return end
    local ox,oy=pose.offset(layer,cel,index)
    local s=scale*layer.scale
    local angle=math.rad(-layer.angle)
    local c,sn=math.cos(angle)*s,math.sin(angle)*s
    local vx=(v.x-actor.x)*actor.dir-ox*scale
    local vy=(v.leapHeight or v.alt or 0)-(actor.alt or 0)-oy*scale
    for i=1,#rows,4 do
        if rows[i+3]*alpha>=32 then
            local y,l,r=rows[i],rows[i+1],rows[i+2]
            local x0,y0=l*c-y*sn,l*sn+y*c
            local dx,dy=(r-l)*c,(r-l)*sn
            local a,b=clip(x0,dx,vx-13,vx+13,0,1)
            if a<=b then
                a,b=clip(y0,dy,vy+15,vy+94,a,b)
                if a<=b then
                    local t=(a+b)*.5
                    return actor.x+actor.dir*(ox*scale+x0+t*dx),(actor.alt or 0)+oy*scale+y0+t*dy
                end
            end
        end
    end
end

return function(actor,targets,damage,power,scale)
    local phase=actor.t/actor.move.time
    if phase>=1 then return end
    local cel=math.min(7,math.floor(phase*8))
    for _,v in ipairs(targets) do
        if v.hp>0 and not actor.hit[v] then
            for _,layer in ipairs(style.layers) do
                local track=contours[layer.file]
                if track then
                    local index,blend,alpha=pose.frame(layer,phase)
                    if index then
                        local blending=layer.smooth and index>0 and blend<1
                        local x,y=touch(track[index+1],blending and alpha*blend or alpha,layer,cel,index,scale,actor,v)
                        if not x and blending then
                            x,y=touch(track[index],alpha*(1-blend),layer,cel,index-1,scale,actor,v)
                        end
                        if x then
                            actor.contactX,actor.contactHeight,actor.strikeSlope=x,y,0
                            actor.hit[v]=actor.t
                            damage(v,actor,power)
                            break
                        end
                    end
                end
            end
        end
    end
end
