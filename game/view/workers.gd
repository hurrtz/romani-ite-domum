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
var selected := NONE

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

func draw(on) -> void:
	if selected==NONE or not feet.has(selected) or not on.show_marker:
		return
	var p: Vector2 = feet[selected].round()
	var low := p-Vector2(0,41+roundi(sin(on.elapsed*4)*1.5))
	for i in 7:
		var w := i+2
		on.draw_rect(Rect2(low+Vector2(-w,-i-1),Vector2(w*2+1,3)),Color("24162a"))
	for i in range(1,7):
		on.draw_rect(Rect2(low+Vector2(-i,-i),Vector2(2*i+1,1)),Color("ffe166") if i<6 else Color("fff7cf"))
	for side in [-1,1]:
		var end := p+Vector2(side*12,0)
		for rise in [-1,1]:
			var corner := end+Vector2(-side*5,rise*2)
			on.draw_line(end,corner,Color("312332"),2.6)
			on.draw_line(end,corner,Color("ffdf73"),1.2)
