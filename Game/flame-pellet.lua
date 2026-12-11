local D=Dora
local cfg=require("Game.flame-pellet-style")
local path="Game/assets/images/effects/handgonne/flame-pellet.png"
local rows={MuzzleFlash=0,ShockRing=1,BulletVisual=2,FlameTrail=3,EmberParticles=4,GunSmoke=5,HitExplosion=6,PressureWave=7,FireWrap=8}
local W,H=192,144
local rects={}
for kind,row in pairs(rows) do
    rects[kind]={}
    for n=0,7 do rects[kind][n]=D.Rect(n*W,row*H,W,H) end
end
local function clamp(x) return math.max(0,math.min(1,x)) end

return function(root)
    local pool,events,rounds={},{},{}
    local heat,serial,drawId=nil,0,0
    local warmSparks={}
    local size=D.Size(W,H)
    local function take(kind)
        local sp=table.remove(pool) or assert(D.Sprite(path))
        if not sp.parent then sp:addTo(root) end
        sp.tag="fire-j-"..kind
        sp.anchor=D.Vec2(kind=="MuzzleFlash" and 22/W or kind=="FlameTrail" and 177/W or kind=="FireWrap" and 160/W or .5,.5)
        sp.order=kind=="HitExplosion" and 31 or kind=="GunSmoke" and 2
            or kind=="MuzzleFlash" and 20 or kind=="BulletVisual" and 19 or kind=="FireWrap" and 15 or 16
        return sp
    end
    local function recycle(sp)
        sp.visible=false
        if #pool<48 then pool[#pool+1]=sp else sp:removeFromParent() end
    end
    local function draw(sp,kind,frame,x,y,w,h,opacity,angle)
        sp.textureRect=rects[kind][frame];sp.size=size
        sp.x,sp.y=x,y;sp.scaleX=w/W;sp.scaleY=h/H
        sp.angle=angle or 0;sp.opacity=clamp(opacity);sp.visible=opacity>.001
    end
    local function emit(kind,x,y,dir,clock,strength,dx,dy,tilt,life)
        events[#events+1]={kind=kind,sp=take(kind),x=x,y=y,dir=dir,born=clock,
            strength=strength or 1,vx=dx or 0,vy=dy or 0,angle=tilt or 0,life=life or cfg[kind].duration}
    end
    local function sparks(x,y,dir,clock,count,radial)
        for i=1,count do
            serial=serial+1
            local a=radial and serial*2.4 or 1.1*math.sin(serial*2.4)
            local v=cfg.EmberParticles.speed*(.5+.5*math.sin(serial*3.43)^2)
            emit("EmberParticles",x,y,dir,clock,.6+.4*math.cos(serial)^2,
                dir*v*math.cos(a),v*math.sin(a),-dir*math.deg(a))
        end
    end
    local fx={}
    function fx.active(actor)
        return actor.w==6 and actor.state=="light"
            and (actor.weaponAction=="attack" or actor.weaponAction=="air")
    end
    function fx.projectile(b)
        if b.flameShot then return end
        b.flameShot=true
        b.flameDiameter=math.abs(b.sprite.width*b.sprite.scaleX)
        b.sprite.scaleX=b.sprite.scaleX*cfg.BulletVisual.size
        b.sprite.scaleY=b.sprite.scaleY*cfg.BulletVisual.size
        b.sprite.order=18
    end
    function fx.release(b,clock,floor)
        fx.projectile(b)
        emit("MuzzleFlash",b.x,b.y,b.dir,clock)
        emit("ShockRing",b.x+3*b.dir,b.y,b.dir,clock,1,35*b.dir)
        emit("PressureWave",b.x+4*b.dir,b.y,b.dir,clock+cfg.PressureWave.delay,.88,85*b.dir)
        sparks(b.x,b.y,b.dir,clock,cfg.EmberParticles.count,false)
        emit("GunSmoke",b.x,b.y,b.dir,clock,1,20*b.dir,27)
        emit("GunSmoke",b.x,b.y,b.dir,clock+.14,.58,13*b.dir,18)
        if floor then emit("GunSmoke",b.x-18*b.dir,floor+2,b.dir,clock,.55,-75*b.dir,8,0,.25) end
        return cfg.shake
    end
    function fx.impact(b,x,y,clock)
        if not b.flameShot then return end
        emit("HitExplosion",x,y,b.dir,clock)
        emit("ShockRing",x,y,b.dir,clock,1,0,0,0)
        events[#events].radial=true
        emit("PressureWave",x,y,b.dir,clock+cfg.PressureWave.delay,.92)
        events[#events].radial=true
        sparks(x,y,b.dir,clock,cfg.EmberParticles.impactCount,true)
        emit("GunSmoke",x,y,b.dir,clock,.78,14*b.dir,29)
        return not b.martialSource and cfg.impactShake or nil
    end
    function fx.warm(x,y,dir,phase)
        if not heat then heat=take("MuzzleFlash") end
        draw(heat,"MuzzleFlash",0,x,y,dir*(4+10*phase),5+7*phase,.22+.54*phase,0)
        for i=1,math.min(2,cfg.EmberParticles.count) do
            local q=(phase*1.8+i*.46)%1
            if not warmSparks[i] then warmSparks[i]=take("EmberParticles") end
            draw(warmSparks[i],"EmberParticles",0,x+dir*(2+9*q),y+q*(i==1 and 5 or -3),
                dir*6,6,.7*phase*math.sin(math.pi*q))
        end
    end
    function fx.beginFrame()
        if heat then heat.visible=false end
        for _,sp in ipairs(warmSparks) do sp.visible=false end
    end
    function fx.render(shots,clock,impactOrder)
        drawId=drawId+1
        for _,b in ipairs(shots) do
            if b.flameShot then
                local r=rounds[b]
                if not r then
                    r={rim=take("BulletVisual"),tail=take("FlameTrail"),wrap=take("FireWrap"),nextSpark=.018}
                    rounds[b]=r
                end
                r.seen=drawId
                local age=b.flight or 0
                local frame=math.floor(age*8*cfg.FlameTrail.cycles)%8
                local diameter=b.flameDiameter*cfg.BulletVisual.size
                local tilt=math.atan(b.vy*b.dir,math.abs(b.v))
                local ux,uy=b.dir*math.cos(tilt),b.dir*math.sin(tilt)
                local angle=-math.deg(tilt)
                local center,cy=b.x-ux*.45*diameter,b.y-uy*.45*diameter
                draw(r.rim,"BulletVisual",frame,center,cy,b.dir*diameter*2.18,
                    diameter*1.65,cfg.BulletVisual.brightness,angle)
                local growth=clamp(age/cfg.FlameTrail.growTime)
                draw(r.wrap,"FireWrap",math.floor(age*8*cfg.FireWrap.cycles)%8,
                    b.x,b.y,b.dir*cfg.FireWrap.width,cfg.FireWrap.height,cfg.FireWrap.brightness,angle)
                draw(r.tail,"FlameTrail",frame,center-ux*diameter*.20,cy-uy*diameter*.20,
                    b.dir*b.flameDiameter*cfg.FlameTrail.length*1.18*(.18+.82*growth),
                    b.flameDiameter*cfg.FlameTrail.width*1.7*(.48+.52*growth),cfg.FlameTrail.brightness,angle)
                if age>=r.nextSpark and cfg.EmberParticles.count>0 then
                    local side=math.sin(age*83)
                    emit("EmberParticles",center-ux*diameter,cy-uy*diameter+side*4,b.dir,clock,.68,
                        -95*b.dir,side*57,-b.dir*side*13,cfg.EmberParticles.flightDuration)
                    if age>.05 and frame%2==0 then
                        emit("GunSmoke",center-12*ux,cy-12*uy,b.dir,clock,.29,-82*b.dir,14,0,.14)
                    end
                    r.nextSpark=age+cfg.EmberParticles.flightInterval
                end
            end
        end
        for b,r in pairs(rounds) do
            if r.seen~=drawId then recycle(r.rim);recycle(r.tail);recycle(r.wrap);rounds[b]=nil end
        end
        for i=#events,1,-1 do
            local e=events[i]
            local dt=clock-e.born
            local t=dt/e.life
            if t>=1 then recycle(e.sp);table.remove(events,i)
            elseif t<0 then e.sp.visible=false
            else
                local k=e.kind
                local c=cfg[k]
                if k=="HitExplosion" then e.sp.order=impactOrder or 31 end
                local w,h=c.width or 1,c.height or 1
                local a=(1-t)*c.brightness
                if k=="ShockRing" or k=="PressureWave" then
                    local s=.30+.85*clamp(t*c.speed)^.55
                    if e.radial then w=cfg.HitExplosion.width*1.62;h=cfg.HitExplosion.height end
                    w=w*s;h=h*s
                    a=c.brightness*(1-t*t)*e.strength
                elseif k=="GunSmoke" then
                    local s=(.42+.72*t)*e.strength;w=w*s;h=h*s
                    a=a*clamp(t*9)*e.strength
                elseif k=="EmberParticles" then w=(7+12*e.strength)*c.size;h=14*c.size;a=a*e.strength
                else
                    local s
                    if k=="MuzzleFlash" then
                        s=.64+.48*clamp(t/.15)-.64*clamp((t-.26)/.74)
                    else
                        s=.82+.26*clamp(t/.22)-.16*clamp((t-.6)/.4)
                    end
                    w=w*s;h=h*s
                    a=c.brightness*(1-t^2)
                end
                draw(e.sp,k,math.min(7,math.floor(t*8)),e.x+e.vx*dt,e.y+e.vy*dt,
                    e.dir*w,h,a,e.angle)
            end
        end
    end
    function fx.reset()
        if heat then recycle(heat);heat=nil end
        for _,sp in ipairs(warmSparks) do recycle(sp) end
        warmSparks={}
        for _,e in ipairs(events) do recycle(e.sp) end
        for _,r in pairs(rounds) do recycle(r.rim);recycle(r.tail);recycle(r.wrap) end
        events,rounds={},{}
    end
    return fx
end
