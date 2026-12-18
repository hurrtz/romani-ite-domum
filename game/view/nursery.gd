extends RefCounted

const Lens=preload("lens.gd")

const G = preload("../core/grid.gd")
const Trees = preload("../core/forester.gd")
const Way = preload("walkway.gd")
const Field=preload("../core/field_walk.gd")
const Pen = preload("brush.gd")
const SAPLING=preload("../art/held_sapling_atlas.gd")
const HANDS = preload("../art/forester_atlas.gd")
const Doors = preload("doors.gd")

# The four added travel views follow the gardening cycle.
static func walk_frame(face:int,step:int) -> int:
	return (64 if face>=Pen.Face.RIGHT else 0)+8*face+step

static func job(town, cell: int, alpha: float) -> Dictionary:
	var b: Dictionary = town.s.sites[cell]
	var task: Dictionary = b.tending
	var elapsed: float = b.progress
	if not b.paused and town.Assignments.ready(b) and town.connected(cell):
		elapsed += town.STEP*town.rate(b.kind)*alpha
	var motion:=Field.motion(town.s,b.kind,task,elapsed,Vector2.INF,Lens.turn)
	var ends:Array=motion.ends
	var stage:int=motion.stage
	var start:float=motion.start
	var fraction:float=motion.fraction
	var root:Vector2=motion.root
	var path:PackedVector2Array=motion.route
	var flip:=path[-1].x>root.x
	var worker:Vector2=motion.pos
	var id := 0
	var face := 0
	if stage in [Trees.Phase.LEAVE,Trees.Phase.HOME]:
		var depart := stage==Trees.Phase.LEAVE
		var point:float=motion.walk
		var heading := Way.along(path,point+.02)-Way.along(path,point-.02)
		if not depart:
			heading = -heading
		face = Pen.Face.of(heading)
		flip = false
		id = walk_frame(face,int((elapsed-start)*12)%8)
	elif stage==Trees.Phase.DIG:
		id = 32+int(fraction*32)%16
	elif stage==Trees.Phase.PLANT:
		id = 48+mini(23,int(fraction*24))
	else:
		id = 72+mini(23,int(fraction*24))
	return {"visible":elapsed>=.16 and elapsed<ends.back()-.16,"pos":worker,"root":root,"phase":stage,"flip":flip,"frame":id,"face":face,"fraction":fraction,"tree":task.tree}

static func draw(on: Node2D, data: Dictionary) -> void:
	var p: Vector2 = data.pos
	var culture: int = on.model.s.culture
	if data.phase==Trees.Phase.HOME:
		on.draw_line(p-Vector2(5,0),p+Vector2(5,0),Color("31243866"),3)
		Pen.person(on,culture,7,data.face,Pen.Pose.WALK,data.frame%8,p)
		return
	if data.phase in [Trees.Phase.DIG,Trees.Phase.PLANT,Trees.Phase.WATER]:
		for i in 12:
			var offset := Vector2((i*5)%18-9,(i*i)%7-3)
			var color := Color("75432d") if i%2 else Color("af6b38")
			on.draw_line(data.root+offset,data.root+offset+Vector2(4,0),color,2)
	if not data.visible:
		if data.phase in [Trees.Phase.DIG,Trees.Phase.PLANT]:
			var carrying:=smoothstep(0,.65,data.fraction) if data.phase==Trees.Phase.PLANT else 0.
			var shift:=lerpf(-10.,13.,carrying)
			var place:=p+Vector2(-shift if data.flip else shift,-1)*Pen.Frames.size(on,HANDS)
			var opened:bool=data.phase==Trees.Phase.PLANT and data.frame>=65
			Pen.Frames.draw(on,SAPLING,int(opened),place)
		elif data.phase==Trees.Phase.LEAVE and data.fraction>.12:
			Pen.Frames.draw(on,SAPLING,0,p+Vector2(8,-1)*Pen.Frames.size(on,HANDS))
		return
	var index: int = culture*128+data.frame
	Pen.Frames.transform(on,p.round(),0.0,Vector2(-1 if data.flip else 1,1))
	Pen.Frames.draw(on,HANDS,index,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)
