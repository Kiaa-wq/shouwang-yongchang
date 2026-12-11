local D,V=Dora,Dora.Vec2
local S=require("Game.endless-ui-skin")
return function(panel)
    local root=D.Node();root:addTo(panel)
    S.ledgerBook(root)
    local reward=D.Node();reward:addTo(panel);reward.visible=false
    S.sign(reward,228,451,504,52)
    S.sign(reward,175,403,610,34)
    local function entry(x,y,w,title)
        local name=S.label(root,title,x,y,14,0x66503c)
        name.anchor=V(0,.5)
        local n=S.label(root,"",x+w,y,15,0x493021)
        n.anchor=V(1,.5);return n
    end
    local function rule(x,y,w) S.plate(root,x,y,w,1,0x807d5936) end
    local function section(x,y,w,title)
        local n=S.label(root,title,x,y,20,0x813e29,true);n.anchor=V(0,.5)
        rule(x,y-16,w)
    end
    section(84,294,345,"行程")
    local time=entry(84,250,149,"历时")
    local level=entry(276,250,151,"等级")
    local bosses=entry(84,212,149,"首领")
    local crystals=entry(276,212,151,"结晶")
    local vital=S.label(root,"",256,146,16,0x70402e)
    section(534,436,331,"兵器伤录")
    local weapons={}
    for i,name in ipairs({"长枪","双手刀","弓","火铳"}) do
        weapons[name]=entry(534+(i-1)%2*174,397-((i-1)//2)*31,150,name)
    end
    local fire=entry(534,335,150,"火伤")
    section(534,296,331,"收支与调息")
    local entries={}
    for i,item in ipairs({{"coins","余钱"},{"coinBase","击杀所得"},{"coinStage","阶段加成"},
        {"coinCards","卡牌所得"},{"coinChallenge","挑战所得"},{"coinBounty","悬赏所得"},
        {"taken","承伤"},{"healed","恢复"},{"food","食补恢复"}}) do
        entries[item[1]]=entry(534+(i-1)%2*174,259-((i-1)//2)*28,150,item[2])
    end
    return {root=root,reward=reward,update=function(_,r,s,lost)
        local seconds=math.floor(r.seconds or 0)
        time.text=("%d:%02d"):format(seconds//60,seconds%60)
        level.text=tostring(r.level or 1);bosses.text=tostring(r.bosses or 0)
        crystals.text="+"..(r.earned or 0);fire.text=tostring(math.floor(r.fire or 0))
        for name,n in pairs(weapons) do n.text=tostring(math.floor((r.damage or {})[name] or 0)) end
        for key,n in pairs(entries) do n.text=tostring(math.floor(r[key] or 0)) end
        vital.text=lost and ("倒下原因 · "..(r.cause or "未知")) or
            ("气血 %d/%d　防御 %.1f　护盾 %.1f"):format(math.ceil(s.player.hp),math.ceil(s.player.maxhp),s:defense(),s.shield)
    end}
end
