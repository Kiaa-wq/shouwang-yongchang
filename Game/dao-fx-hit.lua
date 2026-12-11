local frames=require("Game.dao-fx-frames")
return function(actor,targets,damage,key,cel,s,hits,power,track)
    local rows=(track or frames)[key][cel+1]
    if not rows or not hits then return end
    local rowHeight=(key=="charge-cut-triple/cuts" or key=="charge-cut-triple/finisher") and 2 or 4
    local originX=s.x-s.anchor.x*s.width*s.scaleX
    local top=s.y+(1-s.anchor.y)*s.height*s.scaleY-90
    for _,v in ipairs(targets) do
        if v.hp>0 and not hits[v] then
            local base=v.leapHeight or v.alt or 0
            for i=1,#rows,3 do
                local y=top-rows[i]*s.scaleY
                if y>=base+15 and y-rowHeight*s.scaleY<=base+94 then
                    local a=originX+rows[i+1]*s.scaleX
                    local b=originX+rows[i+2]*s.scaleX
                    local left,right=math.min(a,b),math.max(a,b)
                    if left<=v.x+13 and right>=v.x-13 then
                        actor.contactX=math.max(left,math.min(right,v.x))
                        actor.contactHeight=math.min(y,base+94)
                        hits[v]=actor.t
                        damage(v,actor,power)
                        break
                    end
                end
            end
        end
    end
end
