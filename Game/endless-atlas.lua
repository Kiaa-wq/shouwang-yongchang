local Routes=require("Game.endless-routes")
local Bounties=require("Game.endless-bounties")
local Skin=require("Game.endless-ui-skin")
local Atlas={}

function Atlas.new(root,run,plate,label,button,back)
    local D,V=Dora,Dora.Vec2
    local panel=D.Node()
    panel.size=D.Size(960,540);panel.position=V(480,270);panel:addTo(root,22)
    panel.touchEnabled=true
    Skin.image(panel,"Game/assets/images/ui/endless/stations/book.jpg",480,270,960,540)
    Skin.mast(panel,"江湖舆图")
    Skin.sign(panel,659,464,229,38)
    label(panel,("第 %d ～ %d 波"):format(run.wave+1,run.wave+5),773,483,17,0xffdfac)
    local view={panel=panel,choices={}}
    local captions={}
    local board=run.routeBoard
    Skin.sign(panel,94,109,772,78)
    local hint=label(panel,"",480,164,15,0xffdfae)
    local info=label(panel,"",480,133,14,0xffe4c0)
    local function paint()
        local layout,active=Routes.current(board)
        for i,caption in ipairs(captions) do
            local o=board.offers[i]
            local l=o and Routes.layouts[o.layout]
            local name=l and (o.risk and Routes.risks[o.risk].name or Routes.names[l.theme]) or "高风险战场"
            caption.text=(o and active==o and "◆ " or "")..name
            caption.color3=D.Color3(not o and 0xb9aa94 or i==view.cursor and 0xffdc82 or 0xe3cfac)
        end
        local focus=board.offers[view.cursor]
        local terrain=Routes.layouts[focus.layout]
        local risk=Routes.risks[focus.risk]
        local ok,reason=Bounties.compatible(run.bounties,terrain)
        hint.text=("出城：%s　·　%s　·　%s"):format(layout.name,terrain.terrain or terrain.name,ok and "悬赏相容" or reason)
        info.text=("四种武器均可用　·　精英／首领波　·　击杀铜钱 %d%%　经验 %d%%"):format(
            math.floor(100*(risk and risk.coins or 1)+.5),math.floor(100*(risk and risk.xp or 1)+.5))
    end
    local function choose(i)
        if run.screen~="town" or not run.town or run.town.atlas~=view or run.town.page~=5 or run.leaving or board.locked then return end
        local offer=board.offers[i]
        if not offer then return end
        local layout=Routes.layouts[offer.layout]
        local ok,reason=Bounties.compatible(run.bounties,layout)
        if not ok then hint.text=reason;return end
        view.cursor,board.selected,run.routeId=i,i,layout.theme
        paint()
    end
    for i=1,3 do
        local x=194+(i-1)*286
        local o=board.offers[i]
        view.choices[i],captions[i]=button(panel,x,321,267,198,"",function() choose(i) end)
        view.choices[i].touchEnabled=o~=nil
        captions[i].y=172
        local l=o and Routes.layouts[o.layout]
        if l and l.preview then
            local preview=assert(D.Sprite(l.preview))
            preview.position=V(133.5,100)
            local scale=math.min(247/preview.width,110/preview.height)
            preview.scaleX,preview.scaleY=scale,scale
            preview:addTo(view.choices[i])
        elseif not o then
            label(view.choices[i],"烈火长街 ／ 血刃刀市",133,100,14,0xb9aa94)
        end
        label(view.choices[i],l and ((l.legacy and "过渡战场 · " or "")..l.name) or "待高风险布局验收",133,29,16,o and 0xe3cfac or 0xb9aa94)
    end
    local _,caption=button(panel,480,74,174,41,"返回长街",back)
    Skin.sign(panel,308,16,344,31)
    label(panel,"A / D 切换　·　回车选定　·　Esc 返回",480,32,12,0xffe2b4)
    function view:open(fromGate)
        self.cursor=board.selected or board.wave//5%2+1
        caption.text=fromGate and "返回城门" or "返回长街"
        panel.visible=true;paint()
    end
    function view:key(k)
        if k=="a" or k=="d" then
            self.cursor=(self.cursor-1+(k=="a" and -1 or 1))%#board.offers+1
            paint()
        elseif k=="return" or k=="enter" then choose(self.cursor) end
    end
    return view
end
return Atlas
