extends RefCounted

const Shift=preload("shift.gd")
const G = preload("../core/grid.gd")
# An ordinary starter layout. Use the same construction commands as a player,
# including spurs to the main street. The two coasts stay open for the charter.
const ORDERS := [
	[-5,-3,"court"], [-6,0,"court"],
	[-2,2,"saw"], [0,2,"mill"], [0,4,"oven"], [2,0,"well"],
	[2,2,"brew"], [3,2,"ranch"], [-2,0,"tanner"], [-5,3,"apiary"],
	[-3,-4,"mine"], [-6,-2,"pan"], [0,-1,"kiln"], [0,-2,"foundry"],
	[-3,-3,"smith"], [-2,-1,"mint"], [4,-2,"pantry"],
	[-1,4,"fold"], [-1,-3,"loom"], [-6,-1,"inn"], [1,4,"stable"],
	[4,-3,"market"], [0,5,"court"], [-3,2,"court"]
]

static func plan(town) -> void:
	# Keep new meadows for future workshops, renewing the original woodland.
	var hut:int=town.of_kind("forester")
	if hut>=0:town.Forester.cycle(town.s.sites[hut])
	# Reserve the first clearing for the western post. Resume felling
	# after the survey so the northern cutters can use a different trail.
	var lodge:Dictionary=town.s.sites[town.of_kind("lodge")]
	var paused:bool=lodge.paused
	lodge.paused=true
	Shift.survey(town,G.at(-3,-4))
	lodge.paused=paused
	for road in [[-1,1,-1,-2],[-1,-2,-4,-2],[3,1,3,-3],[1,3,-2,3],[1,3,4,3],
		[-4,-2,-4,-4],[-4,-2,-5,0],[3,3,3,5],[3,5,2,6],[2,6,-1,6],[-1,6,-1,5],[-1,5,-3,5],[-3,5,-4,4]]:
		var result: String = town.pave(G.at(road[0],road[1]),G.at(road[2],road[3]))
		assert(result.is_empty())
	for entry in ORDERS:
		var cell := G.at(entry[0],entry[1])
		entrance(town,cell)
		var reason: String = town.build(cell,entry[2])
		assert(reason.is_empty(),"%s at %s, %s" % [entry[2],G.offset(cell),reason])

const HARVEST := [
	[6,4,"saltern"], [6,9,"press"], [2,7,"claypit"], [3,7,"potter"],
	[4,5,"dairy"], [4,7,"orchard"], [4,8,"kitchen"], [6,8,"cheese"]
]
const GARDEN := [
	[-2,2,"saw"], [2,0,"well"], [0,-1,"kiln"], [4,2,"saltern"],
	[-2,0,"claypit"], [3,2,"potter"], [0,2,"dairy"], [4,-1,"orchard"],
	[0,-2,"cheese"], [2,2,"press"], [1,4,"kitchen"], [-3,2,"dyeplot"]
]

static func western_quarry(town) -> void:
	# Two more granite faces on the western ridge pay for the expansion.
	# This workshop only needs logs, even after the first cut runs out.
	develop(town,[[-3,4,"quarry"]])
	town.s.sites[G.at(-3,4)].priority=true

const FORGE_ROADS:=[[-4,-4,-7,-4],[-7,-4,-7,-2],[-7,-3,-9,-3],[-9,-3,-10,-3],[-10,-3,-10,0]]
const FORGES:=[[-11,-2,"armourer"],[-11,-1,"swordsmith"],[-11,0,"shieldmaker"],[-9,0,"cordwainer"]]

static func armoury(town) -> void:
	for row in FORGE_ROADS:
		var why:String=town.pave(G.at(row[0],row[1]),G.at(row[2],row[3]))
		assert(not why,str([row,why]))
	develop(town,FORGES)

