-- Frames are zero-based in the atlas. The original contact images retain their foot and weapon pivots.
local C = {}
local function clip(frames, progress)
    local i = math.max(1, math.min(#frames, math.floor(progress * #frames) + 1))
    return frames[i]
end

-- For each fighter the original six (duelist: eight) poses are followed by
-- four walking drawings, four attack drawings, two recoveries and two reactions.
local function tracks(n)
    return {
        walk = {n, n+1, n+2, n+3},
        windup = {n+4, n+5, n+6},
        recover = {n+8, n+9, 0},
        hurt = {n+10, n+16, n-1, n+11},
        fall = {n+16, n+17, n+18, n+19},
    }
end

local shield, spear, bow, twin, hammer = tracks(6), tracks(6), tracks(6), tracks(8), tracks(6)
shield.hurt = {16,22,17}
shield.guard = {6+4, 6+5, 2}
shield.windup = {2, 18, 19, 6+6, 3, 20, 6+7}
shield.slash = {4, 21, 5}
spear.windup = {6+4, 18, 6+5, 2, 19, 6+6, 20}
spear.slash = {3, 6+7, 21}
bow.windup = {6+4, 6+5, 6+6, 2}
bow.release = {3, 6+7}
bow.reload = {6+8, 18, 19, 4, 20, 6+9, 21, 0}
twin.windup = {8+4, 2, 8+6}
twin.cuts = {{20, 3, 21}, {8+5, 4, 22}, {23, 5, 8+7}}
hammer.windup = {6+4, 6+5, 6+6, 18, 19, 2, 6+7, 20}
hammer.slam = {3, 21, 4}
C.shield, C.spear, C.bow, C.twin, C.hammer = shield, spear, bow, twin, hammer

function C.draw(a, track, durations)
    local state, t = a.state, a.t
    local frame = 0
    if state == "walk" then
        frame = clip(track.walk, a.step % 1)
    elseif state == "down" then
        frame = clip(track.fall, t/.55)
    elseif state == "hurt" then
        frame = clip(track.hurt, t / math.max(.01, t + (a.stunLeft or 0)))
    elseif state == "slash" and track.cuts then
        local cut = a.duelCut or 1
        frame = clip(track.cuts[cut], t / durations.cuts[cut])
    elseif track[state] then
        frame = clip(track[state], t / durations[state])
    end

    local s = a.sprite
    if a.paintedFrame ~= frame then
        s.textureRect = Dora.Rect(frame % 5 * 512, frame // 5 * 336, 512, 336)
        s.size = Dora.Size(256, 168)
        s.anchor = Dora.Vec2(200/512, 36/336)
        a.paintedFrame = frame
    end
    s.position = Dora.Vec2(a.x, 90 + (a.leapHeight or 0))
    s.scaleX = a.dir
    s.angle = 0
    s.visible = not a.intro
end
return C

