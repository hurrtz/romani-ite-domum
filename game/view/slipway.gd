extends RefCounted

const Lens=preload("lens.gd")

const Dock=preload("longshore.gd")
const GEAR=preload("../art/riggers_atlas.gd")
const Fleet=preload("fleet.gd")
const Work=preload("workshop.gd")
const Pen=preload("brush.gd")
const G=preload("../core/grid.gd")

static func collect(on,objects:Array,cell:int,pier:Dictionary,vessel:Array) -> void:
	var deck:PackedVector2Array=pier.planks
	var bounds:=Rect2(deck[0],Vector2.ZERO).expand(deck[1]).expand(deck[2])
	if not on.visible_area.intersects(bounds.grow(32)):return
	Fleet.span(on,deck[0],deck[1],.35)
	Fleet.span(on,deck[1],deck[2])
	objects.append([pier.berth.y+30.,"pier",pier.centre,cell,vessel])

enum Action{WIND,STRIKE,SAW,STEADY,BRACE,HEAVE}
const ROLES:=[14,10,8,1,10,8]

static func crew(on,point:Vector2,face:float,action:int,time:float,present:bool,lead:Vector2) -> void:
	if not present and action>=Action.STEADY:return
	if present:
		on.staff.place(ROLES[action],point)
		if action>=Action.STEADY:
			var end:=point.round()+Vector2(13*face,-27.)
			Dock.cord(on,end,lead)
	Pen.Frames.transform(on,point.round(),0.,Vector2(face,1))
	if present:
		var frame:=posmod(floori(time*16.),16)
		var id:int=on.model.s.culture*GEAR.PER_BANK+action*16+frame
		Pen.Frames.draw(on,GEAR,id,Vector2.ZERO)
	else:
		Pen.Frames.draw(on,Fleet.GEAR,action,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func draw(on,cell:int,pier:Dictionary,vessel:Array) -> void:
	var b:Dictionary=on.model.s.sites[cell]
	var t:=Fleet.Activity.worked(on.model,cell,on.elapsed)
	var wharf:bool=b.kind=="wharf"
	var active:bool=t>0. and not b.closing and on.model.Assignments.ready(b)
	var facing:float=pier.axis.x
	var places:PackedVector2Array=pier.places
	var lift:=Dock.idle(pier)
	var stage:int=0 if wharf else Fleet.Activity.Ships.on_slip(on.model,b,t)[0]
	if t>0. and not vessel.is_empty():
		var ratio:=clampf(t/on.model.work_seconds(b),0.,1.)
		var run:=Dock.delivery(b,ratio,on.model.needs(b).keys(),stage)
		lift=Dock.motion(pier,vessel,on.elapsed,run)
	Dock.trolley(on,pier,lift)
	Dock.derrick(on,pier,lift)
	Dock.suspended(on,lift)
	crew(on,places[-1],facing,Action.WIND,t*.824,active,lift.tip)
	if wharf:
		crew(on,places[0],-facing,Action.STEADY,t*.72,active,lift.hook-Vector2(0,12))
	elif stage<=0:
		crew(on,places[1],facing,Action.SAW,t/Dock.Load.SAW,active,lift.tip)
		crew(on,places[0],-facing,Action.STRIKE,t,active,lift.tip)
	else:
		var head:Vector2=lift.tip
		if stage==1 and not vessel.is_empty():
			head=Fleet.mast(vessel,on.model.s.culture,on.elapsed)
		crew(on,places[1],-facing,Action.HEAVE,t*.73,active,head)
		crew(on,places[0],-facing,Action.BRACE,t*.62+.4,active,lift.hook-Vector2(0,12))
	if not active and b.has("crew") and not b.closing:
		Work.Colleagues.open(on,b,Lens.pos(cell),Work.ROLE[b.kind])
