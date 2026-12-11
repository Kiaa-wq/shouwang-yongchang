local function point(x,y) return {x=x,y=y} end
Dora = {Vec2=point}
local function node(x,y,touch)
    local button = {x=x,y=y,width=60,height=30,touchEnabled=touch,visible=true,children={},taps=0}
    function button:eachChild(callback)
        for _,child in ipairs(self.children) do
            if callback(child) then return true end
        end
        return false
    end
    function button:convertToWorldSpace(p)
        return point(self.x+p.x-self.width/2,self.y+p.y-self.height/2)
    end
    function button:emit(event)
        assert(event=="Tapped")
        self.taps=self.taps+1
    end
    return button
end

local Focus = require("Game.focus")
local root, sheet = node(0,0), node(0,0)
local resume, home, travel = node(540,460,true), node(667,460,true), node(280,200,true)
local disabled, hidden = node(544,415,false), node(541,440,true)
root.children={sheet};sheet.children={home,travel,resume,disabled,hidden}
hidden.visible=false
local focus=Focus.new(root,resume)
assert(focus.current()==resume)
assert(focus.key("Right") and focus.current()==home)
assert(focus.key("Enter") and home.taps==1)
assert(focus.key("Left") and focus.current()==resume)
assert(focus.key("Down") and focus.current()==travel)
assert(not focus.key("Space") and travel.taps==0)
assert(focus.key("Up") and focus.current()==resume)
assert(not focus.key("j") and resume.taps==0)

local nested=node(0,0)
local new=node(550,370,true)
nested.children={new};sheet.children[#sheet.children+1]=nested
assert(focus.key("Down") and focus.current()==new,"new touch buttons must be found automatically")
new.touchEnabled=false
assert(focus.current()==resume,"a disabled button cannot keep focus")

local called=0
focus.add(disabled,function() called=called+1 end)
assert(focus.key("Down") and focus.current()==disabled)
assert(focus.key("Return") and called==1 and disabled.taps==0)
sheet.visible=false
assert(not focus.current() and not focus.key("Return"),"hidden parents must exclude descendants")

local title, start, training = node(0,0), node(200,400,true), node(200,280,true)
title.children={training,start}
local titleFocus=Focus.new(title,start,true)
assert(titleFocus.key("Right") and titleFocus.current()==training)
assert(titleFocus.key("Left") and titleFocus.current()==start)
assert(titleFocus.key("Down") and titleFocus.current()==training)
assert(titleFocus.key("Up") and titleFocus.current()==start)
titleFocus.key("Right");titleFocus.reset()
assert(titleFocus.current()==start)
print("Keyboard focus defaults, direction, dynamic pointer controls, visibility and common confirmation checked")
