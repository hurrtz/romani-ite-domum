extends RefCounted

const G = preload("../core/grid.gd")
const Herd = preload("../core/wildlife.gd")
const GAME = preload("../art/wildlife.png")
const SIZE := Vector2(80,72)
enum Gait { ALERT, GRAZE, WALK, RUN }

static func ground(a: Dictionary, plot: int) -> Vector2:
	# Leave individual hoof prints slightly in front of the tree root.
	return G.pos(plot)+Vector2(posmod(a.home*7,21)-10,10+posmod(a.home,5))

static func motion(a: Dictionary, tick: float) -> Dictionary:
	var start := ground(a,a.from)
	var dest := ground(a,a.cell)
	var flip: bool = start.x>dest.x or (start==dest and a.home%2==1)
	if tick<a.arrived and a.arrived>a.left:
		var step := clampf((tick-a.left)/(a.arrived-a.left),0,1)
		var walk := start.lerp(dest,step)
		var gait := 3 if a.kind==Herd.HARE else 2
		return {"pos":walk,"flip":flip,"pose":Gait.WALK,"frame":int(step*16*gait)%16}
	var elapsed: float = tick-a.arrived
	var period := 21.0 if a.kind==Herd.HARE else 28.0
	var phase := fmod(elapsed,period*2)
	if phase<period:
		return {"pos":dest,"flip":flip,"pose":Gait.GRAZE,"frame":int(phase*16/period)}
	return {"pos":dest,"flip":flip,"pose":Gait.ALERT,"frame":int((phase-period)*16/period)}

static func collect(on: Node2D, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for a in s.wildlife:
		if a.has("return_at") or a.has("hunter"):
			continue
		if not on.visible_area.grow(88).has_point(G.pos(a.cell)):
			continue
		var anim := motion(a,s.tick+on.fraction)
		objects.append([anim.pos.y,"wild",anim.pos,a.kind,anim])

static func draw(on: Node2D, kind: int, anim: Dictionary) -> void:
	var p: Vector2 = anim.pos
	var src := Rect2(Vector2(anim.frame,4*kind+anim.pose)*SIZE,SIZE)
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if anim.flip else 1,1))
	on.draw_texture_rect_region(GAME,Rect2(Vector2(-40,-62),SIZE),src,Color(1,1,1,anim.get("opacity",1.0)))
	on.draw_set_transform(Vector2.ZERO)
