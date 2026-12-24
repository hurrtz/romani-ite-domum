extends RefCounted

# All that the view keeps from one picture to the next for one town, and the
# places at which its people were just drawn. life.gd puts on the cast of
# whoever owns the next object.
const Workers=preload("workers.gd")
const Lens=preload("lens.gd")
var town
var staff:=Workers.new()
var channels:={}
var piers:={}
var farms:={}
var walkers:={}
var carriers:={}
var lifters:={}
var mules:={}
var rigs:={}
var trail:={}
var aims:={}
var drifts:={}
var motion:={}
var lagging:={}
var trail_time:=-1.
var static_revision:=-1
# The ground on which anything of this town can stand, as the map is turned.
var box:=Rect2()
var ready_for:=-1

func _init(owner=null) -> void:
	town=owner

func halt() -> void:
	trail.clear()
	motion.clear()
	drifts.clear()

func forget() -> void:
	staff.clear()
	halt()

func survey() -> void:
	box=Rect2()
	for group in [town.s.sites,town.s.roads]:
		for cell in group:
			var p:=Lens.pos(cell)
			box=box.expand(p) if box.position or box.size else Rect2(p,Vector2(.01,.01))
