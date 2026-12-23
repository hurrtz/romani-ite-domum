extends RefCounted

const Lens=preload("lens.gd")

const Haul = preload("hauling.gd")
const Relief=preload("../core/relief.gd")
const Pen = preload("brush.gd")
const KNOT = preload("../art/tether.gd")
const DRIVERS = preload("../art/drivers_atlas.gd")
const Freight = preload("freight.gd")

const SMALL:=.68
const GROWN:=.84

# A round of the trot covers 68 pixels of the sheet, at half-size. It
# shows eight pictures of it.
static func cycle(leading:bool) -> float:
	return round_of(SMALL if leading else GROWN)

static func round_of(scale:float) -> float:
	return 6.*8.*.5*scale*Pen.Frames.SMALL*sqrt(2.)

static func turn(v: Vector2) -> int:
	return int(v.x<0)+2*int(v.y<0)

# Standing, it breathes, turns its ears and flicks its tail, three
# pictures a second.
static func rest(tick:float) -> int:
	return 8+posmod(floori(tick*.9),8)

# Along a road the animal shows the side it goes by, in eight ways. The
# rows of the four slanting ones come first on the sheet, those with a
# harness after them, then right, left, down and up.
static func view(v: Vector2) -> int:
	var way:=Pen.Face.of(v)
	return way if way<4 else way+4

# Only actual neighbours at a post can interact. Telling a resident to
# move, or calling the animal out, ends the gesture on the same tick.
static func stroke(s: Dictionary, person: Dictionary, animal: Dictionary, alpha: float) -> int:
	if person.phase!="ready" or person.duty!="flag" or animal.phase!="ready" or animal.site!=person.site:
		return -1
	var age: float=s.tick+alpha-maxi(person.since,animal.since)
	var start: float=11+(person.id*13+animal.id*29)%37
	if age<start: return -1
	var in_turn:=fmod(age-start,89.0)
	return floori(in_turn*.4) if in_turn<20 else -1

static func rig(s: Dictionary,id: int,angle: int,driver: int,gait: int,flip: int,leading: bool,harness: bool) -> Dictionary:
	var index: int=(s.culture*12+id%12)*96+driver
	var bone:=24*angle+gait
	return {"row":angle+(4 if harness and not leading else 0),"frame":gait,
		"scale":SMALL if leading else GROWN,"leading":leading,"flip":flip,
		"id":index,"hand":KNOT.HAND[driver],"ring":KNOT.RING[bone],"nose":KNOT.MUZZLE[bone],"saddle":KNOT.SADDLE[bone]}

static func tend(s: Dictionary, person: Dictionary, animal: Dictionary, offset: Vector2, act: int) -> Dictionary:
	var height:=0 if offset.y>7*Pen.Frames.SMALL else (1 if offset.y>0 else 2)
	var driver:=72+height*8+act
	return rig(s,person.id,turn(offset),driver,16+act,-1 if offset.x>0 else 1,false,animal.tack)

static func pose(town,p: Dictionary,v: Vector2,offset: Vector2,alpha: float) -> Dictionary:
	var s: Dictionary=town.s
	var dir:=turn(v)
	var leading:=Haul.goods(s,p)=="mule"
	var gait:=Haul.stride(town,p,alpha,cycle(leading)) if p.velocity else rest(town.s.tick+alpha+p.badge)
	if p.mule and p.staff.is_empty():
		return rig(s,p.pack,view(v),0,gait,1,false,p.get("harness",false))
	var before:=signf(offset.x)!=signf(v.x)
	var driver:=64+dir+(0 if before else 4)
	if p.velocity:
		driver=dir*8+Haul.stride(town,p,alpha)+(0 if before else 32)
	var result:=rig(s,p.staff[0],view(v),driver,gait,1,leading,p.get("harness",false))
	# A mule has its own four hoof cycles. The person leading it faces
	# along the road, even on a head-on approach to a flag.
	var facing:=Pen.Face.of(v)
	var slot:int=p.staff[0]%Pen.PORTERS.size()
	if p.velocity and Freight.Porters.braced(driver%8):
		result.step_y=Freight.Porters.Holds.STEP_Y[driver%8]/DRIVERS.DENSITY
	if facing>=Pen.Face.RIGHT:
		var role:int=Pen.PORTERS[slot]
		var beat:=driver%8 if p.velocity else 0
		result.sheet=Pen.PEOPLE[s.culture]
		result.id=Pen.body(role,facing,Pen.Pose.LADEN,beat)
		result.hand=Pen.palm(s.culture,role,facing,beat)
	return result

