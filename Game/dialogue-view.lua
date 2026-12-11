local D,V=Dora,Dora.Vec2
local M={}
function M.new(root,bodyFont)
    local dialog=D.Node();dialog:addTo(root)
    local dialogScale=.84
    local dialogX=(960-960*dialogScale)/2
    dialog.position=V(dialogX,4)
    dialog.scaleX,dialog.scaleY=dialogScale,dialogScale
    local function label(x,y,size)
        local n=D.Label(bodyFont or "Game/assets/fonts/market-kai.ttf",size)
        n.position=V(x,y);n:addTo(dialog);return n
    end
    local tide=D.Sprite("Game/assets/images/ui/tide-impression.png")
    tide.textureRect=D.Rect(0,125,2118,490)
    tide.size=D.Size(2118,490)
    tide.scaleX,tide.scaleY=930/2118,145/490
    tide.position=V(480,76);tide:addTo(dialog)
    local textLeft=186
    local speaker=D.Label("Game/assets/fonts/LXGWWenKai-Regular.ttf",23)
    speaker.anchor=V(0,.5);speaker.alignment="Left";speaker.position=V(textLeft,111);speaker.color3=D.Color3(0xffd9a0);speaker:addTo(dialog)
    local say=label(textLeft,76,22);say.anchor=V(0,.5);say.color3=D.Color3(0xfff3dd)
    say.alignment="Left"
    return {write=require("Game.typewriter").new(say,true),node=dialog,speaker=speaker,body=say,label=label,x=dialogX,scale=dialogScale}
end
local keys={["登记的人"]="town-resident-face",["陈石头"]="portrait-1",["陈阿桑"]="chen-asang-face",["陈老爹"]="chen-father-face",["王沛"]="wang-pei-face",
    ["王德"]="wang-de-face",["王叔杲"]="wang-shugao-face",["赤目"]="portrait-7",["孩子"]="shelter-child-face",["乡兵"]="special-5",
    ["王小七"]="wang-xiaoqi-face",["母亲"]="child-mother-face",["孩子的母亲"]="child-mother-face",["百姓"]="town-resident-face",["乡亲"]="town-resident-face",["渔民"]="coast-fisher-face",["乡人"]="town-resident-face",["修墙百姓"]="town-resident-face",["抬担架的乡人"]="town-resident-face"}
function M.portrait(view,name)
    local key=keys[name:match("^(.-)（") or name]
    if not key then return end
    local file=key=="portrait-1" and "Game/assets/images/characters/chen/portrait.png" or "Game/assets/images/story/"..key..".png"
    local face=D.Sprite(file)
    face.scaleX,face.scaleY=108/face.width,108/face.height
    face.position=V(104,77);face:addTo(view.node)
    return face
end
return M
