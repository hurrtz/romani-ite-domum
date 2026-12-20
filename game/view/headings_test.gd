extends "../tests/play_scene.gd"

const Life=preload("life.gd")
const Lens=preload("lens.gd")
const Pen=preload("brush.gd")
const Pack=preload("pack.gd")
const Freight=preload("freight.gd")
const Porters=Freight.Porters
const Outfit=preload("outfit.gd")
const Plant=preload("nursery.gd")
const Hunt=preload("tracker.gd")
const TURN:=[6,0,4,2,7,3,5,1]

# Use the actual frame, hand and prop layers. Keep the eight views of
# each trade at the same instant of its stride for visual comparison.
class Walks extends Node2D:
	var model:={"s":{"culture":0,"sites":{}}}
	var road:={"line":[0,1,2],"staff":[0],"badge":0,"velocity":.1,"position":.36,"loaded":false,"job":1}
	var step:=3

	func driver(direction:int) -> Dictionary:
		var v:=Pen.Face.vector(direction)
		return Pack.pose(model,road,v,v*.42,.4)

	func _draw() -> void:
		var n:int=model.s.culture
		draw_rect(Rect2(0,0,720,450),Color("8da355"))
		for i in 8:
			var d:int=TURN[i]
			var v:=Pen.Face.vector(d)
			var p:=Vector2(i*90+45,51)
			Pen.person(self,n,1,d,Pen.Pose.WALK,step,p)
			p.y+=54
			Pen.person(self,n,18,d,Pen.Pose.WALK,step,p)
			p.y+=54
			Pen.person(self,n,10,d,Pen.Pose.LADEN,step,p)
			Outfit.carry(self,n,10,d,step,"pick",p)
			p.y+=54
			Plant.draw(self,{"visible":true,"pos":p,"phase":Plant.Trees.Phase.LEAVE,"flip":false,
				"frame":Plant.walk_frame(d,step)})
			p.y+=54
			Hunt.draw(self,{"visible":true,"pos":p,"phase":Hunt.Hunt.Phase.HOME,"flip":false,
				"going_inside":false,"frame":Hunt.walk_frame(d,step,false)})
			p.y+=54
			Porters.laden(self,n,0,d,step,false,p)
			Freight.parcel(self,"board",Porters.parcel_at(self,n,0,d,step,p),Freight.across(v),false,Porters.step_y(self,n,0,step))
			Porters.arm(self,n,0,d,step,false,p)
			p.y+=54
			Porters.laden(self,n,3,d,step,false,p)
			Freight.parcel(self,"grain",Porters.parcel_at(self,n,3,d,step,p),Freight.across(v),false,Porters.step_y(self,n,3,step))
			Porters.arm(self,n,3,d,step,false,p)
			p.y+=54
			var rig:=driver(d)
			var foot:=p+Vector2(16,0)
			var mule:=p-Vector2(15,0)
			Pen.mover(self,Pen.MULES,rig.row,rig.frame,mule,rig.scale)
			Pack.draw_driver(self,foot,rig)
			Pack.cord(self,foot+rig.hand,Pack.anchor(mule,rig,rig.ring,self))

# Compare actual packed cell origins to catch an atlas populated with
# repeated diagonals or a missing heading from one community.
func distinct(sheet,ids:Array) -> void:
	var seen:={}
	for id in ids:
		var origin:=Pen.Frames.origin(sheet,id)
		assert(not seen.has(origin),str([sheet.TEXTURES[0],id,ids]))
		seen[origin]=true
	assert(seen.size()==8)

func traffic() -> void:
	for bearing in 4:
		Lens.turn=bearing
		var seen:={}
		for step in G.ROADS:
			var line:=[G.HOME,G.HOME+step,G.HOME+step*2]
			var delta:=Lens.pos(line.back())-Lens.pos(line.front())
			var face:=Pen.Face.of(delta)
			assert(not seen.has(face))
			seen[face]=true
			var axis:=Freight.across(delta)
			assert(axis==Freight.across(-delta))
			if face>=Pen.Face.RIGHT:assert(axis==Vector2.RIGHT)
			else:assert(is_zero_approx(axis.cross(delta.normalized())))
			var lane:={"line":line,"velocity":.1}
			for i in 20:
				lane.position=(i+1)*.1
				var tangent:=Life.road_direction(lane,.5)
				assert(Pen.Face.of(tangent)==face)
				assert(Pen.Face.of(-tangent)==Pen.Face.of(-delta))
				assert(Life.Errands.Brigade.facing(tangent)==face)
		assert(seen.size()==8)
	Lens.turn=0

# Surface and portrait use different scales. Test fractional positions
# on both sides of a rounding boundary as well as a whole upright cycle.
func parcels(on:CanvasItem) -> void:
	for n in Pen.PEOPLE.size():
		for slot in Pen.PORTERS.size():
			for d in TURN:
				for f in 12:
					var foot:=Vector2(37.49,-4.51) if f%2 else Vector2(37.51,-4.49)
					var point:=Porters.parcel_at(on,n,slot,d,f,foot)
					var rise:=Porters.step_y(on,n,slot,f)
					if n==0 and slot in [0,1,3] and f<8:
						assert(point-foot.round()==Porters.hold(d,0,false,on))
						assert(rise==[1,0,-1,0][f%4]*(.5 if on else .375))
					else:
						assert(point==foot+Porters.hold(d,f,false,on))
						assert(rise==0.)

func run() -> void:
	traffic()
	parcels(null)
	var parade:=Walks.new()
	parcels(parade)
	var capture:=album!="" and DisplayServer.get_name()!="headless"
	if capture:
		root.add_child(parade)
		parade.scale=Vector2(2,2)
	for n in 4:
		parade.model.s.culture=n
		for role in 24:
			distinct(Pen.PEOPLE[n],TURN.map(func(d):return Pen.body(role,d,Pen.Pose.WALK,3)))
		for slot in 12:
			distinct(Porters.BODIES,TURN.map(func(d):return Porters.cell(n,slot,d,3,false)))
		for step in 8:
			distinct(Plant.HANDS,TURN.map(func(d):return n*128+Plant.walk_frame(d,step)))
			for depart in [true,false]:
				distinct(Hunt.HANDS,TURN.map(func(d):return n*Hunt.HANDS.STAGES+Hunt.walk_frame(d,step,depart)))
		for d in TURN:
			var rig:=parade.driver(d)
			var sheet=rig.get("sheet",Pack.DRIVERS)
			var grip:Vector2=sheet.PIVOT+rig.hand*sheet.DENSITY
			assert(Pen.Frames.bounds(sheet,rig.id).has_point(grip))
			assert((sheet==Pen.PEOPLE[n])==(d>=Pen.Face.RIGHT))
		if capture:
			parade.queue_redraw()
			await frame("walks"+str(n))
	parade.free()
	print("PASS braced parcels at both scales, eight distinct travel views for each resident, loaded carrier, forester and hunter, and reins within reach")
	quit()
