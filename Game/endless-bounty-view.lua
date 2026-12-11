local D,V=Dora,Dora.Vec2
local Skin=require("Game.endless-ui-skin")
local B=require("Game.endless-bounties")
local emblems={spear="spearcraft",blade="bladecraft",bow="bowcraft",gun="powder",
    elite="breakarmy",boss="cleave",clean="bulwark",fast="haste",arsenal="richBlade",duel="lastStand"}
local Economy=require("Game.endless-economy")
return function(root,run,plate,label,button,close)
    local panel=D.Node();panel.size=D.Size(960,540);panel.position=V(480,270);panel:addTo(root,22)
    panel.touchEnabled=true
    Skin.scene(panel,"bounty")
    Skin.mast(panel,"江湖悬赏榜")
    Skin.sign(panel,503,465,412,37)
    local summary=label(panel,"",709,483,16,0xffe1af)
    Skin.sign(panel,150,72,660,31)
    local notice=label(panel,"",480,87,14,0xffe2b8)
    local view={panel=panel,rows={}}
    local collect,collectText,back
    local function draw()
        local b=run.bounties
        local entries=view.history and b.results or b.jobs
        local normal=0
        for i=1,5 do if b.jobs[i].selected then normal=normal+1 end end
        summary.text=view.history and ("上期交付　·　铜钱 %d 文"):format(run.survival.wallet.balance)
            or ("第 %d～%d 波　普通 %d/2　特殊 %d/1"):format(b.wave+1,b.wave+5,normal,b.jobs[6].selected and 1 or 0)
        for i,row in ipairs(view.rows) do
            local j=entries[i]
            row.node.visible=j~=nil
            if j then
                local rule=B.specs[j.kind]
                local special=j.kind=="arsenal" or j.kind=="duel"
                row.name.text=rule[1]
                if row.kind~=j.kind then
                    if row.emblem then row.emblem:removeFromParent() end
                    row.emblem=Skin.image(row.node,"Game/assets/images/ui/endless/upgrade_cards/illustrations/"..
                        emblems[j.kind]..".png",51,93,75,75)
                    row.kind=j.kind
                end
                row.focus.visible=view.cursor==i
                row.desc.text=rule[2].."　"..j.count.."/"..rule[3]
                row.reward.text="赏 "..Economy.bountyValue(run.survival,rule[4]).." 文"
                row.stamp.text=view.history and (j.paid and "已领" or j.done and "可交" or "到期")
                    or j.selected and "已接" or special and "高难" or "普通"
            end
        end
        collect.visible=#b.results>0
        back.x=collect.visible and 366 or 480
        collectText.text=view.history and (B.unpaid(b) and "提交领赏" or "查看新榜") or "上期结果"
        notice.text=view.message or (view.history and "已完成的悬赏可在此提交领赏" or "点击接取或撤下　·　WASD 选择　·　回车确认　·　出城锁定")
    end
    local function act(i)
        if view.history then return end
        view.cursor=i
        view.message=nil
        if not B.toggle(run,i) then view.message="普通悬赏最多领取两项" end
        draw()
    end
    for i=1,6 do
        local w,h=268,148
        local n=D.Node();n.size=D.Size(w,h)
        n.position=V(194+((i-1)%3)*286,356-((i-1)//3)*161);n:addTo(panel);n.touchEnabled=true
        Skin.paper(n,0,0,w,h)
        local pin=D.DrawNode();pin:addTo(n)
        for _,x in ipairs({18,w-18}) do
            pin:drawDot(V(x,h-15),4,D.Color(0xff5d4430))
            pin:drawDot(V(x-1,h-14),2,D.Color(0xffc5a671))
        end
        plate(n,20,50,w-40,1,0x88674a32)
        plate(n,203,16,48,25,i==6 and 0xff813023 or 0xff396053)
        local row={node=n,name=label(n,"",171,109,25,0x472d21,true),desc=label(n,"",170,75,14,0x422e24),
            reward=label(n,"",66,29,18,0x803b27),stamp=label(n,"",227,29,14,0xffeed6),
            focus=plate(n,8,12,3,h-24,0xffab4b31)}
        view.rows[i]=row
        n:slot("MouseMove",function()
            if view.cursor~=i then view.cursor=i;draw() end
        end)
        n:slot("Tapped",function() act(i) end)
    end
    local function receipt()
        if view.history and B.unpaid(run.bounties) then
            local paid=B.collect(run)
            view.message=("赏金已入账　+%d 文"):format(paid)
        else view.message=nil end
        view.history=not view.history
        view.cursor=1;draw()
    end
    collect,collectText=button(panel,594,38,178,42,"提交领赏",receipt,true)
    back=button(panel,366,38,178,42,"返回长街",close)
    function view:open()
        self.history=B.unpaid(run.bounties) or not self.visited and #run.bounties.results>0
        self.visited=true
        self.cursor=1;self.message=nil;panel.visible=true;draw()
    end
    function view:key(k)
        if k=="enter" or k=="return" then
            if self.history then receipt() else act(self.cursor) end
        elseif k=="a" or k=="d" or k=="w" or k=="s" then
            local count=self.history and #run.bounties.results or #run.bounties.jobs
            if count>0 then
                local step=(k=="w" and -3) or (k=="s" and 3) or (k=="a" and -1) or 1
                self.cursor=(self.cursor-1+step)%math.min(count,6)+1;draw()
            end
        elseif k=="tab" and #run.bounties.results>0 then receipt() end
    end
    return view
end
