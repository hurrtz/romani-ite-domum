extends RefCounted

const Lens=preload("lens.gd")

const Frames=preload("frames.gd")
const Face=preload("heading.gd")
const G = preload("../core/grid.gd")
const Herd = preload("../core/wildlife.gd")
const GAME = preload("../art/wildlife.png")
const SIZE := Vector2(80,72)
enum Gait { ALERT, GRAZE, WALK, FALL }
# The row of a run by the way it goes (heading.gd): the slanting ones, then
# across, down and up. Each is one round of the gait, and three of them
# cover an edge, so that a hoof on the ground stays where it is.
const RUNS := [2,2,12,12,15,15,18,21]
const ROUNDS := 3
const SECONDS := 3./10. # to a tick
const PACE := 10. # pictures a second while the head moves
# The first pictures of a grazing row lower the head, the rest nibble.
const BOW := 5

# Halting, an animal looks round or grazes, and has its head up again when
# it goes on. One that a hunter holds up does both in turn.
static func halt(a: Dictionary, elapsed: float) -> Array:
	var key:=posmod(G.seed_key(a.home)*13+int(a.get("cycle",0)),47)
	var stay:float=maxf(a.get("next",a.arrived)-a.arrived,1.)
	var t:=elapsed
	var turn:=0
	if t>=stay:
		t-=stay
		stay=20.
		turn=1+floori(t/stay)
		t=fmod(t,stay)
	if (key+turn)%3:
		var into:=int(t*SECONDS*PACE)
		var left:=int((stay-t)*SECONDS*PACE)
		var depth:=mini(into,left)
		if depth<BOW:return [Gait.GRAZE,depth]
		var nibble:=int((t*SECONDS-BOW/PACE)*6.)%20
		return [Gait.GRAZE,BOW+(nibble if nibble<=10 else 20-nibble)]
	var glance:=int(t*SECONDS*PACE)-key%6
	return [Gait.ALERT,glance if glance>0 and glance<16 else 0]

static func motion(a: Dictionary, tick: float) -> Dictionary:
	var start := Herd.ground(a,a.from,Lens.turn)
	var dest := Herd.ground(a,a.cell,Lens.turn)
	var flip: bool = start.x>dest.x or (start==dest and a.home%2==1)
	if a.has("dead"):
		# A carcass lies for 300 GF, then fades (RttR noAnimal::Die).
		var gone:=clampf((tick-a.dead)/float(Herd.CARCASS),0.,1.)
		return {"pos":dest,"flip":flip,"pose":Gait.FALL,"frame":fallen((tick-a.dead)*SECONDS),"dead":true,"opacity":1.-smoothstep(.7,1.,gone)}
	if tick<a.arrived and a.arrived>a.left:
		var step := clampf((tick-a.left)/(a.arrived-a.left),0,1)
		var walk := start.lerp(dest,step)
		return {"pos":walk,"flip":flip,"pose":Gait.WALK,"way":Face.of(dest-start),"frame":roundi(step*16*ROUNDS)%16}
	var pose := halt(a,maxf(tick-a.arrived,0.))
	return {"pos":dest,"flip":flip,"pose":pose[0],"frame":pose[1]}

# Hit or worn out, it goes down within a second and lies on its side.
static func fallen(seconds: float) -> int:
	return clampi(int(seconds*PACE),0,15)

static func row(kind: int, anim: Dictionary) -> int:
	if anim.pose!=Gait.WALK:return 4*kind+anim.pose
	var first:int=RUNS[anim.way]
	return 4*kind+first if first==Gait.WALK else first+kind

static func collect(on: Node2D, objects: Array) -> void:
	var s: Dictionary = on.model.s
	for a in s.wildlife:
		if a.has("return_at") or a.has("hunter") or a.has("gone") or not on.model.sees(a.cell):
			continue
		if not on.visible_area.grow(88).has_point(Lens.pos(a.cell)):
			continue
		var anim := motion(a,s.tick+on.fraction)
		objects.append([anim.pos.y,"wild",anim.pos,a.kind,anim])

static func draw(on: Node2D, kind: int, anim: Dictionary) -> void:
	var p: Vector2 = anim.pos
	var src := Rect2(Vector2(anim.frame,row(kind,anim))*SIZE*2.,SIZE*2.)
	Frames.transform(on,p.round(),0.,Vector2(-1 if anim.flip else 1,1)*Frames.scale(on))
	on.draw_texture_rect_region(GAME,Rect2(Vector2(-40,-62),SIZE),src,Color(1,1,1,anim.get("opacity",1.0)))
	Frames.cast(on,GAME,Rect2(Vector2(-40,-62),SIZE),src,Vector2.ZERO)
	Frames.transform(on,Vector2.ZERO)
