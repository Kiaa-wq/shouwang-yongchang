-- Timed foreground cues in the same 960 x 540 coordinate system as the plates.
local D,V=Dora,Dora.Vec2
local M={}
function M.new(page,layer)
    local ink=D.DrawNode()
    ink:addTo(layer)
    local function poly(points,c) ink:drawPolygon(points,D.Color(c)) end
    local function box(x,y,w,h,c)
        poly({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},c)
    end
    local function stroke(x,y,dx,dy,w,c)
        poly({V(x,y),V(x+dx,y+dy),V(x+dx+w,y+dy),V(x+w,y)},c)
    end
    local function flash(t,at,duration)
        return math.max(0,1-math.abs(t-at)/duration)
    end
    return function(t,gate)
        ink:clear()
        if page==23 or page==46 then
            for i=1,14 do
                local x=(71*i+9*t)%950
                box(x,210+(i*13)%60,10+5*math.sin(t+i),1,0x7099b6ac)
            end
        elseif page==21 or page==29 or page==45 then
            local x=830
            for i=1,8 do
                local f=(t*(.4+i*.02)+i*.17)%1
                box(x+12*math.sin(i+f*3),180+f*120,2,4,0xcfe9b267)
            end
        elseif page==44 then
            local f=flash(t,.75,.38)
            if f>0 then stroke(140,310,310,-100*f,6,0xffba9a5b) end
        elseif page==8 or page==9 then
            for i=1,(page==9 and 70 or 30) do
                local x=(i*113-t*48)%960
                local y=150+(i*47-t*270)%350
                stroke(x,y,-6,-18,1,0x94afcbcd)
            end
        elseif page==19 or page==39 then
            for i=1,45 do
                local x=(97*i+t*21)%960
                local y=155+(i*71+t*(page==19 and 31 or -65))%300
                box(x,y,3+(i%4),2,page==19 and 0xa8b8ada0 or 0xbac09d6a)
            end
        elseif page==22 then
            local x=205+(math.floor(t/.9)%3)*205
            box(x,181,90,3,0xc9caad78)
        elseif page==30 then
            for i=1,4 do
                if t>=(i-1)*.5 then box(92+(i-1)*195,245,20,26,0xffffdfa0) end
            end
        elseif page==33 then
            for i=1,14 do
                local x=430+(i*73)%220
                local y=145+(i*42+t*27)%350
                box(x,y,3,3,0x88a0bfc5)
            end
            box(0,145,960,345,(math.min(170,math.floor(t*26))<<24)|0x0d2730)
        elseif page==36 or page==43 then
            local count=math.min(28,math.floor(t*8))
            for i=0,count-1 do
                local row=math.floor(i/7)
                box(286+(i%7)*54+(row%2)*22,148+row*19,52,17,0xe68d8774)
            end
        elseif page==38 then
            for i=1,5 do
                if flash(t,i*.45,.32)>0 then box(175+i*95,370-(i%3)*35,21,15,0xffefc880) end
            end
        elseif page==40 then
            local fall=gate*135
            for i=0,7 do box(550+i*24,425-fall,12,170,0xfa453c32) end
            box(545,430-fall,194,11,0xff807461)
            box(798,190,6,250,0xffc6ab78)
            box(768,365-fall,64,14,0xffe1c08a)
        end
    end
end
return M
