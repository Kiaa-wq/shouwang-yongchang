local D=Dora
local Focus=require("Game.focus")
local Growth=require("Game.endless-growth")
local Weapons=require("Game.endless-weapons")
local Record=require("Game.endless-record")
local J={}
local nl=string.char(10)
function J.pages(d)
    local pages={}
    local function page(title,lines) pages[#pages+1]={title=title,text=table.concat(lines,nl)} end
    page("成就与里程碑",{
        (d.achievements.first and "已达成" or "待完成").."　初战 · 完成第 1 波",
        (d.achievements.boss and "已达成" or "待完成").."　斩将 · 击败阶段首领",
        "第 5 波解锁镇关强化　·　第 10 波解锁金色大厅题字",
        ("最高完成 %d 波　　里程碑 5 / 10 / 20 / 50 / 100"):format(d.best)})
    for start=1,#Growth.cards,6 do
        local lines={}
        for i=start,math.min(start+5,#Growth.cards) do
            local c=Growth.cards[i]
            lines[#lines+1]=(d.cards[c.name] and "已收录" or "未获得").."　"..c.name.." · "..Growth.rarity[c.rarity].."　"..c.text..
                (c.unlock and not d.unlocks[c.unlock] and "（待解锁）" or "")
        end
        page("强化图鉴",lines)
    end
    local lines={"专属强化 2 级，或专属强化 1 级并习得配方中的通用强化"}
    for _,id in ipairs(Weapons.order) do
        local r=Weapons.rules[id]
        lines[#lines+1]=(d.evolutions[r.evolution] and "已收录" or "未获得").."　"..r.evolution.."　"..r.name.." + "..Growth.byId[r.requires].name
    end
    page("武器进化图鉴",lines)
    if #d.history==0 then page("历史战绩",{"完成一次挑战后可在这里查看战报。"}) end
    for _,row in ipairs(d.history) do
        page(("第 %d 次挑战 · %s"):format(row.id,row.reason),{
            ("到达第 %d 波　完成 %d 波"):format(row.wave,row.completed),
            Record.details(row),row.reason=="阵亡" and ("倒下原因 · "..(row.cause or "未知")) or ""})
        for start=1,#(row.build or {}),8 do
            local entries={}
            for i=start,math.min(start+7,#row.build),2 do
                entries[#entries+1]=row.build[i].."　"..(i+1<=#row.build and row.build[i+1] or "")
            end
            page(("第 %d 次挑战 · 强化记录"):format(row.id),entries)
        end
    end
    return pages
end
function J.new(root,store)
    local panel=D.Node();panel.size=root.size;panel.position=D.Vec2(836,470.5);panel:addTo(root,100)
    local skin=require("Game.endless-ui-skin")
    skin.image(panel,"Game/assets/images/ui/endless/stations/book.jpg",836,470.5,1672,941)
    local side=skin.label(panel,"江湖手札",422,620,84,0x543526,true)
    local heading=skin.label(panel,"",1238,746,49,0x6e3c2b,true)
    local body=skin.label(panel,"",1238,487,25,0x433326)
    body.textWidth=1210
    body.alignment="Left"
    local folio=skin.label(panel,"",422,483,27,0x764b36)
    skin.plate(panel,957,694,559,2,0x99795639)
    local current,pages=1,{}
    local function draw()
        heading.text=pages[current].title
        folio.text=("卷页　%d / %d"):format(current,#pages)
        body.text=pages[current].text
    end
    local turn=require("Game.endless-page-turn")
    local function close()
        turn.play(function() panel.visible=false end,true)
    end
    local buttons,captions={},{}
    for i,title in ipairs({"上一页","返回大厅","下一页"}) do
        local n,t=skin.button(panel,836+(i-2)*328,142,268,70,title,function()
            if i==2 then close();return end
            turn.play(function() current=(current+i-3)%#pages+1;draw() end,i==1)
        end,i==2)
        t.scaleX,t.scaleY=.72,.72;buttons[i],captions[i]=n,t
    end
    local focus=Focus.new(panel,buttons[2],true,Focus.wasd)
    panel.visible=false
    return {panel=panel,open=function()
        turn.play(function()
            pages=J.pages(store.data);current=1;draw();focus.reset();panel.visible=true
        end)
    end,key=function(k)
        if turn.busy() then return end
        if k=="escape" then close() else focus.key(k) end
    end,paint=function()
        local n=focus.current()
        for i,b in ipairs(buttons) do Focus.paint(captions[i],b==n,0xffdfaa,.72) end
    end}
end
return J
