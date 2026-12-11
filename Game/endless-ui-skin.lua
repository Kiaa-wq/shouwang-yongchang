local D,V=Dora,Dora.Vec2
local UI=require("Game.endless-card-view")
local S={}
local path="Game/assets/images/ui/endless/"
function S.image(parent,file,x,y,w,h)
    local n=assert(D.Sprite(file),file)
    n.position=V(x,y);n.scaleX,n.scaleY=w/n.width,h/n.height;n:addTo(parent)
    return n
end
function S.plate(parent,x,y,w,h,c)
    local n=D.DrawNode();n:addTo(parent)
    n:drawPolygon({V(x,y),V(x+w,y),V(x+w,y+h),V(x,y+h)},D.Color(c))
    return n
end
function S.label(parent,text,x,y,size,color,title)
    local n=UI.label(parent,title and UI.font.title or UI.font.body,size,x,y,color)
    n.text=text;return n
end
-- Lacquered signs have clipped corners and brass corner fittings.
function S.sign(parent,x,y,w,h,fill)
    local n=D.DrawNode();n:addTo(parent)
    local function oct(inset,cut,c)
        local l,b=x+inset,y+inset
        local r,t=x+w-inset,y+h-inset
        n:drawPolygon({V(l+cut,b),V(r-cut,b),V(r,b+cut),V(r,t-cut),
            V(r-cut,t),V(l+cut,t),V(l,t-cut),V(l,b+cut)},D.Color(c))
    end
    oct(0,6,0xff493522);oct(1,5,0xffbe9e65);oct(2.5,4,fill or 0xff29302d)
    for _,side in ipairs({x+7,x+w-7}) do
        n:drawDot(V(side,y+h/2),1.5,D.Color(0xffc6a46d))
    end
    return n
end
function S.button(parent,x,y,w,h,text,action,primary)
    local n=D.Node();n.size=D.Size(w,h);n.position=V(x,y);n:addTo(parent)
    if primary then
        S.image(n,path.."lobby/lacquer.png",w/2,h/2,w,h)
    else S.sign(n,0,0,w,h,0xff32342f) end
    local caption=S.label(n,text,w/2,h/2,math.min(20,math.floor(h*.45)),0xffe6b8)
    local highlight=S.plate(n,w*.18,3,w*.64,1.5,0xffffd58a)
    highlight.visible=false
    n:slot("MouseMove",function() highlight.visible=n.touchEnabled end)
    n:slot("MouseLeave",function() highlight.visible=false end)
    n.touchEnabled=true;n:slot("Tapped",action)
    return n,caption
end
function S.ledgerBook(parent)
    return S.image(parent,path.."stations/book.jpg",480,282,906,421)
end
function S.paper(parent,x,y,w,h)
    S.plate(parent,x+2,y-3,w,h,0x88231a19)
    S.image(parent,path.."upgrade_cards/backgrounds/paper.png",x+w/2,y+h/2,w,h)
    S.plate(parent,x+8,y+8,w-16,1,0x997c5c34)
    S.plate(parent,x+8,y+h-9,w-16,1,0x997c5c34)
end
function S.scene(parent,kind)
    return S.image(parent,path.."stations/"..kind..".jpg",480,270,960,540)
end
function S.taskGuide(parent,width)
    local root=D.Node();root.position=V(16,270);root:addTo(parent)
    local bg=S.plate(root,0,-1,1,1,0xdd25302d)
    S.plate(root,0,-19,2,19,0xffc49b59)
    S.plate(root,7,-17,14,14,0xff934731)
    S.label(root,"令",14,-10,11,0xffedd1,true)
    local title=S.label(root,"",29,-10,13,0xffdd98,true);title.anchor=V(0,.5)
    local body=S.label(root,"",10,-22,12,0xf3e7cc)
    body.anchor=V(0,1);body.alignment="Left";body.lineGap=7
    local lastHeading,lastText
    return function(heading,text)
        root.visible=text~=""
        if heading==lastHeading and text==lastText then return end
        lastHeading,lastText=heading,text
        if not root.visible then return end
        title.text=heading
        body.textWidth=D.Label.AutomaticWidth
        body.text=text
        local preferred=math.min(235,math.ceil(body.width*body.scaleX)+20)
        local w=math.max(width or 171,preferred,math.ceil(title.width*title.scaleX)+39)
        body.textWidth=(w-20)/body.scaleX
        bg.scaleX=w
        bg.scaleY=22+math.ceil(body.height*body.scaleY)+7
    end
end
function S.mast(parent,title)
    S.sign(parent,28,451,286,65,0xf5262926)
    S.label(parent,title,171,484,34,0xffe4ac,true)
end
return S
