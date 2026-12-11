local D=Dora
local cfg=require("Game.wind-arrow-style")
local folder="Game/assets/images/effects/bow/"
local W,H=224,168
local size=D.Size(W,H)
local defs={
    BowChargeGlow={0,16}, BowstringEnergy={1,16},
    GatheringWind={0,8}, ReleaseFlash={1,8,60/W}, ReleaseShockRing={2,8},
    ArrowEnergy={3,8,204/W}, ArrowTrail={4,8,204/W}, WindParticles={5,1}, ArrowHitBurst={6,12}
}
local function clamp(x) return math.max(0,math.min(1,x)) end
local function usesBowPose(kind) return kind=="BowChargeGlow" or kind=="BowstringEnergy" end
local cells={}
for kind,def in pairs(defs) do
    local row={}
    cells[kind]=row
    local poses=usesBowPose(kind)
    for i=0,(poses and 32 or def[2])-1 do
        local y=def[1]+(poses and 2*(i//16) or 0)
        row[i]=D.Rect((i%def[2])*W,y*H,W,H)
    end
end

return function(root)
    local fx={}
    local pool={draw={},wind={}}
    local pose,shots,events={},{},{}
    local serial,epoch=0,0
    local function take(kind)
        local draw=usesBowPose(kind)
        local bank=draw and pool.draw or pool.wind
        local sp=table.remove(bank)
        if not sp then
            sp=assert(D.Sprite(folder..(draw and "bow-draw.png" or "wind-arrow.png")))
            sp:addTo(root)
        end
        sp.anchor=D.Vec2(defs[kind][3] or .5,.5)
        sp.order=kind=="ArrowTrail" and 13 or kind=="ArrowEnergy" and 15 or 18
        sp.tag="bow-j-"..kind
        return sp
    end
    local function recycle(sp,draw)
        local bank=draw and pool.draw or pool.wind
        sp.visible=false
        if #bank<80 then bank[#bank+1]=sp else sp:removeFromParent() end
    end
    local function paint(sp,kind,index,x,y,w,h,strength,angle)
        sp.textureRect=cells[kind][index];sp.size=size
        sp.x,sp.y=x,y;sp.scaleX,sp.scaleY=w/W,h/H
        sp.angle=angle or 0
        sp.opacity=clamp(strength*cfg[kind].brightness)
        sp.visible=sp.opacity>.004
    end
    local function emit(kind,x,y,dir,time,strength,vx,vy,angle)
        events[#events+1]={kind=kind,sp=take(kind),x=x,y=y,dir=dir,start=time,
            strength=strength or 1,vx=vx or 0,vy=vy or 0,angle=angle or 0}
    end
    local function sparks(x,y,dir,time,count,radial)
        local speed=cfg.WindParticles.speed
        for i=1,count do
            serial=serial+1
            local a=radial and serial*2.39996 or math.sin(serial*2.39996)*1.26
            local v=speed*(.4+.72*math.sin(serial*2.05)^2)
            emit("WindParticles",x+dir*3*math.cos(a),y+3*math.sin(a),dir,time,.42+.54*math.cos(serial)^2,
                dir*v*math.cos(a),v*math.sin(a),-dir*math.deg(a))
        end
    end
    function fx.active(a)
        return a.w==1 and a.state=="light" and not a.afterFlipShot
            and (a.weaponAction=="attack" or a.weaponAction=="air")
    end
    function fx.projectile(b)
        if b.windVisualReady then return end
        b.windVisualReady=true
        b.windArrow=true
        local c=cfg.ArrowEnergy
        b.sprite.scaleX=b.sprite.scaleX*c.bodyScale
        b.sprite.scaleY=b.sprite.scaleY*c.bodyScale
        b.sprite.order=16
    end
    function fx.release(b,time)
        fx.projectile(b)
        emit("ReleaseFlash",b.x,b.y,b.dir,time)
        emit("ReleaseShockRing",b.x,b.y,b.dir,time,1,b.dir*45)
        emit("ReleaseShockRing",b.x,b.y,b.dir,time+cfg.ReleaseShockRing.delay,.54,b.dir*87)
        emit("GatheringWind",b.x,b.y,b.dir,time,.85,b.dir*90)
        sparks(b.x,b.y,b.dir,time,cfg.WindParticles.count,false)
        return cfg.shake
    end
    function fx.hit(b,x,y,time)
        if not b.windArrow then return end
        emit("ArrowHitBurst",x,y,b.dir,time)
        emit("ReleaseShockRing",x,y,b.dir,time+.016,.88,b.dir*64)
        emit("ReleaseFlash",x,y,b.dir,time+.017,.65,b.dir*90)
        sparks(x,y,b.dir,time,cfg.WindParticles.hitCount,true)
        return not (b.martialSource or b.extraArrow) and cfg.impactShake or nil
    end
    local function held(kind)
        if not pose[kind] then pose[kind]=take(kind) end
        return pose[kind]
    end
    function fx.drawPose(a,sprite,cel,time)
        if not fx.active(a) or not sprite or not cel then
            for _,sp in pairs(pose) do sp.visible=false end
            return
        end
        local air=a.weaponAction=="air"
        local offset=a.t-a.shotWind
        local q=clamp(a.t/a.shotWind)
        local glow=offset<0 and (.035+.965*q^1.65) or .44*clamp(1-offset/cfg.BowChargeGlow.afterglow)^2
        local tension=offset<0 and (.018+.982*q^1.8) or .70*clamp(1-offset/cfg.BowstringEnergy.echo)^2
        local sx,sy=sprite.scaleX,sprite.scaleY
        -- Both pose strips are cropped from (160,152) in a 512 x 384 cel, feet at y=376.
        local cx,cy=sprite.x+16*sx,sprite.y+140*sy
        local index=cel+(air and 16 or 0)
        for _,kind in ipairs({"BowChargeGlow","BowstringEnergy"}) do
            local scale=cfg[kind].scale
            paint(held(kind),kind,index,cx,cy,W*sx*scale,H*sy*scale,
                kind=="BowChargeGlow" and glow or tension)
        end
    end
    function fx.render(bullets,time,front)
        epoch=epoch+1
        for _,b in ipairs(bullets) do
            if b.windArrow and not b.awaitingPose then
                local r=shots[b]
                if not r then
                    r={energy=take("ArrowEnergy"),trail=take("ArrowTrail"),nextSpark=.04}
                    shots[b]=r
                end
                r.seen=epoch
                local age=b.flight or 0
                local angle=-math.deg(math.atan(b.vy,b.v))
                local trail,energy=cfg.ArrowTrail,cfg.ArrowEnergy
                local grow=clamp(age/trail.growTime)
                paint(r.trail,"ArrowTrail",math.floor(age*8*trail.cycles)%8,b.x,b.y,
                    trail.width*(.26+.74*grow),trail.height*(.55+.45*grow),1,angle)
                paint(r.energy,"ArrowEnergy",math.floor(age*8*energy.cycles)%8,b.x,b.y,
                    energy.width,energy.height,.8+.2*grow,angle)
                if age>=r.nextSpark and cfg.WindParticles.flightInterval>0 then
                    local side=math.sin(age*72)
                    emit("WindParticles",b.x-b.dir*29,b.y+side*6,b.dir,time,.47,
                        -b.dir*59,side*38,b.dir*side*13)
                    r.nextSpark=age+cfg.WindParticles.flightInterval
                end
            end
        end
        for b,r in pairs(shots) do
            if r.seen~=epoch then recycle(r.energy);recycle(r.trail);shots[b]=nil end
        end
        for i=#events,1,-1 do
            local e=events[i]
            local c=cfg[e.kind]
            local dt=time-e.start
            local t=dt/c.duration
            if t>=1 then
                recycle(e.sp);table.remove(events,i)
            elseif t<0 then e.sp.visible=false
            else
                local k=e.kind
                local scale=1
                if k=="ReleaseShockRing" then scale=.21+1.04*t^.58
                elseif k=="ArrowHitBurst" or k=="ReleaseFlash" then scale=.74+.36*clamp(t/.23)
                elseif k=="GatheringWind" then scale=.8+.6*t
                elseif k=="WindParticles" then scale=e.strength*(1.12-.38*t) end
                if k=="ArrowHitBurst" then e.sp.order=front or 31 end
                local cell=math.min(defs[k][2]-1,math.floor(t*defs[k][2]))
                paint(e.sp,k,cell,e.x+e.vx*dt,e.y+e.vy*dt,c.width*e.dir*scale,
                    c.height*scale,e.strength*(1-t*t),e.angle)
            end
        end
    end
    function fx.reset()
        for k,sp in pairs(pose) do recycle(sp,usesBowPose(k)) end
        for _,r in pairs(shots) do recycle(r.energy);recycle(r.trail) end
        for _,e in ipairs(events) do recycle(e.sp) end
        pose,shots,events={},{},{}
    end
    return fx
end
