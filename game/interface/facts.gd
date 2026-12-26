extends RefCounted

# What a window says about a building.

const G=preload("../core/grid.gd")
const Book=preload("../core/catalog.gd")
const Watch=preload("../core/garrison.gd")
const Peoples=preload("../core/communities.gd")

static func status(sim,cell:int) -> String:
	var b:Dictionary=sim.s.sites[cell]
	if b.has("taken"):return "In the hands of the enemy"
	if b.get("ruined",false):return "In ruins"
	if b.closing:return sim.Fire.status(sim.s,cell) if sim.s.get("burns",{}).has(cell) else "Everybody is leaving"
	if G.hub(sim.s,cell):
		var idle:int=sim.Residents.helpers(sim.s,cell)
		return "1 helper" if idle==1 else "%d helpers"%idle
	if b.has("lacking"):return "Needs "+sim.Residents.Trades.LABELS[b.lacking].to_lower()
	return sim.status(cell)

# Who built a house that was taken, and what that is good for.
static func heritage(sim,cell:int) -> String:
	var b:Dictionary=sim.s.sites[cell]
	if b.closing or b.get("origin",sim.s.culture)==sim.s.culture:return ""
	var people:String=("" if b.origin==0 else "the ")+Peoples.NAMES[b.origin]
	if not b.ready:return "Begun by %s"%people
	if b.kind=="barracks":return "Built by %s, trains their soldiers"%people
	if b.kind==sim.Research.KIND:return "Built by %s, also teaches their branch"%people
	return "Built by %s"%people

# What keeps the work slow in this weather, or nothing.
static func hardship(sim,cell:int) -> String:
	var b:Dictionary=sim.s.sites[cell]
	return "" if b.closing or b.get("ruined",false) or b.has("captor") or G.hub(sim.s,cell) else sim.Climate.hardship(sim,cell)

# Good or bad news, for the colour of the line.
static func well(sim,cell:int) -> bool:
	var b:Dictionary=sim.s.sites[cell]
	if b.closing or b.paused or b.has("lacking") or b.has("captor") or not sim.connected(cell):return false
	return sim.missing(cell,true).is_empty() or not b.ready

# How far a building site has come, or -1.
static func built(sim,b:Dictionary) -> float:
	return -1. if b.ready or b.closing else b.progress/sim.work_seconds(b)

# The places for goods in a building: [good, here, places]. A finished
# workshop shows the shelf it fills, a site everything it is built from.
static func shelf(sim,cell:int) -> Array:
	var b:Dictionary=sim.s.sites[cell]
	var rows:=[]
	if b.closing or G.hub(sim.s,cell) or b.has("captor"):return rows
	if b.ready and b.kind in Book.HOMES:
		for food in Book.SUPPER:rows.append([food,sim.input_count(cell,food),2])
		return rows
	var room:Dictionary=sim.wanted(cell)
	# The other fuel that is still there burns as well.
	if b.ready and b.kind==sim.Climate.KIND:
		for good in b.stock:
			if b.stock[good] and not room.has(good):room[good]=b.stock[good]
	for good in room:
		if b.ready and b.kind in Book.GARRISONS:continue
		rows.append([good,mini(sim.input_count(cell,good),room[good]),room[good]])
	return rows

# The working time of the last minute, or -1 while nobody has worked.
static func rate(sim,b:Dictionary) -> int:
	if not b.ready or b.closing or b.kind not in Book.RECIPES:return -1
	return sim.Reports.summary(b).percent
