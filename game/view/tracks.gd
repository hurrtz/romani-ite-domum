extends Node2D

const Surface=preload("surface.gd")
const G=preload("../core/grid.gd")
const Way=preload("walkway.gd")
const Wood=preload("forestry.gd")
const Herd=preload("../core/wildlife.gd")

var village
var revision:=-1
var height:=-1
var tick:=-1
var routes:={}
var trails:={}

# Use the same waypoints as the worker or the travelling party. These
# marks on the grass are temporary. Only player streets carry freight.
static func feet(s: Dictionary, path: Array) -> PackedVector2Array:
	var cell:int=path.front()
	var door:=Way.Doors.entry(s,cell)
	if cell==s.mission.get("post"):
		var points:=PackedVector2Array([G.pos(cell)+door])
		for i in range(1,path.size()):points.append(G.pos(path[i]))
		return points
	var site:Dictionary=s.sites[cell]
	var end:=G.pos(path[-1])
	if site.kind in ["lodge","forester"]:
		end=Wood.root(s,path[-1])
		var side:=signf(end.x-G.pos(path[-2]).x)
		end+=Vector2(-16*side,8) if site.kind=="lodge" else Vector2(-13*side,2)
	elif site.has("hunt"):
		end=Herd.ground(s.wildlife[site.hunt.animal],path[-1])
	return Way.trail(s,path,door,end)

func refresh(town, life, version:=0) -> void:
	var changed:bool=village!=town or revision!=town.revision or height!=version
	height=version
	if not changed and tick==town.s.tick:return
	tick=town.s.tick
	var active:Dictionary=town.field_trips()
	if town.s.mission.get("stage")=="packing":
		active.erase(town.s.mission.post)
	if not changed and active==routes:return
	revision=town.revision
	village=town
	routes=active
	trails.clear()
	for cell in routes:
		if routes[cell].size()<2:continue
		var path:Array=routes[cell]
		if not town.s.sites.has(path.front()):
			var points:=PackedVector2Array()
			for n in path:
				if not town.sees(n):break
				points.append(G.pos(n))
			if points.size()>=2:trails[cell]=points
		elif town.s.sites[path.front()].kind=="quarry":
			trails[cell]=town.Granite.route(town.s,path)
		elif life.tours.has(cell):trails[cell]=life.tours[cell]
		else:trails[cell]=feet(town.s,path)
	queue_redraw()

func _draw() -> void:
	var rng:=RandomNumberGenerator.new()
	for cell in trails:
		var points:PackedVector2Array=trails[cell]
		rng.seed=cell
		var raised:=Surface.route(village.s,points)
		draw_polyline(raised,Color("76562f29"),10.)
		draw_polyline(raised,Color("c49c5550"),6.)
		for i in range(1,points.size()):
			var a:=points[i-1]
			var b:=points[i]
			var v:=a.direction_to(b)
			var side:=v.orthogonal()
			var length:=a.distance_to(b)
			for j in floori(length*.56):
				var center:=a+v*rng.randf_range(0,length)+side*rng.randf_range(-4.8,4.8)
				var tint:=Color("75493170") if j%3==0 else Color("edca775d")
				draw_rect(Rect2(Surface.Relief.lift(village.s,center).round(),Vector2(rng.randi_range(1,4),1)),tint)
			for step in floori(length/7.):
				var p:=a+v*(3.+7.*step)+side*(1.4 if step%2==0 else -1.4)
				draw_line(Surface.Relief.lift(village.s,p).round(),Surface.Relief.lift(village.s,p+v*2.7).round(),Color("64412e80"),1.8)
