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
	var road:={"line":[0,1,2],"mule":false,"staff":[0],"badge":0,"velocity":.1,"position":.36,"loaded":false,"job":1}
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
			Pack.cord(self,Pack.driver_anchor(self,foot,rig)+rig.hand,Pack.anchor(mule,rig,rig.ring,self))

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
		for step in G.STEPS:
			var line:=[G.HOME,G.HOME+step,G.HOME+step*2]
			var delta:=Lens.pos(line.back())-Lens.pos(line.front())
			var face:=Pen.Face.of(delta)
			assert(not seen.has(face))
			seen[face]=true
			var axis:=Freight.across(delta)
			assert(axis==Freight.across(-delta))
			if face>=Pen.Face.RIGHT:assert(axis==Vector2.RIGHT)
			else:
				# The parcel tilts with a diagonal road without standing on
				# end. Lattice diagonals are no longer exactly 2:1 on screen,
				# so it follows the road within ten degrees.
				var road:=Vector2(1.,delta.y/delta.x)
				assert(axis.x==1. and axis.y*road.y>0 and absf(axis.y)<=.625)
				assert(absf(axis.angle()-road.angle())<deg_to_rad(10.),str([bearing,step,axis,road]))
			var lane:={"line":line,"velocity":.1}
			for i in 20:
				lane.position=(i+1)*.1
				var tangent:=Life.road_direction(lane,.5)
				assert(Pen.Face.of(tangent)==face)
				assert(Pen.Face.of(-tangent)==Pen.Face.of(-delta))
				assert(Life.Errands.Brigade.facing(tangent)==face)
		assert(seen.size()==G.FAN.size())
	Lens.turn=0

# Check the imported cells as well as the raw art. The trim rectangle can
# change when a boot lifts. Undo the torso step from the load track only.
# Blending ignores the importer's extra RGB under transparent pixels.
func packed_steps() -> void:
	assert(Porters.Holds.AURELIA_BRACED.size()==Pen.PORTERS.size())
	for sheet in [Pen.PEOPLE[0],Porters.BODIES,Porters.ARMS]:
		var slots:Array=range(24) if sheet==Pen.PEOPLE[0] else Porters.Holds.AURELIA_BRACED
		var texture:=Pen.Frames.texture(sheet,0).get_image()
		for slot in slots:
			if sheet==Pen.PEOPLE[0] and slot==12:
				texture=Pen.Frames.texture(sheet,sheet.PER_BANK).get_image()
			for d in TURN:
				# Rear views redraw the entire body over the parcel.
				if sheet==Porters.ARMS and d in [2,3,7]:continue
				var previous:PackedByteArray
				for f in 8:
					var index:=Porters.cell(0,slot,d,f,false)
					if sheet==Pen.PEOPLE[0]:
						index=Pen.body(slot,d,Pen.Pose.WALK,f)
					var bounds:=Pen.Frames.bounds(sheet,index)
					var area:=Rect2i(Pen.Frames.origin(sheet,index),bounds.size)
					var pos:=Vector2i(bounds.position)-Vector2i(0,Porters.Holds.AURELIA_STEP_Y[f])
					var height:=int(sheet.SIZE.y)
					if sheet==Pen.PEOPLE[0]:height=pos.y+18
					if sheet==Porters.BODIES:height=49
					var image:=Image.create_empty(int(sheet.SIZE.x),height,false,Image.FORMAT_RGBA8)
					image.blend_rect(texture,area,pos)
					var pixels:=image.get_data()
					assert(f==0 or pixels==previous,str([sheet.TEXTURES[0],slot,d,f]))
					previous=pixels

# Test fractional camera origins, terrain lift, the default camera and
# the two portrait magnifications on both 1x and Retina displays.
func projected_steps() -> void:
	for backing in [1.,2.]:
		for zoom in [.52,1.32,1.6,3.2,1.65,1.65*.88,1.38]:
			var view:=Transform2D(0.,Vector2.ONE*zoom*backing,0.,Vector2(12.35,-3.19))
			for anchor in [Vector2(17,21.61),Vector2(-91,12.25),Vector2.ZERO]:
				for f in 8:
					var rise:float=[1,0,-1,0][f%4]*(.5 if anchor==Vector2.ZERO else .375)
					var correction:=Porters.screen_offset(view,anchor,rise)
					var point:Vector2=view*(anchor+correction+Vector2(0,rise))
					var expected:Vector2=(view*anchor).round()+Vector2(0,roundf(rise*zoom*backing))
					assert(point.distance_to(expected)<.001,str([zoom,anchor,f,point,expected]))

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
					if Porters.Holds.LOOKS[n]==0 and slot in Porters.Holds.AURELIA_BRACED and f<8:
						assert(point-foot.round()==Porters.hold(d,0,false,on))
						assert(rise==[1,0,-1,0][f%4]*(.5 if on else Pen.Frames.SMALL*.5))
					else:
						assert(point==foot+Porters.hold(d,f,false,on))
						assert(rise==0.)

func run() -> void:
	traffic()
	packed_steps()
	projected_steps()
	parcels(null)
	var parade:=Walks.new()
	parcels(parade)
	var capture:=album!="" and DisplayServer.get_name()!="headless"
	if capture:
		root.add_child(parade)
		parade.scale=Vector2(2,2)
	for n in Pen.PEOPLE.size():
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
	print("PASS display pixel alignment, stable imported faces and wrists, braced parcels at both scales, eight distinct travel views for each resident, loaded carrier, forester and hunter, and reins within reach")
	quit()
