extends RefCounted

# A short walk at street pace, with a proper halt at each end. Use
# distance covered for the feet, including the first and last stride.
const PACE:=preload("../core/workplaces.gd").WALK
const STRIDE:=38.

static func between(a:Vector2,b:Vector2,time:float,pause:float,bow:=0.,cycle:=STRIDE) -> Dictionary:
	var span:=a.distance_to(b)
	var travel:=span/PACE
	var lap:=travel+pause
	var clock:=fposmod(time,2.*lap)
	var returning:=clock>=lap
	var t:=clock-lap if returning else clock
	var walking:=t<travel
	var u:=minf(t/travel,1.)
	var x:=1.-u if returning else u
	var point:=a.lerp(b,x)+Vector2(0.,bow*4.*x*(1.-x))
	var frame:=floori((u*span/cycle)*8.)%8 if walking else floori((t-travel)*4.)%8
	var left:bool=returning if b.x>a.x else not returning
	if t>travel+.46*pause:left=not left
	var tangent:=(b-a+Vector2(0.,bow*4.*(1.-2.*x)))*(-1. if returning else 1.)
	return {"point":point,"left":left,"walking":walking,"frame":frame,"toward":tangent}
