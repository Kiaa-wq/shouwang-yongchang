local D,V=Dora,Dora.Vec2
return function(parent,title,act,showContinue)
    local plate=D.Node();plate:addTo(parent)
    require("Game.coast-motion")(plate)
    local chapter,name=title:match("^(.-)　(.+)$")
    local ink=D.DrawNode();ink:addTo(plate)
    local function line(x,y,u,v,r,c)
        ink:drawSegment(V(x,y),V(u,v),r,D.Color(c))
    end
    local function box(x,y,w,h,c)
        ink:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},D.Color(c))
    end
    local function inscription(value,x,y,size,font,color)
        -- Rasterize the brush contours at double density before display scaling.
        local n=D.Label("Game/assets/fonts/"..font,math.floor(size*2+.5),false)
        n.scaleX,n.scaleY=.5,.5
        n.position=V(x,y);n.text=value;n.color3=D.Color3(color);n:addTo(plate)
        return n
    end
    local brush="LXGWWenKai-Regular.ttf"
    local body="sarasa-mono-sc-regular.ttf"
    if act~=1 or not chapter then
        -- Each line is an independently placed impression on the coastal scroll.
        local scores={
            [2]={{"抢滩",166,347,82},{"那一夜",223,249,44}},
            [3]={{"一个人",170,347,48},{"的打法",218,258,72}},
            [4]={{"上金",161,346,77},{"之战",252,252,67}},
            [5]={{"报复",177,344,76},{"的冬天",212,246,50}},
            [6]={{"梅头",158,352,68},{"之夜",244,254,77}},
            [7]={{"十",139,349,90},{"日",232,250,89}},
            [8]={{"砌进",155,350,64},{"墙里",238,263,81}},
            [9]={{"堡",148,348,88},{"之甫竣",232,247,55}},
            [10]={{"八次",159,344,68},{"之后",237,256,68}}
        }
        local rows=chapter and scores[act]
        if not rows or rows[1][1]..rows[2][1]~=name then
            local first,last=title:match("^(.-)／(.+)$")
            if not first then
                local split=utf8.offset(title,math.ceil(utf8.len(title)/2)+1) or #title+1
                first,last=title:sub(1,split-1),title:sub(split)
            end
            rows={{first,175,342,math.min(67,270/math.max(1,utf8.len(first)))},{last,214,249,math.min(58,285/math.max(1,utf8.len(last)))}}
        end
        local gold=0xffb2986a
        line(76,420,76,184,.55,gold)
        local tag=chapter or "永昌"
        box(62,412-utf8.len(tag)*18,28,utf8.len(tag)*18+8,0xff944637)
        local i=0
        for _,cp in utf8.codes(tag) do inscription(utf8.char(cp),76,405-i*18,16,brush,0xffe6b7);i=i+1 end
        local letters={}
        for j,r in ipairs(rows) do
            local count=utf8.len(r[1]);local advance=r[4]*.94
            local col=0
            for _,cp in utf8.codes(r[1]) do
                local x=r[2]+(col-(count-1)/2)*advance
                local glyph=inscription(utf8.char(cp),x,r[3],r[4],brush,j==1 and 0xffeed2 or 0xeac68e)
                letters[#letters+1]={glyph,x,j};col=col+1
            end
        end
        for j=1,3 do
            local y=181-j*4
            line(105,y,150+j*11,y+.8,.5,gold)
        end
        local age=0
        plate:schedule(function(dt)
            age=age+dt
            for k,v in ipairs(letters) do
                local f=math.min(1,math.max(0,(age-.035*(k-1))/.36))
                v[1].opacity=.25+.75*f;v[1].x=v[2]+(v[3]==1 and -8 or 8)*(1-f)^2
            end
            return age>.36+#letters*.035
        end)
        return plate
    end
    local seal=chapter or "永昌"
    local sealHeight=15*utf8.len(seal)+12
    box(289,408-sealHeight,25,sealHeight,0xff983f30)
    for i,cp in utf8.codes(seal) do
        local before=utf8.len(seal:sub(1,i-1))
        inscription(utf8.char(cp),301,395-before*15,15,brush,0xffe1b3)
    end
    local chars={}
    for _,cp in utf8.codes(name or title) do
        if cp~=utf8.codepoint("／") then chars[#chars+1]=utf8.char(cp) end
    end
    local split=math.ceil(#chars/2)
    local size=math.min(79,math.floor(225/split))
    local step=size*.94
    local glyphs={}
    for i,ch in ipairs(chars) do
        local left=i>split
        local row=left and i-split-1 or i-1
        local x=left and 146 or 236
        local y=(left and 318 or 377)-row*step
        local glyph=inscription(ch,x,y,size,brush,left and 0xeed3a1 or 0xffefcb)
        glyphs[i]={node=glyph,y=y}
    end
    line(91,393,91,321,.45,0x999e9879)
    line(91,393,106,393,.55,0xcac7ab7c)
    if showContinue then
        line(97,112,126,112,.6,0xbfb99a68)
        box(139,100,49,24,0xff254247)
        line(139,100,187,100,.65,0xffb49b70)
        line(139,100,139,105,.55,0xffb49b70)
        line(187,100,187,105,.55,0xffb49b70)
        inscription("空格",163,113,14,body,0xffe3af)
        inscription("启卷",218,113,17,brush,0xf0d9ae)
    end
    local age=0
    plate:schedule(function(dt)
        age=age+dt
        for i,g in ipairs(glyphs) do
            local f=math.min(1,math.max(0,(age-(i-1)*.035)/.32))
            g.node.opacity=.35+.65*f;g.node.y=g.y-4*(1-f)^2
        end
        return age>.32+#glyphs*.035
    end)
    return plate
end
