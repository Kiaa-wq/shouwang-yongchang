local D,V=Dora,Dora.Vec2
local Bounties=require("Game.endless-bounties")
local Routes=require("Game.endless-routes")
local book=require("Game.endless-page-turn")
-- These four stops open a ledger, menu or map. Selecting a row inside one
-- stays immediate, including the second press that confirms a purchase.
local bookPages={[1]=true,[3]=true,[4]=true,[5]=true}
local actor=require("Game.story-actor")
local stops={
    {"百炼铁匠铺",1120,3},
    {"五行附魔阁",835,6,"附魔阁尚未开放"},
    {"江湖食铺",1340,8},
    {"江湖悬赏榜",1710,14},
    {"江湖舆图",2150,12},
    {"永昌城门",120,10},
}
local Skin=require("Game.endless-ui-skin")
local plate,label,button=Skin.plate,Skin.label,Skin.button
return function(layer,run,onDepart,onExit,savedX)
    local root=D.Node();root.size=D.Size(960,540);root.position=V(480,270);root:addTo(layer,250)
    root.touchEnabled=true
    local world=D.Node();world:addTo(root)
    for i=0,1 do
        local bg=assert(D.Sprite("Game/assets/images/scenes/market-detail-"..i..".png"))
        bg.anchor=V(0,0);bg.x=i*1500
        bg.scaleX,bg.scaleY=1500/bg.width,540/bg.height;bg:addTo(world)
    end
    local self={root=root,x=math.min(2960,math.max(40,savedX or 1000)),held={},alt=0,vy=0,grounded=true,land=0,dir=1,w=0}
    local signs={}
    local seals={"锻","术","食","赏","图","关"}
    local function inkSign(i,s)
        local tag=D.Node();tag.position=V(s[2],205);tag:addTo(world,6)
        local ink=D.DrawNode();ink:addTo(tag)
        local function stroke(points,color)
            local vertices={}
            for j=1,#points,2 do vertices[#vertices+1]=V(points[j],points[j+1]) end
            ink:drawPolygon(vertices,D.Color(color))
        end
        -- Overlapping brush loads leave translucent edges and broken dry tips.
        stroke({-70,-4,-52,-11,17,-10,60,-6,72,1,44,7,-13,11,-55,9},0x702b3833)
        stroke({-67,4,-55,-7,-31,-9,34,-7,64,-1,52,5,21,9,-28,9},0xee222e29)
        stroke({-56,-7,-34,-11,37,-8,57,-5,19,-6,-16,-7},0xb83f4b40)
        for j=1,5 do
            local y=j*2-8
            ink:drawSegment(V(-68+j%3*3,y),V(-45,y+2),.4,D.Color(0xaa344037))
            ink:drawSegment(V(45,y+2),V(61+(j*7)%12,y+4),.35,D.Color(0xa8485146))
        end
        Skin.plate(tag,-52,-6.5,13,13,0xff9c4934)
        label(tag,seals[i],-45.5,0,10,0xffe5bb,true)
        label(tag,s[1],7,1,16,0xffedc9,true)
        local prompt=label(tag,"〔 F 交谈 〕",0,-17,11,0xffefd3)
        local pad=Skin.plate(tag,-31,-23,62,12,0xe52a332d);pad.order=-1
        prompt.visible=false;pad.visible=false
        return function(active) prompt.visible=active;pad.visible=active end
    end
    for i,s in ipairs(stops) do
        if i==1 then
            -- Same hammer swing and conversation poses as the story market.
            local function smithClip(name)
                local n=assert(D.Sprite("Game/assets/images/characters/villagers/"..name..".png"))
                n.anchor=V(.5,10/320);n.position=V(s[2],67);n.scaleX,n.scaleY=.34,.36
                n:addTo(world);return n
            end
            local forge,talk=smithClip("smith-forging-swing"),smithClip("smith-talk-idle")
            local elapsed,previous,index=0,nil,nil
            local function animate(dt)
                local speaking=self.page==1
                local clip=speaking and talk or forge
                if previous~=clip then elapsed=0;index=nil;previous=clip end
                elapsed=(elapsed+dt)%((speaking and .20 or .08)*16)
                local n=math.floor(elapsed/(speaking and .20 or .08))
                if n~=index then
                    clip.textureRect=D.Rect(n%4*320,n//4*320,320,320);clip.size=D.Size(320,320);index=n
                end
                forge.visible=not speaking;talk.visible=speaking
                return false
            end
            animate(0);world:schedule(animate)
        else actor(world,s[2],67,s[3],false) end
        signs[i]=inkSign(i,s)
    end
    local drawHero=require("Game.hero-art").townWalker(world)
    Skin.sign(root,773,497,176,32,0xdd293530)
    label(root,"永昌驿站",825,514,17,0xffdc98,true)
    label(root,("已过 %d 波"):format(run.completed),909,513,12,0xe5d7b7)
    Skin.sign(root,315,6,330,24)
    local hint=label(root,"",480,18,13,0xf4d6a1)

    local guide=Skin.taskGuide(root)
    local function refreshGuide()
        local b=run.bounties
        local text=Bounties.tracked(b)
        if Bounties.unpaid(b) then guide("悬赏交付","去江湖悬赏榜领取赏金")
        elseif text~="" then guide("已接悬赏",(text:gsub("　","\n")))
        else guide("驿站指引","去江湖悬赏榜接令".."\n".."备妥后前往永昌城门") end
    end
    local panel=D.Node();panel.size=D.Size(960,540);panel.position=V(480,270);panel:addTo(root,20)
    panel.touchEnabled=true
    plate(panel,0,0,960,540,0x60302a23)
    Skin.paper(panel,224,171,512,194)
    local title=label(panel,"",480,328,31,0x513121,true)
    local detail=label(panel,"",480,273,16,0x4a3427)
    self.detail=detail
    local volume=require("Game.volume-sliders")(panel,263,493,258,79)
    volume.node.visible=false
    local function close()
        if bookPages[self.page] then book.play(nil,true) end
        self.page=nil;panel.visible=false;refreshGuide()
        if self.atlas then self.atlas.panel.visible=false end
        if self.shop then self.shop.panel.visible=false;self.shop.pending=nil end
        if self.inn then self.inn.panel.visible=false;self.inn.pending=nil end
        if self.board then self.board.panel.visible=false end
    end
    local function accept()
        if run.town~=self or not self.page or run.leaving then return end
        if self.page==6 then onDepart()
        elseif self.page=="pause" then onExit()
        else close() end
    end
    local controls=D.Node();controls:addTo(panel)
    local yes,confirm=button(controls,560,219,144,40,"确认出城",accept,true)
    local back=button(controls,389,219,144,40,"返回长街",close)
    local function returnFromAtlas()
        local gate=self.fromGate
        close()
        if gate then self:open(6) end
    end
    local function changeRoute()
        if self.page~=6 then return end
        close();self:open(5,true)
    end
    local edit=button(controls,480,219,144,40,"选路线 Tab",changeRoute)
    local gateFocus=require("Game.focus").new(controls,yes,true)
    local gateLine=plate(controls,-56,0,112,2,0xffffcd76)
    local gateKeys=label(panel,"A / D 选择　·　回车 / F 确认　·　Esc 返回",480,185,12,0x58422e)
    local function paintGate()
        gateLine.position=V(gateFocus.current().x,201)
    end
    function self:open(i,fromGate)
        if run.town~=self or self.page or run.leaving then return end
        if bookPages[i] then book.play(nil) end
        self.page=i;panel.visible=true;guide("","")
        if i==1 then
            panel.visible=false
            self.shop=self.shop or require("Game.endless-forge-view")(root,run,plate,label,button,close)
            self.shop:select("weapon")
            self.shop.panel.visible=true
            return
        end
        if i==3 then
            panel.visible=false
            self.inn=self.inn or require("Game.endless-inn-view")(root,run,plate,label,button,close)
            self.inn:select(1);self.inn.panel.visible=true
            return
        end
        if i==4 then
            panel.visible=false
            self.board=self.board or require("Game.endless-bounty-view")(root,run,plate,label,button,close)
            self.board:open();return
        end
        if i==5 then
            self.fromGate=fromGate
            panel.visible=false
            self.atlas=self.atlas or require("Game.endless-atlas").new(root,run,plate,label,button,returnFromAtlas)
            self.atlas:open(fromGate)
            return
        end
        edit.visible=i==6
        gateLine.visible=i==6;gateKeys.visible=i==6
        local pause=i=="pause"
        volume.node.visible=pause
        detail.y=pause and 295 or 273
        if pause then volume.refresh() end
        title.text=pause and "驿站休整" or stops[i][1]
        detail.text=pause and "可在下次挑战时从驿站继续。" or i==6 and
            ("路线：%s　·　第 %d 波\n实际战场：%s"):format(Routes.names[Routes.current(run.routeBoard).theme],run.wave+1,Routes.current(run.routeBoard).name) or stops[i][4]
        yes.visible=pause or i==6
        yes.x=i==6 and 632 or 560
        back.x=i==6 and 328 or pause and 389 or 480
        if i==6 then gateFocus.reset();paintGate() end
        confirm.text=pause and "存档回大厅" or "确认出城"
    end
    close()
    function self:tick(dt)
        local h=self.held
        local axis=(h.d or h.right) and 1 or 0
        axis=axis-((h.a or h.left) and 1 or 0)
        local old=self.x
        dt=math.max(0,math.min(dt,.1))
        if not self.page then
            self.x=math.max(40,math.min(2960,self.x+axis*290*dt))
            if axis~=0 then self.dir=axis end
            if not self.grounded then
                self.alt=self.alt+self.vy*dt-500*dt*dt
                self.vy=self.vy-1000*dt;self.airTime=self.airTime+dt
                if self.alt<=0 then
                    self.alt,self.vy,self.grounded,self.land=0,0,true,.16
                end
            else self.land=math.max(0,self.land-dt) end
        end
        drawHero(self,self.x-old)
        world.x=-math.max(0,math.min(2040,self.x-480))
        local near=false
        for i,s in ipairs(stops) do if self.grounded and math.abs(s[2]-self.x)<80 then near=i;break end end
        if self.near~=near then
            for i,highlight in ipairs(signs) do highlight(i==near) end
            self.near=near
            hint.text=(near and ("F 交谈 · "..stops[near][1]) or "A/D 行走　·　空格 跳跃　·　F 交谈").."　·　Esc 存档"
        end

    end
    function self:key(k)
        if self.held[k] then return end
        self.held[k]=true
        if k=="escape" or k=="esc" then
            if self.page==5 then returnFromAtlas() elseif self.page then close() else self:open("pause") end
        elseif self.page==6 then
            if k=="tab" then changeRoute()
            elseif k=="a" or k=="d" then
                gateFocus.nav(k=="a" and -1 or 1,0);paintGate()
            elseif k=="return" or k=="enter" or k=="f" then gateFocus.confirm() end
        elseif self.page==5 then self.atlas:key(k)
        elseif self.page==1 then self.shop:key(k)
        elseif self.page==3 then self.inn:key(k)
        elseif self.page==4 then self.board:key(k)
        elseif self.page then
            if k=="return" or k=="enter" then accept() end
        elseif k=="space" and self.grounded then
            self.vy,self.airTime,self.grounded,self.land=540,0,false,0
            self.jumpForward=self.held.a or self.held.d or self.held.left or self.held.right
            self.near=nil
        elseif k=="f" and self.near then self:open(self.near) end
    end
    self:tick(0)
    root:schedule(function(dt) self:tick(dt);return false end)
    return self
end
