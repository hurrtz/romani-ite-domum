extends RefCounted

# A key consists of a plot, a member of its cast and the type of team.
# Builders and workshop staff may be on the same road at handover.
const NONE := Vector3i(-1,-1,-1)
const SHOP := 0
const BUILD := 1
const RETURN := 2

var feet := {}
var projected:={}
var offset:=Vector2.ZERO
var cell := -1
var team := SHOP

func clear() -> void:
	feet.clear()
	projected.clear()
	cell=-1
	team=SHOP

func place(role: int, p: Vector2) -> void:
	if cell>=0:
		mark(cell,role,p,team)

func mark(site: int, role: int, p: Vector2, group := SHOP) -> void:
	register(Vector3i(site,role,group),p,p+offset)

func register(key:Vector3i,p:Vector2,screen:Vector2) -> void:
	feet[key]=p
	projected[key]=screen

func find(at: Vector2, raised:=false) -> Vector3i:
	var visible:=projected if raised else feet
	var nearest := NONE
	var distance := 1.0
	for key in visible:
		var d: Vector2 = (visible[key]-at-Vector2(0,17))/Vector2(9,19)
		if d.length_squared()<=distance:
			nearest=key
			distance=d.length_squared()
	return nearest
