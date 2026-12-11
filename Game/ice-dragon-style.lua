-- Eight keys follow the original lunge atlas. delay and duration are fractions of the move.
-- tint uses RGB; brightness/opacity are 0..1. Offsets are in source pixels (Y up).
-- "smooth" blends successive flow cels; the lance remains locked to the displayed weapon pose.
local function layer(file, order, smooth)
    return {file=file,order=order,smooth=smooth,scale=1,opacity=1,brightness=1,
        tint=0xffffff,delay=0,duration=1,speed=1,x=0,y=0,angle=0}
end

local impact=layer("impact-hit",31,false) -- Above ordinary impact ink (30), below HUD (100).
impact.scale=1.12
impact.duration=.19 -- World seconds after a confirmed hit.
return {
    layers={
        layer("ground",-6,true), layer("trail",-5,true), layer("wind",-4,true),
        layer("spine-new",-3,true), layer("crown-new",-2,true),
        layer("flakes",1,true), layer("lance",2,false), layer("embers",3,true)
    },
    impact=impact,
    particleDensity="normal", -- low, normal, high
    maxImpacts=6
}
