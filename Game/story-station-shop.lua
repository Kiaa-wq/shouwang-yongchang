local D,V=Dora,Dora.Vec2
local skin=require("Game.endless-ui-skin")
local goods=require("Game.market-goods")
local ink,muted,red=0x413125,0x705942,0x872f25
local weapons={[1]="dropped/bow",[3]="dropped/spear",[4]="great-dao-bare",[6]="dropped/handgonne"}
local label,plate=skin.label,skin.plate

return function(root,bag)
    local layer,kind,index
    local targets={}
    local function target(key,x,y,w,h)
        targets[#targets+1]={key=key,x=x-w/2,y=y-h/2,w=w,h=h}
    end
    local function button(key,x,y,w,h,caption,primary)
        -- Town routes both taps and keyboard events through its save handler.
        local n=skin.button(layer,x,y,w,h,caption,function() end,primary)
        n.touchEnabled=false
        target(key,x,y,w,h)
        return n
    end
    local function left(text,x,y,size,color,title)
        local n=label(layer,text,x,y,size,color,title)
        n.anchor=V(0,.5)
    end
    local function icon(parent,path,x,y,w,h)
        local n=assert(D.Sprite(path),path)
        local scale=math.min(w/n.width,h/n.height)
        n.scaleX,n.scaleY=scale,scale
        n.position=V(x,y);n:addTo(parent)
    end
    local function forge(items,item,feedback)
        plate(layer,0,0,960,540,0x45241813)
        skin.mast(layer,"百炼铁匠铺")
        skin.sign(layer,710,466,203,37)
        label(layer,("铜钱　%d 文"):format(bag.coins),811,484,17,0xffdf97)
        skin.image(layer,"Game/assets/images/ui/endless/stations/book.jpg",480,246,900,397)
        left("兵器谱",87,398,32,ink,true)
        left("锻造等级",356,393,13,muted)
        plate(layer,86,372,338,1,0xaa977248)
        for i,v in ipairs(items) do
            local y=344-(i-1)*53
            if i==index then
                plate(layer,84,y-24,340,49,0x42ba8855)
                plate(layer,84,y-24,4,49,0xff8a382b)
            end
            icon(layer,"Game/assets/images/equipment/"..weapons[v.weapon]..".png",125,y,65,43)
            left(v.name,170,y,22,i==index and red or ink,true)
            local worn=bag.melee==v.weapon or bag.ranged==v.weapon
            local rank=bag.owned[v.weapon] and "+"..(bag.upgrades[v.weapon] or 0) or "未有"
            if worn then left("佩带",300,y,14,red) end
            label(layer,rank,395,y,16,muted)
            plate(layer,156,y-25,266,1,0x687f684e)
            target(i,254,y,340,51)
        end
        left("每次升级，全攻击加成 +1。",90,128,16,muted)
        local owned=bag.owned[item.weapon]
        local level=bag.upgrades[item.weapon] or 0
        left(item.name..(owned and "  +"..level or ""),521,394,30,ink,true)
        plate(layer,787,382,80,24,0xff903e30)
        label(layer,owned and "已入谱" or "待锻造",827,394,15,0xffefd3,true)
        plate(layer,522,372,351,1,0xaa977248)
        icon(layer,"Game/assets/images/equipment/"..weapons[item.weapon]..".png",697,305,260,99)
        label(layer,item.note,697,239,17,ink)
        plate(layer,522,215,351,1,0x918d704d)
        if owned then
            local bonus=goods.attackBonus(bag)
            left(("全攻击加成　+%d → +%d"):format(bonus,bonus+1),523,192,19,ink)
            left(("升级用料　铁料 %d/1　·　工钱 10 文"):format(bag.iron),523,160,15,muted)
            button("return",566,97,95,40,"佩带")
            button("b",676,97,113,40,"直升 "..goods.directUpgradePrice.."文")
            button("u",806,97,135,40,"升级兵器",true)
        else
            local terms={}
            for j,m in ipairs(goods.materials) do
                if item.cost[j]>0 then terms[#terms+1]=m.name.." "..bag[m.key].."/"..item.cost[j] end
            end
            left(table.concat(terms,"　"),523,192,18,ink)
            left(("锻造工钱　%d 文"):format(math.ceil(goods.prices[item.weapon]/2)),523,160,16,muted)
            button("b",609,97,164,40,"购入 "..goods.directPrice(goods.prices[item.weapon]).." 文")
            button("return",786,97,166,40,"委托锻造",true)
        end
        label(layer,feedback or "",698,132,14,red)
        button("escape",115,25,145,34,"返回长街")
        skin.sign(layer,266,9,641,30)
        label(layer,owned and "← → 选兵器　·　U 升级　·　B 直升　·　回车佩带　·　Esc 返回"
            or "← → 选兵器　·　B 购入　·　回车锻造　·　Esc 返回",586,24,13,0xf5dbad)
    end
    local function merchandiseIcon(item,i)
        if kind=="inn" then return "Game/assets/images/ui/ration-"..i..".png" end
        return "Game/assets/images/ui/inventory-"..item.key..".png"
    end
    local function merchandise(items,item,feedback)
        local food=kind=="inn"
        skin.mast(layer,food and "江湖食铺" or "永昌杂货铺")
        skin.sign(layer,546,464,368,40)
        label(layer,food and ("待用食物 %d 份　·　铜钱 %d 文"):format(#bag.food,bag.coins) or ("钱袋　%d 文"):format(bag.coins),730,484,16,0xffe8bc)
        skin.sign(layer,50,99,315,330,0xe2383029)
        skin.paper(layer,401,99,503,330)
        for i,v in ipairs(items) do
            local y=372-(i-1)*88
            local n=button(i,207,y,271,52,(i==index and "◆ " or "")..v.name.."　"..v.price.." 文")
            icon(n,merchandiseIcon(v,i),29,26,32,32)
        end
        label(layer,item.name,651,380,30,0x563526,true)
        icon(layer,merchandiseIcon(item,index),651,302,103,103)
        label(layer,item.note,651,226,19,0x6a3624)
        label(layer,("每份 %d 文　·　行囊已有 %d 份"):format(item.price,food and #bag.food or bag[item.key]),651,189,15,0x51402b)
        plate(layer,438,165,429,1,0xaa886843)
        label(layer,feedback or (food and "打包带走，战斗中按 E 食用" or "购入的材料可在铁匠铺使用"),651,136,16,0x833e2b)
        button("return",651,54,174,43,goods.stores[kind].verb,true)
        button("escape",207,54,176,43,"返回长街")
        skin.sign(layer,301,2,358,25)
        label(layer,"↑ ↓ 选择　·　回车结账　·　Esc 返回",480,15,12,0xdbc39c)
    end
    local function paint(feedback)
        if layer then layer:removeFromParent() end
        layer=D.Node();layer:addTo(root,125)
        targets={}
        local items=goods.stores[kind].items
        if kind=="supplies" then
            plate(layer,0,0,960,540,0xa3322921)
        else
            skin.scene(layer,kind)
        end
        if kind=="forge" then forge(items,items[index],feedback)
        else merchandise(items,items[index],feedback) end
    end
    local book=require("Game.endless-page-turn")
    local shop={}
    function shop.open(k)
        book.play(nil)
        kind=k;index=1;paint()
    end
    function shop.input(k,x,y)
        if book.busy() then return end
        if k=="tap" then
            for _,t in ipairs(targets) do
                if x>=t.x and x<=t.x+t.w and y>=t.y and y<=t.y+t.h then k=t.key;break end
            end
        end
        if k=="escape" or k=="esc" then
            book.play(nil,true)
            layer:removeFromParent();layer=nil;return true
        end
        local items=goods.stores[kind].items
        local chosen=tonumber(k)
        if k=="right" or k=="down" or k=="d" then chosen=index%#items+1
        elseif k=="left" or k=="up" or k=="a" then chosen=(index-2)%#items+1 end
        if chosen and items[chosen] then index=chosen;paint()
        elseif k=="return" or k=="enter" then paint(goods.trade(bag,kind,index))
        elseif kind=="forge" and k=="u" then paint(goods.upgrade(bag,index))
        elseif kind=="forge" and k=="b" then
            if bag.owned[items[index].weapon] then paint(goods.upgrade(bag,index,true))
            else paint(goods.buyWeapon(bag,index)) end
        end
    end
    return shop
end
