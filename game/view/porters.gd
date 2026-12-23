extends RefCounted

# Carriers under a load, rendered from posed 3D models. The load stays
# the game's own drawing: each pose comes with the place of the load
# and with the part of the body that passes in front of it.
const Frames = preload("frames.gd")
const Holds = preload("../art/holds.gd")
const BODIES = preload("../art/porters_atlas.gd")
const ARMS = preload("../art/porter_arms_atlas.gd")

static func cell(culture: int, slot: int, dir: int, f: int, shared: bool) -> int:
	var column: int = (Holds.HAUL if shared else Holds.CARRY)+f
	return culture*Holds.PER_BANK+(posmod(slot,Holds.PEOPLE)*Holds.DIRECTIONS+dir)*Holds.COLUMNS+column

# Steps 0–7 walk with the load. Stages 8–11 set it down. One person
# holds a parcel in both arms. A crew shares a pole in the near hand.
static func laden(on: CanvasItem, culture: int, slot: int, dir: int, f: int, shared: bool,
		point: Vector2, tint := Color.WHITE) -> void:
	Frames.draw(on,BODIES,cell(culture,slot,dir,f,shared),point,1.0,tint)

# The part of the same pose that passes in front of the load.
static func arm(on: CanvasItem, culture: int, slot: int, dir: int, f: int, shared: bool,
		point: Vector2, tint := Color.WHITE) -> void:
	Frames.draw(on,ARMS,cell(culture,slot,dir,f,shared),point,1.0,tint)

# The middle of the load, measured from the feet of somebody as small
# as the pose is drawn.
static func hold(dir: int, f: int, shared: bool, on: CanvasItem = null) -> Vector2:
	return (Holds.SHARED if shared else Holds.SINGLE)[dir][f]*Frames.size(on,BODIES)

static func braced(f:int) -> bool:
	return f<8

# The wrist moves a whole source pixel. At map scale that is a fraction
# of a world unit. Apply it after the icon has rounded its base position.
static func step_y(on:CanvasItem, f:int) -> float:
	if not braced(f):return 0.
	return Holds.STEP_Y[f]*Frames.size(on,BODIES)/BODIES.DENSITY

# A whole source pixel can be a fractional screen pixel. Snap the
# anchor and the rise independently so camera motion cannot change the
# height of a step. Return only the correction in drawing coordinates.
# Where two source pixels fall on one of the screen, a snapped picture is
# read exactly between them, and rounding decides which one shows: an eye
# comes and goes. An eighth of a screen pixel settles it.
const SETTLE:=Vector2(.125,.125)
static func screen_offset(view:Transform2D, anchor:Vector2, rise:float) -> Vector2:
	var base:=view*anchor
	var motion:=view.basis_xform(Vector2(0,rise))
	return view.affine_inverse().basis_xform((base.round()+SETTLE-base)+(motion.round()-motion))

static func road_offset(on:CanvasItem, f:int, foot:Vector2) -> Vector2:
	return walk_offset(on,f,foot) if braced(f) else Vector2.ZERO

# The snap has to start from the corner that is drawn, so it needs the pivot
# of the sheet: people without a load stand on another line of their cell.
static func walk_offset(on:CanvasItem,f:int,foot:Vector2,sheet=BODIES) -> Vector2:
	if not Frames.ground(on) or Frames.scale(on)!=Frames.SMALL:
		return Vector2.ZERO
	var pivot:Vector2=sheet.PIVOT*Frames.SMALL/sheet.DENSITY
	var anchor:=(foot-pivot).round()+pivot+Frames.offset(on)
	return screen_offset(on.get_screen_transform(),anchor,Holds.STEP_Y[f]*Frames.SMALL/BODIES.DENSITY)

# Preserve the base grip relative to the actual drawn feet, even when
# the carrier is halfway between two screen pixels.
static func parcel_at(on:CanvasItem, culture:int, slot:int, dir:int, f:int, foot:Vector2) -> Vector2:
	if braced(f):
		return foot.round()+hold(dir,0,false,on)
	return foot+hold(dir,f,false,on)
