local D,V=Dora,Dora.Vec2
local Skin=require("Game.endless-ui-skin")
local Weapons=require("Game.endless-weapons")
local names=require("Game.endless-record").weapons
local assets="Game/assets/images/"
-- Show a close-up of the spearhead and enough of the blade to read at HUD size.
local weaponArt={
    [3]={"dropped/spear",.53,-32},[4]={"great-dao-bare",.12,-32},
    [1]={"dropped/bow",0,-34},[6]={"dropped/handgonne",0,-28},
}
local H={}
H.__index=H

local function caption(parent,text,x,y,size,color,anchor,title)
    local n=Skin.label(parent,text,x,y,size,color,title)
    n.anchor=V(anchor,.5);return n
end

function H.new(layer)
    local root=D.Node();root:addTo(layer,41)
    local self=setmetatable({root=root,slots={}},H)
    for i,id in ipairs(Weapons.order) do
        local x=14+(i-1)*46
        local tile=D.Node();tile.position=V(x,10);tile:addTo(root)
        Skin.sign(tile,0,0,43,48,0xf0333029)
        local active=D.Node();active:addTo(tile)
        Skin.sign(active,0,0,43,48,0xffbda06c)
        Skin.image(tile,assets.."ui/endless/upgrade_cards/backgrounds/paper.png",21.5,25,35,37)
        local spec=weaponArt[id]
        local art=assert(D.Sprite(assets.."equipment/"..spec[1]..".png"))
        local w,h=art.width,art.height
        local cut=math.floor(w*spec[2])
        art.textureRect=D.Rect(cut,0,w-cut,h);art.size=D.Size(w-cut,h)
        local scale=math.min(35/(w-cut),31/h)
        art.scaleX,art.scaleY=scale,scale;art.angle=spec[3]
        art.position=V(22,26);art:addTo(tile)
        Skin.plate(tile,2,32,12,14,0xf13c3025)
        caption(tile,tostring(i),8,39,11,0xffe4ae,.5)
        local tag=D.Node();tag:addTo(tile)
        Skin.plate(tag,2,1,39,14,0xff8c3727)
        caption(tag,names[id],21.5,8,11,0xffecd1,.5)
        self.slots[id]={active=active,tag=tag,art=art}
    end
    Skin.sign(root,201,10,49,38,0xdd282c29)
    caption(root,"Esc",225,36,12,0xf5dec0,.5)
    caption(root,"暂停",225,20,11,0xf5dec0,.5)
    self.deck=D.Node();self.deck:addTo(root)
    Skin.sign(self.deck,14,63,112,24,0xee2e302a)
    self.deckText=caption(self.deck,"",70,75,13,0xffe0a6,.5)
    self.shieldBadge=D.Node();self.shieldBadge:addTo(root)
    Skin.plate(self.shieldBadge,71,452,100,18,0xe32c3934)
    self.shield=caption(self.shieldBadge,"",77,461,12,0xd9ecd9,0)
    self.road=require("Game.endless-wave-road").new(root)
    self.taskGuide=Skin.taskGuide(root)
    self:setBounties("")
    return self
end

function H:setBounties(text)
    self.taskGuide("在身悬赏",(text:gsub("　","\n")))
end

function H:update(run,player,foes,deckAction,dt)
    self.root.visible=not run.screen
    if not self.root.visible then return end
    if self.weapon~=player.w then
        self.weapon=player.w
        for id,s in pairs(self.slots) do
            local selected=id==player.w
            s.active.visible=selected;s.tag.visible=selected;s.art.opacity=selected and 1 or .85
        end
    end
    if deckAction~=self.action then
        self.action=deckAction;self.hintTime=2.8
        self.deckText.text=deckAction=="drop" and "S　下台" or "空格　上台"
    end
    self.hintTime=math.max(0,(self.hintTime or 0)-dt)
    self.deck.visible=deckAction~=nil and self.hintTime>0
    local shield=math.ceil(run.survival.shield)
    if self.shieldValue~=shield then
        self.shieldValue=shield;self.shieldBadge.visible=shield>0;self.shield.text=shield>0 and ("护盾 +"..shield) or ""
    end
    self.road:update(run,foes)
end
return H
