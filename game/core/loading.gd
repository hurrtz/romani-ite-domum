extends RefCounted

# A laden trolley comes down the pier and waits at the foot of the
# derrick. Each turn ends by unhooking a single lot on the deck. The
# trolley returns to the shed empty. Share the contacts with sound.
const ARRIVE:=.225
const DEPART:=.815
const LIFT:=.07
const SWING:=.29
const LOWER:=.54
const LAND:=.72
const UNHOOK:=.75
const STRIKE:=.5625
const SAW:=1.5

# A ship's step and a boat take a single run of planks.
static func trips(b:Dictionary,stage:=0) -> int:
	if b.kind!="yard" or b.has("ships"):return 1
	if b.has("skiff_for"):return 2
	return maxi(1,3-stage) if stage>=0 else 1

static func travel(phase:float) -> float:
	return smoothstep(0.,ARRIVE,phase)-smoothstep(DEPART,1.,phase)

static func turn(phase:float,count:int) -> float:
	return snappedf(clampf((phase-ARRIVE)/(DEPART-ARRIVE),0.,1.)*count,.000001)

static func mark(slot:int,count:int,beat:float) -> float:
	return lerpf(ARRIVE,DEPART,(slot+beat)/count)

static func stowed(phase:float,goods:Array) -> Array:
	var slot:=floori(turn(phase,goods.size())+1.-LAND+.000001)
	return goods.slice(0,slot)

static func holds(phase:float,count:int) -> Dictionary:
	assert(count>=1 and count<=3)
	var value:=turn(phase,count)
	var slot:=mini(floori(value),count-1)
	var beat:=snappedf(value-slot,.000001)
	var caught:=beat>LIFT and beat<LAND
	return {"slot":slot,"beat":beat,"held":caught,
		"cart":slot+int(beat>LIFT),"landed":slot+int(beat>=LAND)}
