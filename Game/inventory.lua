local D,V=Dora,Dora.Vec2
local goods=require("Game.market-goods")
local foods=goods.stores.inn.items
return function(parent)
    local function text(node,x,y,size)
        local n=D.Label("Game/assets/fonts/sarasa-mono-sc-regular.ttf",size)
        n.position=V(x,y);n:addTo(node);return n
    end
    local strip=D.Node();strip:addTo(parent);strip.order=30
    -- A gilt ration socket meets the health bezel at its five-o'clock edge.
    local socketCenter=V(64,487)
    local socket=D.DrawNode();socket:addTo(strip)
    for _,rim in ipairs({{12,0xff302722},{11,0xffc69a61},{9.8,0xff48382c},{8.8,0xff242d2b}}) do
        socket:drawDot(socketCenter,rim[1],D.Color(rim[2]))
    end
    local images={}
    for id=1,#foods do
        local icon=D.Sprite("Game/assets/images/ui/ration-"..id..".png")
        icon.position=socketCenter;icon.scaleX=19/math.max(icon.width,icon.height);icon.scaleY=icon.scaleX
        icon.visible=false;icon:addTo(strip);images[id]=icon
    end
    local glow=D.DrawNode();glow:addTo(strip);glow:drawDot(socketCenter,10,D.Color(0xffffdfa3));glow.opacity=0
    local selected,pulse,pulseTime
    local function showFood(id)
        for i,img in ipairs(images) do img.visible=i==id end
        strip.visible=id~=nil
    end
    glow:schedule(function(dt)
        if pulse then
            pulseTime=pulseTime+dt
            local t=math.min(1,pulseTime/.30)
            glow.opacity=.48*math.sin(t*math.pi)
            if t==1 then pulse=nil;glow.opacity=0;showFood(selected) end
        end
        return false
    end)
    local panel=D.DrawNode();panel.order=200;panel:addTo(parent);panel.visible=false
    panel:drawPolygon({V(0,0),V(960,0),V(960,540),V(0,540)},D.Color(0x99161e20))
    local paper=D.Sprite("Game/assets/images/ui/inventory-ledger.jpg")
    paper.position=V(480,270);paper.scaleX=694/paper.width;paper.scaleY=446/paper.height;paper:addTo(panel)
    local ink=D.DrawNode();ink:addTo(panel)
    local function rule(x,y,w)
        ink:drawSegment(V(x,y),V(x+w,y),.65,D.Color(0xffab9470))
    end
    local function entry(x,y,size,value,color)
        local n=text(panel,x,y,size);n.anchor=V(0,.5)
        n.color3=D.Color3(color or 0x332f27);n.text=value;return n
    end
    entry(177,442,32,"行 囊")
    local purse=entry(641,441,17,"",0x82442e)
    rule(176,411,608)
    entry(178,378,20,"随身兵器");entry(508,378,20,"路上吃食")
    rule(177,359,272);rule(507,359,276)
    local weapons,meals={},{}
    for i,item in ipairs(goods.stores.forge.items) do
        local y=337-(i-1)*34
        local stripe=D.DrawNode();stripe:addTo(panel)
        stripe:drawPolygon({V(176,y-15),V(449,y-15),V(449,y+15),V(176,y+15)},D.Color(0xff4b4036))
        local img=D.Sprite("Game/assets/images/equipment/"..item.art..".png")
        img.position=V(205,y);img.scaleX=math.min(49/img.width,27/img.height);img.scaleY=img.scaleX;img:addTo(panel)
        weapons[i]={stripe=stripe,icon=img,name=entry(239,y,15,item.name),status=entry(353,y,13,"")}
    end
    for i,item in ipairs(foods) do
        local y=329-(i-1)*46
        local img=D.Sprite("Game/assets/images/ui/ration-"..i..".png")
        img.position=V(527,y);img.scaleX=33/img.width;img.scaleY=img.scaleX;img:addTo(panel)
        meals[i]={icon=img,name=entry(554,y+7,15,item.name),qty=entry(739,y,14,"")}
        entry(554,y-11,12,"恢复气血 +"..item.hp,0x685540)
    end
    rule(177,203,607)
    entry(178,179,19,"材料")
    local materials={}
    for i,item in ipairs(goods.materials) do
        local x=195+(i-1)*207
        local img=D.Sprite("Game/assets/images/ui/inventory-"..item.key..".png")
        img.position=V(x,144);img.scaleX=33/img.width;img.scaleY=img.scaleX;img:addTo(panel)
        materials[i]=entry(x+24,144,16,"")
    end
    rule(177,117,607)
    entry(178,90,13,"Tab  合上行囊",0x5d574b)
    entry(565,90,13,"Q  切换食物     E  食用",0x5d574b)
    local function refresh(b)
        local ids,counts={},{}
        for _,id in ipairs(b.food) do counts[id]=(counts[id] or 0)+1 end
        local index=1
        for id=1,#foods do if counts[id] then
            ids[#ids+1]=id;if id==b.selectedFood then index=#ids end
        end end
        local current=ids[index];b.selectedFood=current
        selected=current;showFood(pulse or selected)
        if panel.visible then
            purse.text="银钱　"..b.coins.." 文"
            for i,item in ipairs(goods.stores.forge.items) do
                local owned=b.owned[item.weapon]
                local row=weapons[i]
                local melee=item.weapon==3 or item.weapon==4
                local equipped=(melee and b.melee==item.weapon) or b.ranged==item.weapon
                local empty=not melee and not b.ranged and item.weapon==1
                row.name.visible=equipped or empty;row.status.visible=equipped or empty
                row.icon.visible=equipped
                local y=melee and 320 or 255
                row.name.y=y;row.status.y=y;row.icon.y=y
                row.stripe.y=y-(337-(i-1)*34)
                row.name.text=empty and b.packSlots==1 and "第二格未开启" or empty and "远程栏为空" or item.name
                row.stripe.visible=equipped
                row.icon.opacity=owned and 1 or .55
                row.name.color3=D.Color3(equipped and 0xffe3ad or 0x332f27)
                row.status.color3=D.Color3(equipped and 0xffe3ad or 0x706658)
                row.status.text=empty and b.packSlots==1 and "按2 · 30文" or empty and "2　未装备" or ((melee and "1 近战" or "2 远程").." +"..(b.upgrades[item.weapon] or 0))
            end
            for i,row in ipairs(meals) do
                row.qty.text="×"..(counts[i] or 0)
                row.icon.opacity=counts[i] and 1 or .38
                row.name.text=(i==current and "◆ " or "")..foods[i].name
                row.name.color3=D.Color3(i==current and 0x943d27 or 0x443d32)
            end
            for i,item in ipairs(goods.materials) do materials[i].text=item.name.."　×"..b[item.key] end
        end
        return ids,index
    end
    return {open=function() return panel.visible end,refresh=refresh,key=function(k,b,eat)
        if k=="tab" or panel.visible and (k=="escape" or k=="esc") then panel.visible=not panel.visible
        elseif panel.visible and k=="2" and b.packSlots==1 then
            if b.coins>=30 then
                b.coins=b.coins-30
                b.packSlots=2
            end
        elseif k=="q" then
            pulse=nil;glow.opacity=0
            local ids,i=refresh(b);if #ids>0 then b.selectedFood=ids[i%#ids+1] end
        elseif k=="e" then
            refresh(b)
            for i,id in ipairs(b.food) do if id==b.selectedFood then
                pulse=id;pulseTime=0
                table.remove(b.food,i);eat(foods[id]);break
            end end
        else return panel.visible end
        refresh(b);return true
    end}
end