static func southern_road(town) -> void:
	if town.of_kind("armourer")<0:armoury(town)

	western_quarry(town)
	# Leave the cache at (5,9) undisturbed. Some larger settlements already have this street.
	if not town.s.roads.has(G.at(5,6)):
		var link: String = town.pave(G.at(3,6),G.at(5,6))
		assert(link.is_empty(),link)
	# Approach the cider press from the west, leaving the dairy street clear.
	assert(town.pave(G.at(5,6),G.at(5,8))=="")
	develop(town,HARVEST)
	# Continue the cart track past the western watch instead of filling the
	# single pass between the outcrop and the south-western landing.
	var junction:=5 if town.s.roads.has(G.at(-4,5)) else 4
	for road in [[-4,junction,-8,5],[-7,5,-7,2],[-8,4,-8,5],[-8,5,-8,6]]:
		var link: String = town.pave(G.at(road[0],road[1]),G.at(road[2],road[3]))
		assert(link=="",link)
	develop(town,[[-7,1,"hunter"],[-6,2,"curer"],[-6,3,"olive"],[-6,4,"oil"],
		[-6,6,"glassworks"],[-7,6,"fitter"],[-8,3,"cooper"],[-9,4,"saddler"],
		[-9,6,"joiner"],[-7,7,"quartermaster"]])
	var beach := [4,-1,"sandpit"] if town.of_kind("light")<0 else [7,6,"sandpit"]
	develop(town,[beach,[-8,-1,"toolwright"],[-9,2,"bowyer"]])
	# Ask for the two first plank deliveries before the other western
	# trades replenish. Once a sample has been made, return to normal.
	for kind in ["toolwright","bowyer"]:town.s.sites[town.of_kind(kind)].priority=true

# On a busy street this player explicitly chooses the nearest entrance.
# Leave through roads alone where no door or branch needs a stop.
static func entrance(town, cell: int) -> void:
	if town.connected(cell): return
	for d in G.STEPS:
		if town.linked.has(cell+d) and town.s.roads.has(cell+d):
			assert(town.add_flag(cell+d)=="")
			return
	if town.spur(cell).is_empty():
		var flag: int=town.branch_point(cell)
		if flag>=0: assert(town.add_flag(flag)=="")

static func tools(town, _guards:=4, sampled:=false) -> void:
	var s: Dictionary=town.s
	if not sampled and s.tick%10!=1:return
	for kind in ["toolwright","bowyer"]:
		var shop:int=town.of_kind(kind)
		if shop>=0 and s.sites[shop].output:s.sites[shop].priority=false
	# The settlers bring three pairs of tongs. The smelter, the
	# toolsmith and the sword forge want them, and every later tool
	# comes from the toolsmith. Wait for the first completed tool
	# shipment. The smith now checks the tongs back in between jobs,
	# so requiring a visible smith would interrupt the sword forge.
	var smithy:int=town.of_kind("smith")
	if smithy>=0:
		s.sites[smithy].priority=s.sites[smithy].output<4
		var forge:int=town.of_kind("swordsmith")
		if forge>=0 and s.sites[forge].ready:
			var smith:bool=s.sites[smithy].output>0
			s.sites[forge].paused=not smith
			s.sites[forge].priority=smith and not s.made.has("sword")

static func develop(town, lots: Array) -> void:
	for row in lots:
		var cell := G.at(row[0], row[1])
		entrance(town,cell)
		# A hunter or forester can be crossing the lot when the order
		# arrives. Let that round trip finish under the normal placement rule.
		for i in 480:
			if town.can_build(cell,row[2])!="Wait for the worker to return":break
			town.advance()
		var why: String = town.build(cell,row[2])
		assert(why.is_empty(),"Cannot build %s at %s, %s" % [row[2],G.offset(cell),why])

const NORTH_ROADS:=[
	[-4,-4,-4,-7], [-4,-7,-4,-9], [-4,-9,-2,-9],
	[-4,-7,-6,-7], [-4,-9,-5,-9], [-3,-6,-2,-7]
]
const NORTH:=[
	[-3,-7,"terrace"], [-6,-10,"reedbed"],
	[-5,-10,"papermill"], [-2,-10,"printer"], [-3,-11,"inkworks"],
	[-6,-9,"bindery"], [-6,-8,"copperpit"], [-7,-7,"smeltery"],
	[-2,-5,"compassmaker"], [-9,-4,"dyeplot"], [-9,-2,"dyer"],
	[2,5,"pastryshop"], [0,-8,"chartroom"],
	[-10,-4,"loft"], [-8,-5,"pavilion"], [-1,-10,"terrace"], [-4,-11,"tailor"]
]

# Keep the original economy and its early time checks independent of
# this expansion. Every later kind also has to produce before the end.
static func village_goods(town) -> bool:
	for good in town.Book.GOODS:
		if town.s.made.has(good):continue
		if not NORTH.any(func(row):return town.Book.makes(row[2],good)):return false
	return true

