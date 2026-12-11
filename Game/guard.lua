local G={chance=.85,cooldown=.65,perfectWindow=.22,counterWindow=.52,clock=0}
-- 两段输入（《后续需要优化的动作打击感》3.5 / Q12）：
--   第一段 = 按住格挡键进入 guard（由 isKeyPressed 驱动）；
--   第二段 = 已经按住格挡时再按一次 L，开一个完美格挡判定窗。
-- 连按只会不断刷新窗口、不会叠加任何效果，所以「乱按不能变强」。
function G.press(v)
    if v.state~="guard" then return end
    v.perfectUntil=G.clock+G.perfectWindow
end
function G.block(v,a)
    if v.state~="guard" or (a.x-v.x)*v.dir<0 or (v.guardCD or 0)>0 then return false end
    if a.projectile and a.w==6 then return false end
    -- 完美格挡：窗口内命中的攻击必定挡下，并给近战两把开一个反击窗口（P1-3 / P0-6）
    if v.perfectUntil and G.clock<=v.perfectUntil then
        local pressAt=v.perfectUntil-G.perfectWindow
        -- 弹矢更难：有效窗口收窄到 45%，且仍需面向来向（Q11）
        if not a.projectile or G.clock<=pressAt+G.perfectWindow*.45 then
            v.perfectUntil=nil
            v.guardCD=G.cooldown
            v.perfectGuard=G.clock
            v.counterUntil=G.clock+G.counterWindow
            return true
        end
    end
    if math.random()>=G.chance then return false end
    v.guardCD=G.cooldown
    return true
end
function G.tick(v,dt)
    v.guardCD=math.max(0,(v.guardCD or 0)-dt)
    if v.perfectUntil and G.clock>v.perfectUntil then v.perfectUntil=nil end
end
function G.impact(v)
    local t=G.cooldown-(v.guardCD or 0)
    return t<.24 and math.sin(math.pi*t/.24)^2 or 0
end
return G