static func anchor(mule: Vector2,rig: Dictionary,point: Vector2,on:CanvasItem=null) -> Vector2:
	# Round only the same top left corner as the actual sprite.
	var base := Vector2(32,45)
	var unit: float = rig.scale*Pen.Frames.scale(on)
	return (mule-base*unit).round()+(base+point)*unit

static func draw_animal(on, foot: Vector2,p: Dictionary,v: Vector2,rig: Dictionary) -> void:
	Pen.mover(on,Pen.MULES,rig.row,rig.frame,foot,rig.scale)
	var index:int=rig.get("animal_index",0)
	if (Haul.outside(on.model.s,p,false,index) or Haul.outside(on.model.s,p,true,index)) and not rig.leading:
		Freight.panniers(on,on.model.s,anchor(foot,rig,rig.saddle,on),p,rig,on.fraction,index)
		Freight.bridle(on,foot,rig)

# Keep the guide, the start of the rein and the wrist covering it
# registered to the same point, including when facing left.
static func driver_anchor(on:CanvasItem,foot:Vector2,rig:Dictionary) -> Vector2:
	var point:=foot.round()
	if not rig.has("step_y"):return point
	var rise:float=rig.step_y*Pen.Frames.scale(on)
	return point+Freight.Porters.screen_offset(on.get_screen_transform(),point+Pen.Frames.offset(on),rise)

static func draw_driver(on,foot: Vector2,rig: Dictionary) -> void:
	on.draw_line(foot-Vector2(5,0),foot+Vector2(5,0),Color("35253269"),3)
	Pen.Frames.transform(on,driver_anchor(on,foot,rig),0.,Vector2(rig.flip,1))
	Pen.Frames.draw(on,rig.get("sheet",DRIVERS),rig.id,Vector2.ZERO)
	Pen.Frames.transform(on,Vector2.ZERO)

static func cord(on,hand: Vector2,ring: Vector2) -> void:
	var drop := clampf(ring.distance_to(hand)*.24,2.4,6.0)
	var points := PackedVector2Array()
	for i in 7:
		var t := i/6.0
		points.append(ring.lerp(hand,t)+Vector2(0,drop*4*t*(1-t)))
	on.draw_polyline(points,Color("422233"),1.8)
	for i in 6:
		on.draw_line(points[i],points[i+1],Color("edb260") if i%2 else Color("c07b47"),.7)

static func tether(on,foot: Vector2,mule: Vector2,rig: Dictionary) -> void:
	var point:=driver_anchor(on,foot,rig)
	var hand: Vector2 = point+rig.hand*Vector2(rig.flip,1)*Pen.Frames.size(on,rig.get("sheet",DRIVERS))
	var height:=Lens.lift(on.model.s,mule)-mule-Pen.Frames.offset(on)
	cord(on,hand,anchor(mule,rig,rig.ring,on)+height)
	Pen.Frames.transform(on,point,0.,Vector2(rig.flip,1))
	Pen.Frames.patch(on,rig.get("sheet",DRIVERS),rig.id,Vector2.ZERO,Rect2(rig.hand-Vector2(2,2),Vector2(5,5)))
	Pen.Frames.transform(on,Vector2.ZERO)

static func portrait(on,pos: Vector2,p: Dictionary) -> void:
	var offset := Vector2(-28,8)
	var rig := pose(on.sim,p,Vector2(-1,.5),offset,on.game.accumulator/on.sim.STEP)
	var base:=Transform2D(0,Vector2(1.38,1.38),0,pos+Vector2(-26,0))
	Pen.Frames.matrix(on,base)
	Pen.mover(on,Pen.MULES,rig.row,rig.frame,-offset,rig.scale)
	if p.loaded and not rig.leading:
		Freight.panniers(on,on.sim.s,anchor(-offset,rig,rig.saddle,on),p,rig)
		Freight.bridle(on,-offset,rig)
	if p.staff.is_empty():
		Pen.Frames.transform(on,Vector2.ZERO)
		return
	var shift:=Vector2.ZERO
	if rig.has("step_y"):
		shift=Freight.Porters.screen_offset(on.get_screen_transform()*base,Vector2.ZERO,rig.step_y)
		Pen.Frames.matrix(on,base.translated_local(shift))
	Pen.Frames.draw(on,rig.get("sheet",DRIVERS),rig.id,Vector2.ZERO)
	cord(on,rig.hand,anchor(-offset,rig,rig.ring,on)-shift)
	Pen.Frames.patch(on,rig.get("sheet",DRIVERS),rig.id,Vector2.ZERO,Rect2(rig.hand-Vector2(2,2),Vector2(5,5)))
	Pen.Frames.transform(on,Vector2.ZERO)
