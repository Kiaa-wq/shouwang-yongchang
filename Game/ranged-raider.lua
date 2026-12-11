-- Coordinates are relative to the belt, facing right. Each row describes
-- both grips and weapon pitch so mirrored enemies share the same contacts.
local R={}
R.types={
 [1]={name="弓手",reach=235,duration=1.42,release=.70,art="bow",bag="bow-case",width=52,pivot=.518,
 keys={{0,11,10,0,8,-31},{.18,13,14,-13,32,-22},{.36,18,19,6,21,-8},{.63,28,23,-3,23,0},{.70,28,23,-5,23,0},{.76,27,23,-10,25,0},{1,11,10,0,8,-31}}},
 [6]={name="火铳手",reach=380,duration=2.55,release=.69,art="handgonne",bag="belt-pouch",width=53,pivot=.62,
 keys={{0,17,13,2,11,8},{.18,15,15,-11,2,25},{.36,16,18,8,22,18},{.54,24,21,7,20,0},{.69,24,21,7,20,0},{.74,17,23,1,21,12},{1,17,13,2,11,8}}}
}
function R.grips(a)
 local spec=R.types[a.ranged]
 local t=a.state=="volley" and math.min(1,a.t/spec.duration) or 0
 for i=2,#spec.keys do
  local l,r=spec.keys[i-1],spec.keys[i]
  if t<=r[1] then
   local u=(t-l[1])/(r[1]-l[1]);u=u*u*(3-2*u)
   local function v(j) return l[j]+(r[j]-l[j])*u end
   return v(2),v(3),v(4),v(5),v(6),t
  end
 end
end
function R.arm(x,y,tx,ty)
 local dx,dy=tx-x,ty-y
 local d=math.max(2,math.min(30.9,math.sqrt(dx*dx+dy*dy)))
 local elbow=math.acos((d*d-16*16-15*15)/(2*16*15))
 local upper=math.atan(dx,-dy)-math.atan(15*math.sin(elbow),16+15*math.cos(elbow))
 return math.deg(upper),math.deg(elbow)
end
return R
