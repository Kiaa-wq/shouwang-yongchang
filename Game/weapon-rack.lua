return function(root,x)
    local rack=assert(Dora.Sprite("Game/assets/images/ui/training-armory.png"))
    rack.anchor=Dora.Vec2(.5,0)
    rack.position=Dora.Vec2(x,90)
    rack.scaleX=150/rack.width
    rack.scaleY=rack.scaleX
    rack:addTo(root)
    return rack
end
