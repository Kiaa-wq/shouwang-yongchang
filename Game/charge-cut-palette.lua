local palettes = {
    ["black-gold"] = {directory="charge-cut-black-gold", echo="ink-cut", tint=0x7d6851},
    ["bright-gold"] = {directory="charge-cut-bright-gold", echo="charge-cut-bright-gold/echo", tint=0xffffff},
}
local triple = {directory=palettes["bright-gold"].directory, echo=palettes["bright-gold"].echo, tint=palettes["bright-gold"].tint, bladeDirectory="charge-cut-triple"}
return triple
