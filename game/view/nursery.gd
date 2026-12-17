extends RefCounted

const G = preload("../core/grid.gd")
const Trees = preload("../core/forester.gd")
const Way = preload("walkway.gd")
const Walk = preload("forestry.gd")
const Pen = preload("brush.gd")
const HANDS = preload("../art/forester_atlas.gd")
const Doors = preload("doors.gd")

static func job(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var task: Dictionary = b.tending
	var root := Walk.root(town.s,task.tree)
	var lean:=signf(root.x-G.pos(task.trail[-2]).x)
	var path:=Way.trail(town.s,task.trail,Doors.entry(town.s,cell),root+Vector2(-13*lean,2))
	var elapsed: float = b.progress
	if not b.paused and town.connected(cell):
		elapsed += town.STEP*town.rate(b.kind)*alpha
	var ends := Trees.times(task)
	var stage := Trees.phase(task,elapsed)
	var start: float = ends[stage-1] if stage else 0.0
	var fraction := clampf((elapsed-start)/(ends[stage]-start),0,1)
	var flip := path[-1].x>root.x
	var worker: Vector2 = path[-1]
	var id := 0
	var face := 0
	if stage in [Trees.Phase.LEAVE,Trees.Phase.HOME]:
		var depart := stage==Trees.Phase.LEAVE
		var point := maxf(0,(elapsed-.16)/(ends[0]-.16)) if depart else maxf(0,(ends.back()-elapsed-.16)/(ends.back()-start-.16))
		worker = Way.along(path,point)
		var heading := Way.along(path,point+.02)-Way.along(path,point-.02)
		if not depart:
			heading = -heading
		face = int(heading.x<0)+2*int(heading.y<0)
		flip = false
		id = 8*face+int((elapsed-start)*12)%8
	elif stage==Trees.Phase.DIG:
		id = 32+int(fraction*32)%16
	elif stage==Trees.Phase.PLANT:
		id = 48+mini(23,int(fraction*24))
	else:
		id = 72+mini(23,int(fraction*24))
	return {"visible":elapsed>=.16 and elapsed<ends.back()-.16,"pos":worker,"root":root,"phase":stage,"flip":flip,"frame":id,"face":face,"fraction":fraction,"tree":task.tree}

static func draw(on: Node2D, data: Dictionary) -> void:
	if not data.visible:
		return
	var p: Vector2 = data.pos
	var culture: int = on.model.s.culture
	if data.phase==Trees.Phase.HOME:
		on.draw_line(p-Vector2(7,0),p+Vector2(7,0),Color("31243866"),4)
		Pen.person(on,culture,21,data.face,Pen.Pose.WALK,data.frame%8,p)
		return
	if data.phase in [Trees.Phase.DIG,Trees.Phase.PLANT,Trees.Phase.WATER]:
		for i in 12:
			var offset := Vector2((i*5)%18-9,(i*i)%7-3)
			var color := Color("75432d") if i%2 else Color("af6b38")
			on.draw_line(data.root+offset,data.root+offset+Vector2(4,0),color,2)
	var index: int = culture*96+data.frame
	on.draw_set_transform(p.round(),0.0,Vector2(-1 if data.flip else 1,1))
	Pen.Frames.draw(on,HANDS,index,Vector2.ZERO)
	on.draw_set_transform(Vector2.ZERO)
