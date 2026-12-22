extends RefCounted

const Lens=preload("lens.gd")
const Pen=preload("brush.gd")
const Way=preload("walkway.gd")

const Relay = preload("../core/relay.gd")
const G = preload("../core/grid.gd")

# A receipt bridges the last interpolated step. At a relay keep drawing
# the single unit as it moves down from the hands to its assigned place.
static func finished(s: Dictionary,p: Dictionary) -> bool:
	return p.job<0 and p.has("receipt") and p.wait>0 and s.tick-p.receipt.tick<Relay.RELEASE_TICKS+Relay.unloading_gap(p.receipt)

static func goods(s: Dictionary,p: Dictionary, second := false, animal_index:=0) -> String:
	var index:=2*animal_index+int(second)
	if p.loaded:
		var id:int=p.job
		if index==1:id=p.get("extra",-1)
		elif index>1:id=p.bales[index-2] if p.get("bales",[]).size()>index-2 else -1
		return s.freight[id].good if id>=0 and not s.freight[id].has("slot") else ""
	if not finished(s,p): return ""
	var loads: Array=p.receipt.loads
	if loads.size()<=index:return ""
	var item:Dictionary=loads[index]
	if s.tick==p.receipt.tick or lowering(s,p,item.order):return item.good
	return ""

# A load is booked when the last step begins. Only show it outside
# once its collector has come back out through the door. A flag, open
# foundation or dismantling crew always stays in the player's sight.
static func doorway(s: Dictionary,cell: int) -> bool:
	var b: Dictionary=s.sites.get(cell,{})
	return b and b.ready and not b.closing

static func at_pickup(p:Dictionary) -> bool:
	return p.position==(0 if p.forward else track(p).size()-1)

static func collecting(s: Dictionary,p: Dictionary) -> bool:
	if not p.loaded:return false
	var line:=track(p)
	if not at_pickup(p):return false
	return doorway(s,Relay.FlagStore.target(line,not p.forward))

static func outside(s: Dictionary,p: Dictionary,second:=false, animal_index:=0) -> String:
	return "" if collecting(s,p) else goods(s,p,second,animal_index)

static func in_door(s: Dictionary,p: Dictionary,alpha: float) -> bool:
	var line:=track(p)
	if line.size()<3:return collecting(s,p) and absf(p.velocity)*(1.-alpha)<.034
	return Way.inside(line,along(p,alpha)*(line.size()-1),Way.rooms(s,line))

# On a shared load the person closest to the door enters. An unattended
# pack animal makes the same crossing on its own.
static func inside(s: Dictionary,p: Dictionary,alpha: float) -> int:
	return hands(s,p)-1 if hands(s,p) and in_door(s,p,alpha) else -1

static func lowering(s: Dictionary,p: Dictionary,order: int) -> bool:
	if not finished(s,p) or not s.freight.get(order,{}).has("slot"):return false
	var index:int=p.receipt.loads.find_custom(func(item):return item.order==order)
	var extra:=Relay.unloading_gap(p.receipt) if index%2==1 else 0
	return s.tick-p.receipt.tick<=extra

static func hands(s: Dictionary,p: Dictionary) -> int:
	if p.has("staff"):return p.staff.size()
	return Relay.hands(s,p)

static func animal(s: Dictionary,p: Dictionary) -> bool:
	if p.mule:
		return not (finished(s,p) and not p.receipt.mule)
	return goods(s,p)=="mule"

static func shift(s: Dictionary,p: Dictionary,alpha: float) -> float:
	if not p.mule:
		if p.wait==Relay.RELEASE_TICKS and not p.loaded:
			return 1.0-alpha
		return alpha if p.wait==1 else 1.0
	if not p.has("hitched"):
		return 1.0
	var age: float = s.tick-p.hitched+alpha
	# On a busy road, let the last pair leave before bringing up the mule.
	if p.has("receipt") and not p.receipt.mule:
		age = minf(age,s.tick-p.receipt.tick-3+alpha)
	return smoothstep(0,3,age)

static func track(p: Dictionary) -> Array:
	return Relay.FlagStore.track(p)

static func along(p: Dictionary,alpha: float) -> float:
	return clampf((p.position-(1.0-alpha)*p.velocity)/(track(p).size()-1),0,1)

# Count whole strides, even when a short spur interrupts a long road.
static func stride(town,p: Dictionary,alpha: float,hoof_cycle:=0.) -> int:
	if not p.velocity:
		return 0 if hoof_cycle else int((town.s.tick+alpha)*.32+p.badge)%8
	var path:=track(p)
	var u:=along(p,alpha)*(path.size()-1)
	var step:=hoof_cycle if hoof_cycle else Way.CYCLE
	if not hoof_cycle and p.get("staff",[]):
		step=Way.cycle(town.s.get("culture",0),Pen.PORTERS[p.staff[0]%Pen.PORTERS.size()])
	var phase:=Way.beat(path,u,p.velocity<0,step)
	return posmod(phase+int(p.badge%2)*4,8)

# Bend on the last strides towards a load or a place to set one down,
# and straighten up in the tick after taking hold. Everything between is
# the ordinary walk.
static func lift(s: Dictionary,p: Dictionary,alpha: float,count: int,step: int) -> int:
	var bend := 0.0
	if finished(s,p):
		bend = 1.0-smoothstep(0,.27,absf(p.velocity)*(1.0-alpha))
	elif p.loaded and at_pickup(p) and not p.velocity:
		bend = 1.0-smoothstep(0,count,count-p.wait+alpha)
	elif p.loaded and not at_pickup(p):
		var progress := along(p,alpha)
		var left: float = ((1.0-progress) if p.forward else progress)*(track(p).size()-1)
		bend = 1.0-smoothstep(0,.27,left)
	elif p.job>=0:
		var q: Dictionary = s.freight[p.job]
		var pickup: float = track(p).find(q.path[q.cursor])
		bend = 1.0-smoothstep(.0,.27,absf(along(p,alpha)*(track(p).size()-1)-pickup))
	var f := roundi(bend*4)
	if f:
		return 7+f
	return step if p.velocity else 0

# Whoever has just set a good down at a flag is still low on the first
# strides away from it.
static func rising(s: Dictionary,person: Dictionary,alpha: float) -> int:
	var trip: Dictionary=person.get("last_trip",{})
	if person.since!=s.tick or trip.get("tick",-1)!=s.tick-Relay.RELEASE_TICKS or not trip.loads[0].has("berth"):return 0
	var f:=roundi(4.*(1.-smoothstep(0,.5,alpha)))
	return 7+f if f else 0