static func shortage(town) -> void:
	for cell in town.s.sites:
		var b:Dictionary=town.s.sites[cell]
		if not b.ready or b.kind in ["pavilion","cheese","dairy","kitchen","orchard","saltern","potter","farm","hunter","pastryshop","press","bindery","printer","chartroom","tailor","loft","dyer","smeltery","compassmaker","curer","quartermaster","inn"]:
			print(b.kind," ",town.status(cell)," ",b.output," ",b.stock," ",town.missing(cell))
	print(town.total_stock())

static func northern_road(town, invitations: Array, hall_first := false) -> void:
	var s: Dictionary=town.s
	var start: int=s.tick
	var fort: int=town.of_kind("mine")
	var before: int=s.guards.size()
	var watch=town.Garrison
	# The unification caravans can exhaust both original quarries. Open
	# the ridge from the existing armoury road before ordering the fort.
	if hall_first:develop(town,[[-8,-4,"quarry"]])
	# Keep the far western trades covered. Freeze the other requests
	# before transferring one spare guard to the new northern watch.
	var relief:=-1
	for site in [G.at(4,4),G.at(4,-1),G.at(-5,1)]:
		if not s.sites[site].has("beds"):continue
		var staff:int=watch.roster(s,site).size()
		assert(watch.set_staff(town,site,staff)=="")
		if relief<0 and staff>1 and not watch.staffing_problem(town,site,staff-1):relief=site
	assert(relief>=0)
	assert(watch.set_staff(town,relief,watch.roster(s,relief).size()-1)=="")
	# Move the mine to the western ridge. Keep its old entrance.
	assert(town.retire(fort)=="")
	for i in 4000:
		town.advance()
		if not s.sites.has(fort) and not s.get("burns",{}).has(fort):break
	assert(not s.sites.has(fort) and not s.get("burns",{}).has(fort))
	develop(town,[[-3,-4,"fort"]])
	s.sites[fort].priority=true
	var first:=G.at(-10,-10) # Beyond even a fully staffed northern citadel.
	for i in 6500:
		assert(not town.territory.has(first))
		town.advance()
		if watch.roster(s,fort):break
	assert(watch.roster(s,fort).size()==1 and s.guards.size()==before and town.territory.has(first),str([s.guards.size(),before,town.status(fort),town.missing(fort),town.total_stock().stone,s.sites[fort].stock]))
	s.sites[fort].priority=false
	for row in NORTH_ROADS:
		var why: String=town.pave(G.at(row[0],row[1]),G.at(row[2],row[3]))
		assert(not why,str([row,why]))
	Shift.survey(town,G.at(-6,-3))
	Shift.survey(town,G.at(-6,-8))
	develop(town,[[-6,-3,"mine"]])
	develop(town,NORTH)
	# A peaceful settlement leaves the treasure on the ridge undisturbed.
	develop(town,[[-8,-9,"quarry"]] if town.Landmarks.blocks(s,G.at(-3,-8)) else [[-3,-8,"quarry"]])
	var site: int=town.of_kind("pavilion")
	var hall: Dictionary=s.sites[site]
	# A season of four fairs waits for this hall. A player builds it
	# first, like the fort. For one fair it may stand last: its guests
	# then find the compass maker already at work.
	hall.priority=hall_first
	for t in 50000:
		town.advance()
		tools(town,16)
		if hall.ready and hall.priority:hall.priority=false
		if t%10!=1 or not hall.ready or s.has("fair"):continue
		if hall.output==invitations.size() and s.made.size()==town.Book.GOODS.size():break
		if hall.output<invitations.size():
			var guest: int=invitations[hall.output]
			var why: String=town.Fair.request(town,site,guest)
			assert(not why,str([guest,why]))
	if hall.output!=invitations.size() or s.has("fair"):shortage(town)
	assert(hall.output==invitations.size() and not s.has("fair"),str([s.tick,s.get("fair"),town.status(site)]))
	for guest in invitations:assert(s.fairs.get(guest)==1)
	for good in town.Book.GOODS:
		assert(s.made.get(good,0)>0,"Never made "+good)
	print("North in %.1f s. %d residents, %d goods, %d deliveries, fairs held %d"%[(s.tick-start)*town.STEP,town.population(),s.made.size(),s.deliveries,hall.output])
