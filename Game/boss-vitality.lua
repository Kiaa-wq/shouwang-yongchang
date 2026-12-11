-- Lacquer and brass nameplate for the East Gate encounter.
return function(parent,endless)
    local D,V,C=Dora,Dora.Vec2,Dora.Color
    local panel=D.Node()
    panel.position=V(480,endless and 516 or 30)
    panel:addTo(parent,endless and 126 or 0)
    panel.visible=false
    local plate=D.DrawNode()
    plate:addTo(panel)
    local fill=D.DrawNode()
    fill:addTo(panel,1)
    local trim=D.DrawNode()
    trim:addTo(panel,2)
    local function label(x,y,font,size,anchor,color)
        local text=assert(D.Label("Game/assets/fonts/"..font..".ttf",size))
        text:addTo(panel,3)
        text.anchor=V(anchor,.5)
        text.position=V(x,y)
        text.color3=D.Color3(color)
        return text
    end
    local function bar(ink,x,y,width,height,inset,color)
        if width<=0 then return end
        local cut=math.min(inset,width/2)
        ink:drawPolygon({V(x,y),V(x+width-cut,y),V(x+width,y+height),V(x+cut,y+height)},C(color))
    end
    plate:drawPolygon({V(-220,-4),V(-204,-19),V(197,-19),V(220,13),V(202,18),V(-205,18)},C(0xffa6814c))
    plate:drawPolygon({V(-218,-4),V(-204,-17),V(196,-17),V(217,12),V(201,16),V(-204,16)},C(0xfd202727))
    plate:drawSegment(V(-158,12),V(-52,12),.5,C(0xff6d6050))
    plate:drawSegment(V(51,12),V(163,12),.5,C(0xff6d6050))
    -- Double diamond and slit pupil echo the leader's name.
    for i,s in ipairs({18,15}) do
        trim:drawPolygon({V(-195-s,0),V(-195,-s),V(-195+s,0),V(-195,s)},C(i==1 and 0xffe0b777 or 0xff782f28))
    end
    trim:drawPolygon({V(-205,0),V(-195,-4),V(-185,0),V(-195,4)},C(0xfff4cd8c))
    trim:drawPolygon({V(-197,0),V(-195,-4),V(-193,0),V(-195,4)},C(0xff402221))
    label(-173,5,"LXGWWenKai-Regular",17,0,0xf3d9a6).text="赤目首领"
    local count=label(193,5,"sarasa-mono-sc-regular",12,1,0xf4e7cf)
    local left,width=-174,366
    bar(plate,left-1,-13,width+2,9,5,0xff916841)
    bar(plate,left,-12,width,7,4,0xff412f2c)
    for i=1,3 do
        local x=left+width*i/4
        trim:drawSegment(V(x,-12),V(x+3,-5),.65,C(0xff49352f))
    end
    local previous,trail
    return function(boss,dt)
        panel.visible=boss~=nil
        if not boss then previous=nil;return end
        local ratio=math.max(0,math.min(1,boss.hp/boss.maxhp))
        if previous~=boss then trail=ratio end
        trail=math.max(ratio,trail-(dt or 0)*.55)
        previous=boss
        count.text=("%d / %d"):format(math.ceil(boss.hp),boss.maxhp)
        fill:clear()
        bar(fill,left,-12,width*trail,7,4,0xffeab880)
        bar(fill,left,-12,width*ratio,7,4,0xffbc4634)
        bar(fill,left+2,-8,math.max(0,width*ratio-2),3,2,0xffe7825d)
    end
end
