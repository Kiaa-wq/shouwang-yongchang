local balance=require("Game.combat-balance")
local ai=require("Game.raider")
local Crossbow=require("Game.endless-crossbowman")
local Duel=require("Game.endless-dual-saber")
local Porter=require("Game.endless-porter")
local R={}
local cellSize=Dora.Size(192,160)
local function page(kind,row)
    if kind=="gun" and row<=3 then return "Game/assets/images/characters/raider/hd/gun/movement-volley.png" end
    return "Game/assets/images/characters/raider/hd/"..kind.."/"..row..".png"
end
local kinds={
    saber=4,bow=1,gun=6,boss=4
}
function R.spawn(root,kind,x)
    local footman=kind=="shield_footman"
    local spearman=kind=="bamboo_spear"
    local crossbow=kind=="crossbowman"
    if crossbow then kind="bow" end
    local duelist=kind=="twin_saber"
    local porter=kind=="mountain_porter"
    if footman or spearman or duelist or porter then kind="saber" end
    local weapon=assert(kinds[kind])
    local s=assert(Dora.Sprite(porter and Porter.art or duelist and Duel.art or crossbow and Crossbow.art or footman and require("Game.endless-shield-footman").art or spearman and require("Game.endless-bamboo-spear").art or page(kind,0)))
    s.anchor=Dora.Vec2(.5,6/160)
    s:addTo(root)
    local health=kind=="boss" and balance.health*2 or balance.health
    if porter then health=math.floor(health*1.4+.5) end
    local enemy={porter=porter,duelist=duelist,crossbow=crossbow,footman=footman,spearman=spearman,raider=true,artRow=0,kind=kind,x=x,dir=-1,w=weapon,hp=health,maxhp=health,
        t=0,state="idle",step=0,alt=0,boss=kind=="boss",sprite=s}
    if kind~="boss" and kind~="saber" then enemy.ranged=weapon end
    R.draw(enemy)
    return enemy
end
-- Keep the original page numbers for the equipped raider actions.
local rows={idle=0,walk=1,run=2,attack=3,runAttack=6,
    special=7,jumpAttack=8,hop=9,jump=10,guard=11,hurt=13,down=14,dodge=15}
local ranged=require("Game.ranged-raider").types
local function actionPhase(a)
    if a.state=="down" then return "down",a.t/.8 end
    if a.state=="hurt" then return "hurt",a.t/math.max(.01,a.t+(a.stunLeft or 0)) end
    if a.state=="volley" then return "attack",a.t/ranged[a.ranged].duration end
    if a.state=="attack" then
        if a.leap then return "jumpAttack",a.t/.95 end
        if a.pattern=="dash" then return "runAttack",.25+.75*a.beat/.43 end
        return a.cutIndex==2 and "special" or "attack",a.t/.8
    end
    if a.state=="guard" and a.pattern then
        if a.pattern=="low" and a.beat>=.48 then
            return "runAttack",.25*(a.beat-.48)/.16
        end
        return "guard",math.min(.65,a.beat/.5)
    end
    if a.state=="walk" then
        local running=a.route=="run" or a.route=="retreat" or a.boss
        return running and "run" or "walk",a.step%1
    end
    if rows[a.state] then
        return a.state,a.state=="idle" and (a.t/1.2)%1 or a.t/.8
    end
    return "idle",(a.t/1.2)%1
end
function R.draw(a)
    if a.porter then Porter.draw(a);return end
    if a.duelist then Duel.draw(a);return end
    if a.crossbow then Crossbow.draw(a);return end
    if a.spearman then require("Game.endless-bamboo-spear").draw(a);return end
    if a.footman then require("Game.endless-shield-footman").draw(a);return end
    local action,phase=actionPhase(a)
    local frame=math.min(15,math.max(0,math.floor(phase*16)))
    if a.kind=="gun" and action=="hurt" then
        -- The clean recoil poses span cells 3 through 9. Play back to the braced stance on recovery.
        local recoil=1-math.abs(2*math.min(1,math.max(0,phase))-1)
        frame=3+math.floor(6*recoil+.5)
    end
    local s=a.sprite
    local row=rows[action]
    local shared=a.kind=="gun" and row<=3
    if a.artRow~=row and not (shared and a.artRow<=3) then
        local nextSprite=assert(Dora.Sprite(page(a.kind,row)))
        nextSprite.anchor=s.anchor
        nextSprite:addTo(s.parent,s.order)
        s:removeFromParent()
        s=nextSprite
        a.sprite=s
    end
    a.artRow=row
    s.textureRect=Dora.Rect(frame%8*384,frame//8*320+(shared and row*640 or 0),384,320)
    s.size=cellSize
    local x,y=a.x,90+(a.leapHeight or 0)
    if action=="jumpAttack" and a.leap then
        -- The AI already moves the actor. Remove the translation baked into these cels.
        local k=frame<=3 and 1 or frame<=9 and 2 or 3
        local times={0,3,9,15}
        local t=(frame-times[k])/(times[k+1]-times[k])
        local dx,dy={0,5,15,25},{0,12,30,0}
        x=x-a.dir*(dx[k]+(dx[k+1]-dx[k])*t)
        y=y-(dy[k]+(dy[k+1]-dy[k])*t)
    end
    s.position=Dora.Vec2(x,y)
    s.scaleX=a.dir;s.scaleY=1
    s.visible=not a.intro
end
function R.clear(foes)
    for _,a in ipairs(foes or {}) do if a.sprite then a.sprite:removeFromParent() end end
end
function R.shooter(root,shots,weapons,art,sound)
    return function(a,x,y)
        local id=a.ranged
        local w=weapons[id]
        local img=art[id]
        local sprite=assert(Dora.Sprite("Game/assets/images/equipment/"..img[1]..".png"))
        sprite:addTo(root);sprite.anchor=Dora.Vec2(.95,.5)
        sprite.scaleX=(a.crossbow and 29 or img[2])/sprite.width;sprite.scaleY=sprite.scaleX*a.dir
        shots[#shots+1]={enemy=true,endlessAttack=a.endlessAttack,sprite=sprite,w=id,x=x,y=y,origin=a.crossbow and a.x or nil,
            crossbow=a.crossbow,v=a.dir*(a.crossbow and Crossbow.speed or w.shot),vy=0,
            gravity=a.crossbow and Crossbow.gravity or id==1 and 82 or 0,range=a.crossbow and Crossbow.range or w.reach,power=w.power,dir=a.dir}
        sound(({[1]="bow-shoot-real",[6]="gun-shot-real"})[id])
    end
end
R.hit=ai.hit
R.update=ai.update
return R
