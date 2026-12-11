local D,V=Dora,Dora.Vec2
local Skin=require("Game.endless-ui-skin")
local M=require("Game.endless-martial")
local weaponArt={[3]="spearcraft",[4]="bladecraft",[1]="bowcraft",[6]="powder"}
local function wrap(text,width)
    local lines,chars={},{}
    for _,code in utf8.codes(text) do
        chars[#chars+1]=utf8.char(code)
        if #chars==width then lines[#lines+1]=table.concat(chars);chars={} end
    end
    if #chars>0 then lines[#lines+1]=table.concat(chars) end
    return table.concat(lines,"\n")
end
return function(layer,run)
    local view={index=1}
    function view:close()
        if self.panel then self.panel:removeFromParent();self.panel=nil end
    end
    function view:open()
        self:close()
        local g=run.growth
        local draft=g.martial.draft
        local panel=D.Node();self.panel=panel;panel.size=D.Size(960,540);panel.position=V(480,270)
        panel.touchEnabled=true;panel:addTo(layer,101)
        Skin.plate(panel,0,0,960,540,0xc51f211d)
        Skin.label(panel,"武学突破",480,445,37,0xffda99,true)
        Skin.label(panel,draft and (M.names[draft.weapon].."　·　择一研习") or "请选择研习兵器",480,403,19,0xf5e9cf)
        local choices={}
        if draft then choices=draft.ids
        else
            for _,w in ipairs(M.weapons) do if #M.pool(g,w)>0 then choices[#choices+1]=w end end
        end
        self.index=1
        local marks={}
        function self:focus(index)
            self.index=index
            for i,mark in ipairs(marks) do mark.visible=i==index end
        end
        function self:confirm(index)
            if self.panel~=panel or run.screen~="martial" then return end
            local id=choices[index]
            if not id then return end
            if draft then
                if M.claim(g,id,draft) then run:afterGrowth() end
            elseif M.choose(g,id) then self:open() end
        end
        for i,id in ipairs(choices) do
            local w=math.min(224,math.floor(844/#choices)-14)
            local x=480+(i-(#choices+1)/2)*(w+14)
            local n=D.Node();n.size=D.Size(w,285);n.position=V(x,240);n:addTo(panel)
            Skin.paper(n,0,0,w,285)
            local data=draft and M.nodes[id]
            local art=data and M.effects[id].art or "Game/assets/images/ui/endless/upgrade_cards/illustrations/"..weaponArt[id]..".png"
            Skin.label(n,data and data.route or "兵器谱",w/2,263,14,0x7b583a)
            Skin.label(n,data and data.name or M.names[id],w/2,232,24,0x4e3325,true)
            Skin.image(n,art,w/2,159,108,108)
            if data then
                Skin.label(n,wrap(data.description,13),w/2,80,14,0x4f3827)
                local prior=data.requires and M.nodes[data.requires].name or "无"
                Skin.label(n,("第%d重　前置·%s"):format(data.tier,prior),w/2,43,13,0x795238)
                Skin.label(n,data.nextName and "后续·"..data.nextName or "本路线终重",w/2,20,13,0x86583c)
            else
                Skin.label(n,#M.pool(g,id).." 项可研习",w/2,68,18,0x694934)
                Skin.label(n,"选择此兵器",w/2,28,15,0x813f2c)
            end
            marks[i]=Skin.plate(n,8,6,w-16,3,0xffa13d2d)
            n.touchEnabled=true
            n:slot("MouseMove",function() if self.panel==panel then self:focus(i) end end)
            n:slot("Tapped",function() if self.panel==panel then self:confirm(i) end end)
        end
        self:focus(1)
        self.count=#choices
        local alt=draft and #M.pool(g,draft.weapon)>#choices and draft.rerolls>0
        if alt then
            Skin.button(panel,480,66,191,32,("重抽 R　剩 %d 次"):format(draft.rerolls),function()
                if self.panel==panel and M.reroll(g) then self:open() end
            end)
        end
        Skin.label(panel,"A / D 选择　·　回车确认　·　Esc 暂停",480,29,14,0xe1ceb0)
    end
    function view:key(k)
        if k=="a" or k=="d" then self:focus((self.index-1+(k=="d" and 1 or -1))%self.count+1)
        elseif k=="r" and M.reroll(run.growth) then self:open()
        elseif k=="return" or k=="enter" then self:confirm(self.index) end
    end
    return view
end
