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
	if collecting(s,p):
		return not p.velocity or absf(p.velocity)*(1.0-alpha)<.034
	if finished(s,p):
		var age:float=s.tick-p.receipt.tick+alpha
		return age>=1. and age<3. and doorway(s,Relay.FlagStore.target(track(p),p.forward))
	return false

# On a shared load the person closest to the door enters. An unattended
# pack animal makes the same crossing on its own.
static func inside(s: Dictionary,p: Dictionary,alpha: float) -> int:
	if not hands(s,p) or not in_door(s,p,alpha):return -1
	return hands(s,p)-1 if collecting(s,p) else 0

static func lowering(s: Dictionary,p: Dictionary,order: int) -> bool:
	if not finished(s,p) or not s.freight.get(order,{}).has("slot"):return false
	var index:int=p.receipt.loads.find_custom(func(item):return item.order==order)
	var extra:=Relay.unloading_gap(p.receipt) if index%2==1 else 0
	return s.tick-p.receipt.tick<2+extra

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

static func gather(s: Dictionary,p: Dictionary,alpha: float) -> float:
	if finished(s,p):
		var age:float=s.tick-p.receipt.tick+alpha
		var item:Dictionary=p.receipt.loads[0]
		if item.has("berth") or s.freight.get(item.order,{}).has("slot"):
			return clampf((p.wait-alpha)/(Relay.RELEASE_TICKS-2.),0.,1.)
		return 1.0-smoothstep(1.,Relay.RELEASE_TICKS,age)
	if not p.loaded and p.has("called"):
		return smoothstep(0,Relay.setup_ticks(s,p),s.tick-p.called+alpha)
	return 1.0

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

static func lift(s: Dictionary,p: Dictionary,alpha: float,count: int,step: int) -> int:
	var bend := 0.0
	if finished(s,p) and s.freight.get(p.receipt.loads[0].order,{}).has("slot"):
		var age:float=Relay.RELEASE_TICKS-p.wait+alpha
		bend=smoothstep(1.,2.,age)*(1.-smoothstep(2.,2.8,age))
	elif p.loaded and s.freight[p.job].has("lift") and at_pickup(p):
		if p.wait:bend=1.-smoothstep(1.,count+1.,count-p.wait+alpha)
		elif not p.velocity:bend=1.-smoothstep(1.,count+1.,count+alpha)
	elif p.loaded:
		if p.wait:
			# Hold low until every hand is in place, then rise in unison.
			bend = minf(1.0,(p.wait-alpha)/maxi(1,count-1))
		else:
			var progress := along(p,alpha)
			var left: float = ((1.0-progress) if p.forward else progress)*(track(p).size()-1)
			bend = 1.0-smoothstep(0,.27,left)
	elif p.job>=0:
		var q: Dictionary = s.freight[p.job]
		var pickup: float = track(p).find(q.path[q.cursor])
		var distance := absf(along(p,alpha)*(track(p).size()-1)-pickup)
		bend = 1.0-smoothstep(.15,.43,distance)
	elif finished(s,p):
		if p.wait==Relay.RELEASE_TICKS:
			var distance := absf(p.velocity)*(1.0-alpha)
			bend = 1.0-smoothstep(0,.27,distance)
		elif p.wait==Relay.RELEASE_TICKS-1:
			bend = 1.0-smoothstep(0,1,alpha)
	var f := roundi(bend*4)
	if f:
		return 7+f
	return step if p.velocity else 0
