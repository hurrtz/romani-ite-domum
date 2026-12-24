extends RefCounted

const Plans = preload("blueprints.gd")
const Book = preload("catalog.gd")
const ORDER := ["stone","log","board","iron","cloth","glass","furniture","fittings","leather","pot"]
const CLIMB := .225
const LONGEST := 4.2
const LOAD := .04
const RISE := .14
const TOP := .49
const UNLOAD := .56
const LOWER := .69
const RESET := .96

const PICKS := 94
const SWING := 13
const LOWER_SILL := 76

# Impact times in a short two-person rhythm. After an impact, the
# resting pose holds until the next backswing.
const BAR := 6.4
const BEATS := [[.49,1.23,1.89,3.22,3.84,4.46,5.48],[.78,1.52,2.52,3.14,4.15,4.91,5.94]]

static func swing(time: float, right: bool) -> float:
	var phase := fposmod(time,BAR)
	for contact in BEATS[int(right)]:
		var d: float = phase-contact
		if d>=-.36 and d<.2:
			return clampf(.6875+d/.56,0,.99)
	return .94

static func sections(kind: String) -> int:
	return 2 if Plans.crew(kind)>=4 else 1

# In seconds from the end of levelling. Large structures can spend
# longer fixing the braces without slowing the hands lifting a section.
static func framing(kind: String, index: int) -> Vector2:
	var duration := float(Plans.assembly(kind))
	var length := minf(6.6,duration*.55/sections(kind))
	var start := minf(duration*.092,2.4) if index==0 else .40*duration
	return Vector2(start,start+length)

static func window(kind: String) -> Vector2:
	if Plans.crew(kind)<4:
		return Vector2(.1,.9)
	var climb := minf(CLIMB,LONGEST/Plans.assembly(kind))
	return Vector2(.07+climb,.91-climb)

# This schedule is shared by the crew, the stock piles and the sound
# of the winch. It never removes goods from the settlement. A cancelled
# construction order can still return all its materials until completion.
static func batches(kind: String, price := {}) -> Array:
	var result := []
	var cost: Dictionary = price if price else Book.COST[kind]
	var slots := {}
	var count := 0
	for good in ORDER:
		if not cost.has(good):
			continue
		var amount: int = cost[good]
		slots[good] = ceili(amount/3.0)
		count += slots[good]
	if Plans.crew(kind)>=4:
		var lift := window(kind)
		var turns := roundi(Plans.assembly(kind)*(lift.y-lift.x)/3.6)
		while count<turns:
			var split := ""
			for good in slots:
				if slots[good]<cost[good] and (split=="" or cost[good]*slots[split]>cost[split]*slots[good]):
					split = good
			if not split:
				break
			count += 1
			slots[split] += 1
	for good in slots:
		var left: int = cost[good]
		for batch in slots[good]:
			var amount := ceili(float(left)/(slots[good]-batch))
			result.append({"good":good,"count":amount})
			left -= amount
	return result

static func course(stage: float, count: int, lift: Vector2) -> float:
	return clampf((stage-lift.x)/(lift.y-lift.x)*count,0,count)

static func place(kind: String, stage: float, stock: Dictionary, price := {}) -> Dictionary:
	var loads := batches(kind,price)
	var lift := window(kind)
	var progress := course(stage,loads.size(),lift)
	var done := floori(progress)
	var time := progress-done
	var raised := smoothstep(RISE,TOP,time)-smoothstep(LOWER,RESET,time)
	var out := {"stock":stock.duplicate(),"time":time,"raised":raised,"index":done,"size":loads.size(),
			"cargo":{},"rig":stage>=lift.x and stage<lift.y and Plans.crew(kind)>=4}
	for i in loads.size():
		if i>done or (i==done and time<LOAD):
			break
		var load: Dictionary = loads[i]
		var taken := mini(out.stock.get(load.good,0),load.count)
		if not taken:
			continue
		out.stock[load.good] -= taken
		if i==done and time<LOWER and out.rig:
			out.cargo = {"good":load.good,"count":taken}
	return out
