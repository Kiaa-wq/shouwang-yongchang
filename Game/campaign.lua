local C = {doorX=180}
C.names = {"第一关 · 盐场试兵", "第二关 · 上金救人", "第三关 · 东门守卫"}
C.tasks = {"按数字键选武器，自由试招；右侧箭头通往上金", "等两名乡亲撤到村口", "等乡亲进城，走入东门"}
C.results = {"离开盐场", "带回乡亲：二人", "已入东门，乡亲平安"}
function C.begin(stage, retry)
    C.stage, C.mode, C.age = stage, retry and "play" or "brief", 0
    C.saved = 0
    C.people = {680, 768}
    C.doorReady=false
    C.arrival = stage==3 and not retry and 2.8 or nil
end
function C.enter()
    C.mode, C.age = "play", 0
end
function C.tick(dt,p)
    C.age = C.age + dt
    if C.stage == 1 then
        -- Departure is confirmed at the flag.
    elseif C.stage == 2 then
        local i=C.saved+1
        C.people[i]=math.max(80,C.people[i]-dt*98)
        if C.people[i]<=80 then
            C.saved=i
            if i==2 then C.mode="result" end
        end
    elseif C.arrival then
        C.arrival=C.arrival-dt
        if C.arrival<=0 then C.arrival=nil end
    else
        C.doorReady=true
        if math.abs(p.x-C.doorX)<=40 then C.mode="result" end
    end
end
function C.hint(p)
    if C.stage==1 then
        if p.w==0 then return "空手　按 1 拿长枪" end
        if p.w==3 then return "连按 J 三连刺　空中 J 斜刺　U 突进刺" end
        return "自由试练　J 攻击　Shift 闪避"
    elseif C.stage==2 then
        return C.saved==0 and "王小七：我在村口接应乡亲。" or "等第二名乡亲回到村口"
    elseif C.arrival then return "等乡亲走到东门"
    elseif C.doorReady then return "乡亲已入城，走到东门门洞"
    end
end
return C
