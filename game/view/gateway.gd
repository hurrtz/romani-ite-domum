extends RefCounted

# The old gate of a chapter on its ground and in the windows: the stone arch,
# turned to the diagonal as in Settlers II, and the film of light in its opening. Asleep the film is dark and drifts
# slowly. Awake it is bright and quick, and its light falls on the stones.
const Gate=preload("../core/gate.gd")
const Lens=preload("lens.gd")
const Pen=preload("brush.gd")
const ARCH=preload("../art/gate.png")
const FILM=preload("../art/gate_film.png")
const SPILL=preload("../art/gate_spill.png")
# Two picture pixels to a world unit, as artwork/gate.mjs draws them.
const DENSITY:=2.
const CELL:=Vector2(240,300)
const FOOT:=Vector2(113,242)
const PANE:=Vector2(80,153)
const SILL:=Vector2(47,136)
const LOOP:=24
const PACE:=[4.,12.]
# About the middle between its feet, for clicks, glows and the camera. The
# near foot stands DEEP below that point.
const HEIGHT:=117.
const DEEP:=20.
const WIDTH:=84.
const HEART:=Vector2(-3,-34)
const LIGHT:=Color("b8f4ff")
const WAKING:=30.

static func collect(on,objects:Array) -> void:
	var s:Dictionary=on.model.s
	var cell:=Gate.at(s)
	if cell<0 or not on.model.charted(cell):return
	var p:=Lens.pos(cell)
	if on.visible_area.has_point(p):objects.append([p.y,"gate",p])

# The game often stands still at the very moment the gate wakes, so it
# shines from the first tick and only grows brighter after that.
static func light(s:Dictionary,fraction:=0.) -> float:
	return clampf(.6+.4*(s.tick-s.campaign.done+fraction)/WAKING,0.,1.) if Gate.awake(s) else 0.

static func covers(s:Dictionary,pos:Vector2) -> bool:
	if not Gate.found(s):return false
	var p:=pos-Lens.ground(s,Gate.at(s))
	return absf(p.x)<WIDTH*.5 and p.y<=DEEP and p.y>=-HEIGHT

# The film moves by the player's clock, as the colours of the gate in
# Settlers II do: as quick in every game speed, and in a paused game too.
static func moment() -> float:
	return Time.get_ticks_msec()*.001

static func stand(on,p:Vector2) -> void:
	# A quarter turn of the view shows it along the other diagonal.
	var other:=Lens.turn&1==1
	if other:Pen.reflect(on,p)
	draw(on,p,moment(),light(on.model.s,on.fraction),1.,on.frost)
	if other:Pen.Frames.transform(on,Vector2.ZERO)

# `power` runs from asleep to awake. A window passes its own clock.
static func draw(on,p:Vector2,t:float,power:float,scale:=1.,frost:=0.,tint:=Color.WHITE) -> void:
	if power<1.:pane(on,p,0,t,scale,tint)
	if power>0.:pane(on,p,1,t,scale,Color(tint,tint.a*power))
	var k:=scale/DENSITY
	var box:=Rect2((p-FOOT*k).round(),CELL*k)
	if frost<1.:on.draw_texture_rect_region(ARCH,box,Rect2(Vector2.ZERO,CELL),tint)
	if frost>0.:on.draw_texture_rect_region(ARCH,box,Rect2(Vector2(0,CELL.y),CELL),Color(tint,tint.a*frost))
	if power<=0.:return
	on.draw_texture_rect(SPILL,box,false,Color(tint,tint.a*power*(.8+.2*sin(t*2.1))))
	for i in 11:
		var age:=fmod(t*(.21+.013*i)+i*.37,1.)
		var across:=sin(i*9.7)*17.+sin(t*1.3+i)*3.
		var way:=Vector2(across,across*.5-4.-age*62.)*scale
		var size:=maxf(1.,roundf((2.-age)*scale*.6))
		on.draw_rect(Rect2((p+way).round(),Vector2.ONE*size),Color(LIGHT,tint.a*power*sin(age*PI)*.85))

static func pane(on,p:Vector2,row:int,t:float,scale:float,tint:Color) -> void:
	var k:=scale/DENSITY
	# Whole pixels with the arch, which is rounded once at its corner.
	var corner:Vector2=(p-FOOT*k).round()+(FOOT-SILL)*k
	on.draw_texture_rect_region(FILM,Rect2(corner,PANE*k),Rect2(Vector2(floori(t*PACE[row])%LOOP,row)*PANE,PANE),tint)

# On the chart and the small map: a tiny arch.
static func mark(on,p:Vector2,size:float,awake:bool) -> void:
	for grow in [1.6,0.]:
		var r:float=size*.72+grow
		var tone:=Color("1b1a28") if grow else (LIGHT if awake else Color("cfc3ae"))
		on.draw_circle(p-Vector2(0,size*.35),r,tone)
		on.draw_rect(Rect2(p-Vector2(r,size*.35),Vector2(2.*r,size*1.05+grow)),tone)
	var inner:=size*.36
	var film:=Color("2b94e2") if awake else Color("213c4b")
	on.draw_circle(p-Vector2(0,size*.3),inner,film)
	on.draw_rect(Rect2(p-Vector2(inner,size*.3),Vector2(2.*inner,size)),film)

# As tall as `height`, standing in the middle of a box or a badge.
static func icon(on,middle:Vector2,height:float,awake:bool,t:=0.) -> void:
	var scale:=height/(HEIGHT+DEEP)
	draw(on,middle+Vector2(0,height*.5-DEEP*scale),t,1. if awake else 0.,scale)
