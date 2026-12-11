local D,V=Dora,Dora.Vec2
local Skin=require("Game.endless-ui-skin")
local F=require("Game.endless-forge")
local balance=require("Game.combat-balance")
local illustrations="Game/assets/images/ui/endless/upgrade_cards/illustrations/"
local weapons={
    spear={3,"dropped/spear"},
    blade={4,"great-dao-bare"},
    bow={1,"dropped/bow"},
    gun={6,"dropped/handgonne"},
}
local armors={"light","medium","heavy"}
local ink,muted,red=0x413125,0x705942,0x872f25

return function(root,run,plate,label,button,close)
    local panel=D.Node();panel.size=D.Size(960,540);panel.position=V(480,270);panel:addTo(root,22)
    panel.touchEnabled=true
    Skin.scene(panel,"forge")
    plate(panel,0,0,960,540,0x45241813)
    Skin.mast(panel,"百炼铁匠铺")
    Skin.sign(panel,710,466,203,37)
    local purse=label(panel,"",811,484,17,0xffdf97)
    Skin.image(panel,"Game/assets/images/ui/endless/stations/book.jpg",480,246,900,397)

    local function left(text,x,y,size,color,title)
        local n=label(panel,text,x,y,size,color,title);n.anchor=V(0,.5);return n
    end
    left("兵器谱",87,398,32,ink,true)
    left("锻造等级",356,393,13,muted)
    plate(panel,86,372,338,1,0xaa977248)
    local title=left("",521,394,30,ink,true)
    plate(panel,692,382,49,24,0xff903e30)
    local quality=label(panel,"",716,394,15,0xffefd3,true)
    local limit=label(panel,"",838,394,14,muted)
    plate(panel,522,372,351,1,0xaa977248)
    local previews={}
    for i,k in ipairs({"spear","blade","bow","gun"}) do
        local w=weapons[k]
        local row=D.Node();row.anchor=V(0,0);row.position=V(520,350-(i-1)*41);row:addTo(panel)
        local sprite=assert(D.Sprite("Game/assets/images/equipment/"..w[2]..".png"))
        local scale=math.min(63/sprite.width,29/sprite.height)
        sprite.scaleX,sprite.scaleY=scale,scale;sprite.position=V(38,0);sprite:addTo(row)
        label(row,F.names[k],109,0,16,ink)
        previews[i]={row=row,weapon=w[1],value=label(row,"",263,0,18,red)}
    end
    local armorTitle=label(panel,"护甲制式",697,342,19,muted,true)
    local attribute=left("",524,240,16,muted)
    local numbers=label(panel,"",752,240,24,red)
    local armorTip=label(panel,"",699,209,14,muted)
    plate(panel,522,190,351,1,0x918d704d)
    local priceLabel=left("",524,166,18,ink)
    local terms=label(panel,"成功率 100%",812,166,14,muted)
    local note=label(panel,"",698,134,14,red)

    local shop={panel=panel,tabs={},tabButtons={},armorButtons={}}
    local rows,armorMarks={},{}
    local buy,buyLabel,confirm
    local function refresh(message)
        local s,k=run.survival,shop.item
        local f=s.forge
        local rank,cap=f[k],F.cap(run.completed)
        local price=F.price(k,rank)
        purse.text=("铜钱　%d 文"):format(s.wallet.balance)
        for i,item in ipairs(F.items) do
            local row=rows[i]
            local active=item==k
            row.ribbon.visible=active
            row.name.color3=D.Color3(active and red or ink)
            row.rank.color3=D.Color3(active and red or muted)
            row.rank.text="+"..f[item]
        end
        for _,preview in ipairs(previews) do
            preview.row.visible=k=="weapon"
            local w=preview.weapon
            local base=balance.againstRaider(w,false,1,0)
            local now=base+F.attackBonus(f,w,false,f.weapon)
            local after=base+F.attackBonus(f,w,false,f.weapon+1)
            preview.value.text=f.weapon<cap and ("%.2f → %.2f"):format(now,after) or ("%.2f"):format(now)
        end
        attribute.visible=k=="armor";numbers.visible=k=="armor"
        armorTitle.visible=k=="armor"
        title.text=F.names[k].."  +"..rank
        quality.text=rank<5 and "凡铁" or rank<10 and "精钢" or rank<20 and "百炼" or rank<30 and "玄兵" or "神兵"
        limit.text="上限 +"..cap
        local current,nextValue
        armorTip.text=""
        if k=="armor" then
            attribute.text="防御贡献"
            local worn=F.armor[f.worn]
            if worn then
                current,nextValue=F.defense(rank,f.worn),F.defense(rank+1,f.worn)
                armorTip.text=worn.name.."　·　"..worn.tip
            else armorTip.text="免费选择一件护甲，三种制式共享锻造等级" end
        end
        numbers.text=current and (rank<cap and ("%.2f → %.2f"):format(current,nextValue) or ("%.2f"):format(current)) or "—"
        for id,node in pairs(shop.armorButtons) do
            node.visible=k=="armor"
            local worn=f.worn==id
            armorMarks[id].seal.visible=worn
            armorMarks[id].caption.color3=D.Color3(worn and red or ink)
        end
        local available=rank<cap and s.wallet.balance>=price and (k~="armor" or f.worn~=nil)
        buy.visible=not shop.pending;buy.touchEnabled=available;buy.opacity=available and 1 or .62
        buyLabel.text=rank>=cap and "已达上限" or s.wallet.balance<price and "铜钱不足" or k=="armor" and not f.worn and "请先选甲" or "准备锻造"
        confirm.visible=shop.pending~=nil
        priceLabel.text=rank<cap and ("锻资　%d 文"):format(price) or "本阶段已满"
        terms.visible=rank<cap
        note.text=message or ""
    end
    function shop:select(k)
        self.item=k;self.pending=nil;refresh()
    end
    for i,k in ipairs(F.items) do
        local n=D.Node();n.size=D.Size(344,53);n.position=V(256,342-(i-1)*57);n:addTo(panel)
        local ribbon=D.Node();ribbon:addTo(n)
        plate(ribbon,0,1,344,51,0x42ba8855)
        plate(ribbon,0,1,4,51,0xff8a382b)
        local artId=k=="weapon" and "spearcraft" or "defense"
        Skin.image(n,illustrations..artId..".png",40,27,49,49)
        local name=label(n,F.names[k],83,27,23,ink,true);name.anchor=V(0,.5)
        local rank=label(n,"",308,27,18,muted)
        plate(n,71,0,262,1,0x687f684e)
        local hover=plate(n,70,3,263,2,0xffb58b55);hover.visible=false
        n.touchEnabled=true
        n:slot("Tapped",function() shop:select(k) end)
        n:slot("MouseMove",function() hover.visible=true end)
        n:slot("MouseLeave",function() hover.visible=false end)
        rows[i]={ribbon=ribbon,name=name,rank=rank}
        shop.tabs[i],shop.tabButtons[i]=rank,n
    end
    left("长枪、双手刀、弓、火铳",90,182,17,ink)
    left("一次付款，四种兵器同时提升一阶。",90,151,15,muted)
    for i,id in ipairs(armors) do
        local n=D.Node();n.size=D.Size(108,38);n.position=V(579+(i-1)*117,298);n:addTo(panel)
        plate(n,0,0,108,38,0x55865b34)
        plate(n,1,1,106,36,0xffead3a7)
        local mark=D.Node();mark:addTo(n)
        plate(mark,2,2,4,34,0xff973e30)
        plate(mark,6,2,100,34,0x45ba8752)
        local caption=label(n,F.armor[id].name,54,19,18,ink,true)
        armorMarks[id]={seal=mark,caption=caption}
        n.touchEnabled=true;n:slot("Tapped",function()
            if F.equip(run,id) then shop:select("armor") end
        end)
        shop.armorButtons[id]=n
    end
    buy,buyLabel=button(panel,698,97,195,44,"准备锻造",function()
        if not buy.touchEnabled then return end
        shop.pending=F.quote(run,shop.item)
        refresh(shop.pending and ("确认花费 %d 文锻造%s？"):format(F.price(shop.item,run.survival.forge[shop.item]),F.names[shop.item]))
    end,true)
    confirm=button(panel,698,97,195,44,"确认付款",function()
        local q=shop.pending
        if not q then return end
        shop.pending=nil
        local ok=F.buy(run,q)
        refresh(ok and ("锻造成功　%s +%d"):format(F.names[q.item],q.level+1) or "交易条件已变化，请重新选择")
    end,true)
    button(panel,115,25,145,34,"返回长街",close)
    Skin.sign(panel,293,9,573,30)
    label(panel,"A / D 选装备　·　W / S 换甲　·　回车锻造　·　Esc 返回",580,24,13,0xf5dbad)
    function shop:key(k)
        if k=="a" or k=="d" then
            for i,item in ipairs(F.items) do
                if item==self.item then self:select(F.items[(i-1+(k=="d" and 1 or -1))%#F.items+1]);break end
            end
        elseif self.item=="armor" and (k=="w" or k=="s") then
            local current=run.survival.forge.worn
            local index=0
            for i,id in ipairs(armors) do if id==current then index=i end end
            local nextId=armors[current and ((index-1+(k=="s" and 1 or -1))%3+1) or 1]
            self.armorButtons[nextId]:emit("Tapped")
        elseif k=="return" or k=="enter" then
            if self.pending then confirm:emit("Tapped")
            elseif buy.touchEnabled then buy:emit("Tapped") end
        end
    end
    shop.buy,shop.confirm=buy,confirm
    panel.visible=false
    return shop
end
