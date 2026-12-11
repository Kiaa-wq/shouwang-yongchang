local D,V=Dora,Dora.Vec2
local Skin=require("Game.endless-ui-skin")
local Inn=require("Game.endless-inn")
local cfg=require("Game.endless-survival-config")
return function(root,run,plate,label,button,close)
    local panel=D.Node();panel.size=D.Size(960,540);panel.position=V(480,270);panel:addTo(root,22)
    panel.touchEnabled=true
    Skin.scene(panel,"inn")
    Skin.mast(panel,"江湖食铺")
    Skin.sign(panel,546,464,368,40)
    local purse=label(panel,"",730,484,16,0xffe8bc)
    Skin.sign(panel,50,99,315,330,0xe2383029)
    Skin.paper(panel,401,99,503,330)
    local rows,illustrations={},{}
    local shop={panel=panel,index=1}
    local heading=label(panel,"",651,380,30,0x563526,true)
    local effect=label(panel,"",651,226,19,0x6a3624)
    local info=label(panel,"",651,189,15,0x51402b)
    plate(panel,438,165,429,1,0xaa886843)
    local status=label(panel,"",651,136,16,0x833e2b)
    local treatment=label(panel,"药",651,300,56,0x8e4934,true)
    local buy,confirm
    local function id() return shop.index==5 and "heal" or shop.index end
    local function refresh(message)
        local stock=Inn.stockFor(run)
        if not stock then return end
        local s=run.survival
        local p=s.player
        purse.text=("气血 %g/%g　·　铜钱 %d 文"):format(math.ceil(p.hp),math.ceil(p.maxhp),s.wallet.balance)
        for i,f in ipairs(cfg.foods) do
            rows[i].text=("%s%s　%d 文"):format(shop.index==i and "◆ " or "",f.name,Inn.prices[i])
        end
        rows[5].text=(shop.index==5 and "◆ " or "").."店内疗伤"
        for i,n in ipairs(illustrations) do n.visible=i==shop.index end
        treatment.visible=shop.index==5
        local f=cfg.foods[id()]
        if f then
            heading.text=f.name
            effect.text=("恢复最大气血的 %g%%"):format(f.heal*100*(1+s.stats.food))..(f.shield and ("　护盾 +"..f.shield) or "")
            info.text=("店存 %d　·　已携带 %d/%d　·　行囊 %d/%d"):format(stock[id()],s.counts[id()],f.limit,s.total,cfg.capacity)
        else
            heading.text="店内疗伤"
            effect.text=("补满气血　·　每缺 %d%% 收 1 文"):format(Inn.percentPerCoin)
            info.text=("本次诊金 %d 文　·　按缺血比例向上取整"):format(Inn.fee(p))
        end
        local quote,reason=Inn.quote(run,id())
        status.text=message or reason or (f and "打包带走，战斗中按 E 食用" or "当场治疗")
        buy.visible=not shop.pending;buy.touchEnabled=quote~=nil
        confirm.visible=shop.pending~=nil
    end
    function shop:select(i)
        self.index=i;self.pending=nil;refresh()
    end
    for i=1,5 do
        local y=385-(i-1)*62
        local n,t=button(panel,207,y,271,46,"",function() shop:select(i) end)
        rows[i]=t
        local f=cfg.foods[i]
        if f then
            local icon=assert(D.Sprite("Game/assets/images/ui/ration-"..f.icon..".png"))
            icon.scaleX=32/math.max(icon.width,icon.height);icon.scaleY=icon.scaleX
            icon.position=V(28,22);if f.tint then icon.color3=D.Color3(f.tint) end
            icon:addTo(n)
            local large=assert(D.Sprite("Game/assets/images/ui/ration-"..f.icon..".png"))
            large.scaleX=103/math.max(large.width,large.height);large.scaleY=large.scaleX
            large.position=V(651,302);if f.tint then large.color3=D.Color3(f.tint) end
            large:addTo(panel);illustrations[i]=large
        end
    end
    buy=button(panel,651,54,174,43,"查看账单",function()
        shop.pending=Inn.quote(run,id())
        refresh(shop.pending and ("本次支付 %d 文"):format(shop.pending.price))
    end,true)
    confirm=button(panel,651,54,174,43,"确认付款",function()
        if not shop.pending then return end
        local ok=Inn.buy(run,shop.pending);shop.pending=nil
        refresh(ok and (id()=="heal" and "疗伤完毕" or "已收入食物栏") or "条件已变化，请重新结账")
    end,true)
    button(panel,207,54,176,43,"返回长街",close)
    Skin.sign(panel,301,2,358,25)
    label(panel,"W / S 选择　·　回车结账　·　Esc 返回",480,15,12,0xdbc39c)
    function shop:key(k)
        if k=="w" or k=="s" then self:select((self.index-1+(k=="w" and -1 or 1))%5+1)
        elseif k=="return" or k=="enter" then
            if self.pending then confirm:emit("Tapped") elseif buy.touchEnabled then buy:emit("Tapped") end
        end
    end
    panel.visible=false
    return shop
end
