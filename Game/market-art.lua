local D,V=Dora,Dora.Vec2
return function(parent,x,y,key)
    local n=D.DrawNode();n.position=V(x,y);n:addTo(parent)
    local function color(c) return D.Color(0xff000000+c) end
    local function poly(c,...)
        local a={...};local p={}
        for i=1,#a,2 do p[#p+1]=V(a[i],a[i+1]) end
        n:drawPolygon(p,color(c))
    end
    local function line(x1,y1,x2,y2,r,c) n:drawSegment(V(x1,y1),V(x2,y2),r,color(c)) end
    local function dot(a,b,r,c) n:drawDot(V(a,b),r,color(c)) end
    if key=="iron" then
        for _,o in ipairs({{-10,-8},{8,5}}) do
            local a,b=o[1],o[2]
            poly(0x6d8081,a-20,b+1,a+6,b+12,a+22,b+6,a-5,b-6)
            poly(0xbbc7be,a-20,b+1,a-5,b-6,a-5,b-14,a-21,b-6)
            poly(0x526064,a-5,b-6,a+22,b+6,a+20,b-2,a-5,b-14)
        end
    elseif key=="wood" then
        for _,o in ipairs({{-12,-8},{1,-13},{-6,3}}) do
            local a,b=o[1],o[2]
            line(a,b,a+24,b+14,7,0x9a6840);dot(a,b,7,0xe2bb81);dot(a,b,4,0x976c45);dot(a,b,2,0xdcb883)
            line(a+5,b+4,a+21,b+13,.7,0xc8945e)
        end
    elseif key=="thread" then
        poly(0x95633b,-19,24,19,24,19,18,12,15,12,-16,20,-19,20,-24,-19,-24,-19,-19,-12,-15,-12,15,-19,18)
        for i=-15,14,3 do line(-14,i,14,i+4,2,0xdec596) end
        line(14,-7,22,-18,1,0xdec596);line(22,-18,30,-15,1,0xdec596)
    elseif key=="饼" then
        dot(-7,-4,20,0xb77c47);dot(5,4,20,0xefc68a)
        for _,o in ipairs({{-4,9},{10,14},{8,-4},{-2,-2},{16,5}}) do line(o[1],o[2],o[1]+3,o[2]+1,.9,0x9a693c) end
    else
        if key=="饭" then
            dot(-10,6,11,0xf1dfb9);dot(3,9,14,0xf1dfb9);dot(15,5,9,0xf1dfb9)
            for i=-1,1 do line(i*9-4,8,i*9+3,12,3,0xa15c36) end
        else
            poly(0xc99c62,-27,3,-17,9,14,10,27,4,18,-2,-15,-3)
            line(-11,4,1,7,2,0xf2deb1);line(8,5,15,7,1,0x67956a)
        end
        poly(0x9fbcb1,-28,3,28,3,22,-10,10,-19,-9,-19,-22,-10)
        line(-27,3,27,3,1.5,0xefdfb9);line(-9,-20,10,-20,2,0xd2c298)
    end
end
