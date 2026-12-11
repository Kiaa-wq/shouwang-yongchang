local D,V=Dora,Dora.Vec2
local Skin=require("Game.endless-ui-skin")
local weapons={{3,"长枪"},{4,"刀"},{1,"弓"},{6,"火铳"}}
local actions={{"J","J"},{"U","U"},{"K","空格"},{"Shift","Shift"},{"AirJ","空格+J"}}

return function(parent)
    local root=D.Node();root:addTo(parent)
    local guide=Skin.taskGuide(root)
    local hint=D.Node();hint:addTo(root)
    Skin.sign(hint,306,6,348,25,0xf0293530)
    local hintText=Skin.label(hint,"",480,18.5,13,0xf4d6a1)
    local strip=D.Node();strip:addTo(root)
    local cards={}
    for i,action in ipairs(actions) do
        local x=260+(i-1)*103
        Skin.sign(strip,x,7,99,41,0xf0293530)
        Skin.plate(strip,x+10,29,79,1,0xaa92774f)
        Skin.label(strip,action[2],x+49.5,37,11,0xf4d6a1)
        local name=Skin.label(strip,"",x+49.5,18,13,0xf3e7cc)
        local mark=D.DrawNode();mark:addTo(strip)
        mark:drawSegment(V(x+78,37),V(x+81,34),1,D.Color(0xffa9e4b9))
        mark:drawSegment(V(x+81,34),V(x+87,40),1,D.Color(0xffa9e4b9))
        cards[i]={name=name,mark=mark}
    end

    local lastTitle,lastText
    local function show(title,text,prompt)
        if title~=lastTitle or text~=lastText then
            guide(title,text)
            lastTitle,lastText=title,text
        end
        hint.visible=prompt~=nil
        if prompt and hintText.text~=prompt then hintText.text=prompt end
    end

    local function training(story,w)
        local tags={}
        local ready=false
        for i,weapon in ipairs(weapons) do
            local id,name=weapon[1],weapon[2]
            local t=story.practice[id] or {}
            local done=t.J and t.U and t.K and t.Shift and t.AirJ
            tags[i]=(done and "✓" or tostring(i)).." "..name
            if id==w then ready=done end
        end
        local total=story.completed()
        local goal=total==4 and "演练完成，向右离场" or w==0 and "按数字键选择兵器" or ready and "本器练成，换下一件" or "试完当前兵器的五招"
        local text=goal.."\n"..tags[1].."　"..tags[2].."\n"..tags[3].."　"..tags[4]
        local moves=story.drills[w]
        strip.visible=moves~=nil and total<4
        if strip.visible then
            local names={moves[1],moves[2],"跳跃","闪避",(w==1 or w==6) and "空中射击" or "跳跃攻击"}
            local progress=story.practice[w] or {}
            for i,c in ipairs(cards) do
                if c.name.text~=names[i] then c.name.text=names[i] end
                c.mark.visible=progress[actions[i][1]]==true
            end
        end
        local prompt
        if not strip.visible then
            prompt=total==4 and "向右行进，抵达校场出口 →" or "1 长枪　·　2 刀　·　3 弓　·　4 火铳"
        end
        show("兵器演练　"..total.."/4",text,prompt)
    end

    local function crossroads(story,x)
        local total=0
        for _ in pairs(story.done) do total=total+1 end
        local tally="　"..total.."/2"
        if story.route==1 then
            show("倭寨任务"..tally,"穿过倭寨\n前往最右侧火盆",story.step==2 and "火盆已点燃" or "靠近火盆，按 F 点火 →")
        elseif story.route==2 then
            show("盐船试炼"..tally,"守住码头，等船进港\n剩余 "..math.max(0,math.ceil(35-story.time)).." 秒","拦住来敌，守住码头")
        elseif story.route==3 then
            show("芦苇试炼"..tally,"前往最右侧岸边\n接应被困的妇人","抵达岸边，按 F 接应 →")
        else
            local near,name=story.nearRoad(x)
            local roads={}
            for i,road in ipairs(story.roads) do
                roads[i]=road[2]..(story.done[i] and "✓" or "")
            end
            show("三路试炼"..tally,"任选两路完成试炼\n"..table.concat(roads,"　"),
                near and (story.done[near] and name.." · 已完成" or "按 F 进入"..name) or "左路倭寨　·　中路盐船　·　最右芦苇")
        end
    end

    return function(visible,w,story,x)
        root.visible=visible
        if not visible then return end
        strip.visible=false
        local id=story.id
        if id=="patrol" then
            show("西门巡防",story.hint("\n"))
        elseif id=="A" then training(story,w)
        elseif id=="B" then
            show("抢滩任务","沿海滩向右突进\n抵达齐腰深水","向右行进，抵达水线 →")
        elseif id=="C" then crossroads(story,x)
        elseif id=="D" then
            local route=story.route
            local goal=route=="left" and "沿左路接两名乡亲" or route=="right" and "沿右路登堤，探明退路" or "从棚口出发，任选一路"
            show("棚外分路",goal,route and "当心沿路的敌人" or "← 救两名乡亲　　　上堤探路 →")
        elseif id=="E" then
            local advance=story.step==1
            show("焚船夜战",advance and "击退守卫\n向右抵达主桅" or "避开援兵，向左撤离\n剩余 "..math.max(0,math.ceil(50-story.t+story.time)).." 秒",
                advance and "靠近主桅，按 F 点火 →" or "← 赶到最左侧船尾旗杆")
        elseif id=="F" then
            show("守住梅头渡口","掩护左侧乡亲撤离\n剩余 "..math.max(0,math.ceil(90-story.t)).." 秒","拦住倭寇，别让他们靠近乡亲")
        elseif id=="G" then
            show("金岙寻人","沿岸寻找王德\n已喊 "..story.calls.." 次　剩 "..story.searchRemaining().." 秒","按 F 呼喊王德　·　当心循声赶来的倭寇")
        elseif id=="H" then
            show("守住东门","抵挡敌军进攻\n击败赤目首领，阻止援兵",nil)
        end
    end
end
