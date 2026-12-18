extends RefCounted

const Lens=preload("lens.gd")

const Craft=preload("craft.gd")
const Guard=preload("../core/garrison.gd")
const Sheet=preload("../art/drilling_atlas.gd")
const Rounds=preload("rounds.gd")
const Pen=Craft.Pen
const Way=preload("walkway.gd")
const Doors=Way.Doors
const ROLE:=Craft.TRAINEE
const INSIDE:=Craft.INSIDE

# Once the weapon is on its peg, detach the trainee from the shared
# drill. A far door needs an earlier departure from the salute line.
# The same resident leaves that sill as a guard, after collecting kit.
static func route(s:Dictionary,cell:int,t:float,span:float) -> Dictionary:
	var f:=Craft.source("barracks",0,t/span)
	if f<Sheet.LEAVING:return {}
	var facing:int=Lens.side(s.sites[cell].facing)
	var mark:=Craft.station("barracks",s.culture,facing,ROLE,Sheet.LEAVING-1,s.sites[cell])
	var path:=Way.yard(s,cell,mark)
	var left:=(span-INSIDE-t)*Rounds.PACE
	var length:=Way.span(path)
	var point:=Way.along(path,left/length)
	var walking:=left>0 and left<length
	var v:=Way.along(path,(left-1.)/length)-point
	var dir:=int(v.x<0)+2*int(v.y<0) if walking else int(mark.x>0)
	var beat:=floori((length-left)*8./Rounds.STRIDE) if walking else floori(t*4.)
	return {"point":point,"inside":left<=0,"dir":dir,"frame":beat%8,"walking":walking,
		"gate":1.-smoothstep(3.,20.,left)}

static func collect(on,objects:Array,cell:int,seconds:float) -> void:
	var pose:=route(on.model.s,cell,seconds,Guard.RECRUIT_SECONDS)
	if not pose:return
	Doors.open_gate(on,cell,pose.gate)
	if not pose.inside:
		objects.append([pose.point.y+.02,"trainee",pose.point,cell,pose])

# Somebody small with all they carry: one plane about the feet (frames.gd).
static func draw(on,cell:int,pose:Dictionary) -> void:
	Pen.Frames.small(on,(pose.point as Vector2).round())
	_draw(on,cell,pose)
	Pen.Frames.full(on)

static func _draw(on,cell:int,pose:Dictionary) -> void:
	var p:Vector2=pose.point
	on.staff.mark(cell,ROLE,p)
	on.draw_line(p-Vector2(6,0),p+Vector2(7,0),Color("34243974"),4)
	Pen.person(on,on.model.s.culture,ROLE,pose.dir,Pen.Pose.WALK if pose.walking else Pen.Pose.GREET,pose.frame,p)
