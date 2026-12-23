extends RefCounted

const Lens=preload("lens.gd")

const Frames=preload("frames.gd")
const G = preload("../core/grid.gd")
const Herd = preload("../core/wildlife.gd")
const GAME = preload("../art/wildlife.png")
const SIZE := Vector2(80,72)
enum Gait { ALERT, GRAZE, WALK, RUN }

static func motion(a: Dictionary, tick: float) -> Dictionary:
	var start := Herd.ground(a,a.from,Lens.turn)
	var dest := Herd.ground(a,a.cell,Lens.turn)
	var flip: bool = start.x>dest.x or (start==dest and a.home%2==1)
	if a.has("dead"):
		# A carcass lies for 300 GF, then fades (RttR noAnimal::Die).
		var gone:=clampf((tick-a.dead)/float(Herd.CARCASS),0.,1.)
		return {"pos":dest,"flip":flip,"pose":Gait.ALERT,"frame":0,"dead":true,"opacity":1.-smoothstep(.7,1.,gone)}
	if tick<a.arrived and a.arrived>a.left:
		var step := clampf((tick-a.left)/(a.arrived-a.left),0,1)
		var walk := start.lerp(dest,step)
		var gait := 3 if a.kind==Herd.HARE else 4
		return {"pos":walk,"flip":flip,"pose":Gait.WALK,"away":dest.y<start.y,"frame":roundi(step*16*gait)%16}
	var elapsed: float = tick-a.arrived
	var period := 21.0 if a.kind==Herd.HARE else 28.0
	var phase := fmod(elapsed+posmod(G.seed_key(a.home)*13,47),period*2)
	if phase<period:
		return {"pos":dest,"flip":flip,"pose":Gait.GRAZE,"frame":int(phase*16/period)}
	return {"pos":dest,"flip":flip,"pose":Gait.ALERT,"frame":int((phase-period)*16/period)}

static func collect(on: Node2D, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for a in s.wildlife:
		if a.has("return_at") or a.has("hunter") or not on.model.sees(a.cell):
			continue
		if not on.visible_area.grow(88).has_point(Lens.pos(a.cell)):
			continue
		var anim := motion(a,s.tick+on.fraction)
		objects.append([anim.pos.y,"wild",anim.pos,a.kind,anim])

static func draw(on: Node2D, kind: int, anim: Dictionary) -> void:
	var p: Vector2 = anim.pos
	var row:int=12+kind if anim.get("away",false) else 4*kind+anim.pose
	var src := Rect2(Vector2(anim.frame,row)*SIZE*2.,SIZE*2.)
	var tilt:=0.
	if anim.get("dead",false):
		tilt=(-1. if anim.flip else 1.)*PI*.5
		p+=Vector2(0,-6)
	Frames.transform(on,p.round(),tilt,Vector2(-1 if anim.flip else 1,1)*Frames.scale(on))
	on.draw_texture_rect_region(GAME,Rect2(Vector2(-40,-62),SIZE),src,Color(1,1,1,anim.get("opacity",1.0)))
	if not tilt:Frames.cast(on,GAME,Rect2(Vector2(-40,-62),SIZE),src,Vector2.ZERO)
	Frames.transform(on,Vector2.ZERO)
