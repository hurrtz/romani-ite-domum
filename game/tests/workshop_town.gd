extends RefCounted

const Shift=preload("shift.gd")
const G = preload("../core/grid.gd")
# An ordinary starter layout. Use the same construction commands as a player,
# including spurs to the main street. The two coasts stay open for the charter.
# Settlers II has no homes: everybody lives in the Hall, so the layout's
# former courts and terraces are gone.
const ORDERS := [
	[-2,2,"saw"], [0,2,"mill"], [0,4,"oven"], [2,0,"well"],
	[2,2,"brew"], [3,2,"ranch"], [-3,1,"butcher"], [-2,0,"tanner"], [-5,3,"apiary"],
	[-3,-4,"mine"], [-6,-2,"pan"], [0,-1,"kiln"], [0,-2,"foundry"],
	[-3,-3,"smith"], [-2,-1,"mint"], [4,-2,"pantry"],
	[-1,4,"fold"], [-1,-3,"loom"], [-6,-1,"inn"], [1,4,"stable"],
	[4,-3,"market"],
	# At Settlers II rates one woodcutter and one farm cannot feed all this.
	[-5,0,"lodge"], [-4,-2,"lodge"], [5,6,"farm"]
]

static func plan(town) -> void:
	# The Settlers II forester plants on any free meadow in reach; there
	# is no plot cycle to set any more.
	# Reserve the first clearing for the western post. Resume felling
	# after the survey so the northern cutters can use a different trail.
	var lodge:Dictionary=town.s.sites[town.of_kind("lodge")]
	var paused:bool=lodge.paused
	lodge.paused=true
	assert(Shift.seam(town,"mine",G.at(-3,-4))>=0)
	lodge.paused=paused
	# The old square-grid streets are gone: under the Settlers II rules a
	# road starts at a flag, so every order gets its automatic spur instead.
	develop(town,ORDERS)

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
	town.s.sites[lot(town,-3,4)].priority=true

const FORGES:=[[-11,-2,"armourer"],[-11,-1,"swordsmith"],[-11,0,"shieldmaker"],[-9,0,"cordwainer"]]

# The forges get automatic spurs; the old square-grid cart track is gone.
static func armoury(town) -> void:
	develop(town,FORGES)

static func southern_road(town) -> void:
	if town.of_kind("armourer")<0:armoury(town)

	western_quarry(town)
	# Every workshop gets its automatic spur to the nearest flag. The old
	# square-grid streets to the south and west cannot start at a flag now.
	develop(town,HARVEST)
	develop(town,[[-7,1,"hunter"],[-6,3,"olive"],[-6,4,"oil"],
		[-6,6,"glassworks"],[-7,6,"fitter"],[-9,4,"saddler"],
		[-9,6,"joiner"],[-7,7,"quartermaster"]])
	var beach := [4,-1,"sandpit"] if town.of_kind("light")<0 else [7,6,"sandpit"]
	develop(town,[beach,[-8,-1,"toolwright"],[-9,2,"bowyer"]])
	# Ask for the two first plank deliveries before the other western
	# trades replenish. Once a sample has been made, return to normal.
	for kind in ["toolwright","bowyer"]:town.s.sites[town.of_kind(kind)].priority=true

# On a busy street this player explicitly chooses the nearest entrance.
# Leave through roads alone where no door or branch needs a stop. A flag
# only goes where the Settlers II spacing rule allows one.
static func entrance(town, cell: int) -> void:
	# A flag beside the plot is no use where no door may face it.
	if town.spur(cell): return
	for d in G.STEPS:
		if town.linked.has(cell+d) and town.s.roads.has(cell+d) and town.flag_issue(cell+d)=="":
			assert(town.add_flag(cell+d)=="")
			if town.spur(cell): return
	Shift.reach(town,cell)

# Where the order planned for (x, y) actually stands, or that point.
static func lot(town, x: int, y: int) -> int:
	return town.get_meta("lots",{}).get(Vector2i(x,y),G.at(x,y))

# The layout names its old square-grid addresses. Under the Settlers II
# rules a player takes that plot if it is legal, otherwise the nearest
# legal plot with a road or a branch flag: fewest hops, counting two more
# for each size class the plot could hold beyond this building's, so small
# buildings leave the scarce medium plots free. Ties take the lowest index.
static func choose(town, kind: String, target: int, facing:=0, inland:=false) -> int:
	if kind in town.Geology.MINES:return Shift.seam(town,kind,target)
	var size:int=town.Blueprint.size_of(kind)
	var best:=-1
	var cost:=INF
	for cell in town.open_land:
		var hops:=G.hops(cell,target)
		if hops>cost:continue
		if town.can_build(cell,kind,false,facing)!="":continue
		var c:=hops+2*maxi(0,mini(town.capacity(cell),town.Blueprint.Size.LARGE)-size)
		if c>cost or (c==cost and cell>best):continue
		# Salt pans, sand pits and shipyards work only near the coast.
		if town.Book.SHORE_WORK.has(kind) and not town.Fishery.shore(town.s,cell,town.Book.SHORE_WORK[kind]-1):continue
		if kind=="pier" and not town.Fishery.any(town.s,cell):continue
		# A gold wash works only beside granite, a beekeeper beside trees.
		if town.Book.NEAR_WORK.has(kind) and not town.near_ground(cell,town.Book.NEAR_WORK[kind]):continue
		if not town.spur(cell) and Shift.branch(town,cell)<0:continue
		# A farm wants open meadow around it: without it there is no field.
		if inland and town.Fishery.shore(town.s,cell,4):continue
		if kind=="farm":
			c+=2*maxi(0,8-town.Fields.room(town,cell))
			if c>cost or (c==cost and cell>best):continue
		best=cell
		cost=c
	return best

# A full district grows by a military building, as in Settlers II. Its
# reach does not depend on its size, so one sentry in a watch post (or a
# picket where no medium plot is left) claims the most land per guard.
# Take the plot nearest the target that claims new land; wait for the sentry.
static func claim(town, target: int) -> bool:
	var plots:=[]
	for cell in town.open_land:
		for k in ["post","picket"]:
			if town.can_build(cell,k,false)!="":continue
			if not town.spur(cell) and Shift.branch(town,cell)<0:continue
			var gain:=0
			for n in G.within(cell,town.Book.GARRISONS[k].reach):
				if town.s.land.get(n)=="" and not town.territory.has(n):gain+=1
			if gain<3:continue
			plots.append([G.distance(cell,target)-gain/10.0,plots.size(),cell,k])
			break
	plots.sort()
	# A flag on a nearby road does not always give the plot its entrance.
	var pick:=-1
	for i in plots.size():
		if town.can_build(plots[i][2],plots[i][3],false)=="" and Shift.reach(town,plots[i][2]):
			pick=i
			break
	if pick<0:return manned(town)
	var site:int=plots[pick][2]
	var kind:String=plots[pick][3]
	# Somebody may be crossing the plot, or a road to it may have changed.
	for i in 480:
		if town.can_build(site,kind)!="Wait for the worker to return":break
		town.advance()
	var refused:String=town.build(site,kind)
	assert(refused=="",refused)
	var b:Dictionary=town.s.sites[site]
	b.priority=true
	var ok:=Shift.until(town,func():
		steward(town)
		return b.ready and not town.Garrison.roster(town.s,site).is_empty()
	,6000)
	b.priority=false
	if ok and b.beds>1:
		# The other guards of a post are still marching in. Send them home
		# once they arrive: the first soldier already claims the whole radius.
		Shift.until(town,func():return town.Garrison.staffing_problem(town,site,1)=="",1200)
		var why:String=town.Garrison.set_staff(town,site,1)
		assert(why=="",why)
	return ok

# No plot is free for another garrison. Finish the ones on order first:
# each brings new land once its first soldier moves in.
static func manned(town) -> bool:
	var waiting:=[]
	for cell in town.s.sites:
		if town.Book.GARRISONS.has(town.s.sites[cell].kind) and town.Garrison.roster(town.s,cell).is_empty():waiting.append(cell)
	if waiting.is_empty():return false
	for cell in waiting:town.s.sites[cell].priority=true
	var ok:=Shift.until(town,func():
		steward(town)
		return waiting.any(func(cell):return not town.Garrison.roster(town.s,cell).is_empty())
	,6000)
	for cell in waiting:town.s.sites[cell].priority=false
	return ok

static func develop(town, lots: Array) -> void:
	var placed:Dictionary=town.get_meta("lots",{})
	for row in lots:
		var target := G.at(row[0], row[1])
		# A hunter or forester can be crossing the lot when the order
		# arrives. Let that round trip finish under the normal placement rule.
		for i in 480:
			if town.can_build(target,row[2])!="Wait for the worker to return":break
			town.advance()
		# An optional fourth entry names the door's side.
		var facing:int=row[3] if row.size()>3 else 0
		var kind:String=row[2]
		var cell:=choose(town,kind,target,facing)
		while cell<0:
			if not claim(town,target):
				# No large plot is left and no more land to claim: a player
				# makes do with a watchtower.
				assert(kind=="citadel","No room for %s near %s, %s" % [kind,G.offset(target),str(town.s.sites.values().filter(func(b):return not b.ready))])
				kind="fort"
			cell=choose(town,kind,target,facing)
		entrance(town,cell)
		var why: String = town.build(cell,kind,true,facing)
		assert(why.is_empty(),"Cannot build %s at %s, %s" % [kind,G.offset(cell),why])
		placed[Vector2i(row[0],row[1])]=cell
	town.set_meta("lots",placed)

# A Settlers II player stops a workshop once the Hall has plenty of what it
# makes. Otherwise the surplus fills the roads and the flags on the way.
static func steward(town) -> void:
	var s:Dictionary=town.s
	# Claiming land advances the clock by any number of ticks, so go by the
	# time of the last round and not by a fixed beat.
	if s.tick<town.get_meta("next_round",0):return
	town.set_meta("next_round",s.tick+100)
	# The smith draws tools by lot. A player orders those somebody waits for.
	town.ToolOrders.restock(town)
	var resting:Dictionary=town.get_meta("resting",{})
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if not b.ready or not town.Book.RECIPES.has(b.kind):continue
		# Toolmakers have no fixed product and make only what is missing.
		if town.Book.products(b.kind).is_empty():continue
		var least:=9999
		for good in town.Book.products(b.kind):
			least=mini(least,town.available(G.HOME,good) if town.Book.GOODS.has(good) else 0)
		# Goals count what a workshop makes, so let it make a dozen first.
		if not b.paused and least>=30 and b.output>=12:
			b.paused=true
			resting[cell]=true
		elif resting.has(cell) and least<15:
			b.paused=false
			resting.erase(cell)
	town.set_meta("resting",resting)
	reopen(town)

# A seam holds a dozen loads or so. Shortly before it is worked out the
# player opens the next one, or the whole metal branch stands still.
const LAST_LOADS := 6

static func reopen(town) -> void:
	var s:Dictionary=town.s
	rewash(town)
	refish(town)
	sow(town)
	for kind in ["mine","copperpit"]:
		var pits:Array=s.sites.keys().filter(func(cell):return s.sites[cell].kind==kind)
		if not pits or pits.any(func(cell):return not s.sites[cell].ready or town.Geology.left(s,cell)>LAST_LOADS):continue
		var next:=Shift.seam(town,kind)
		if next<0 or not Shift.reach(town,next):continue
		var why:String=town.build(next,kind)
		assert(why=="",why)

# Settlers II makes one sack, one loaf and one barrel from a sheaf, and the
# baker needs a bucket of water for every loaf. So a town needs several farms
# and wells. The player adds one whenever the Hall has run out and somebody
# waits for it.
const MORE := {"farm":["grain",5],"well":["water",4]}

static func sow(town) -> void:
	for kind in MORE:widen(town,kind,MORE[kind][0],MORE[kind][1])

static func widen(town, kind: String, good: String, most: int) -> void:
	var s:Dictionary=town.s
	if s.tick<town.get_meta("next_"+kind,0) or town.available(G.HOME,good):return
	var old:int=town.of_kind(kind)
	if old<0:return
	var working:=0
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind!=kind:continue
		if not b.ready:return
		if kind!="farm" or town.Fields.room(town,cell):working+=1
	if working>=most or not s.sites.keys().any(func(cell):return town.connected(cell) and s.sites[cell].ready and not s.sites[cell].paused and town.missing(cell).has(good)):return
	town.set_meta("next_"+kind,s.tick+1500)
	# Leave the shore to the trades that need it.
	var next:=choose(town,kind,old,0,true)
	if next<0 or not Shift.reach(town,next):return
	var why:String=town.build(next,kind)
	assert(why=="",why)

# A fished-out shore stays empty, as in Settlers II. The player builds the
# next hut on another one, and looks again later if none is in the claim.
static func refish(town) -> void:
	var s:Dictionary=town.s
	var old:int=town.of_kind("pier")
	if old<0 or s.tick<town.get_meta("next_shore",0):return
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind=="pier" and (not b.ready or town.Fishery.reachable(town,cell)):return
	town.set_meta("next_shore",s.tick+3000)
	var next:=choose(town,"pier",old)
	if next<0 or not Shift.reach(town,next):return
	var why:String=town.build(next,"pier")
	assert(why=="",why)

# The quarries cut away the granite a gold wash stands beside. The player
# moves to another outcrop, or there are no more coins.
static func rewash(town) -> void:
	var s:Dictionary=town.s
	var old:int=town.of_kind("pan")
	if old<0:return
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind=="pan" and (not b.ready or town.near_ground(cell,"rock")):return
	var next:=choose(town,"pan",old)
	if next<0 or not Shift.reach(town,next):return
	var why:String=town.build(next,"pan")
	assert(why=="",why)

static func tools(town, _guards:=4, sampled:=false) -> void:
	var s: Dictionary=town.s
	if not sampled and s.tick%10!=1:return
	steward(town)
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
			# Leave the forge at rest once there are swords enough, or it
			# takes the iron the fitter needs.
			if not town.get_meta("resting",{}).has(forge):s.sites[forge].paused=not smith
			s.sites[forge].priority=smith and not s.made.has("sword")

const WOODS:=[[-7,0,"forester"],[-6,1,"lodge"],[-8,1,"forester"],[-7,2,"lodge"],[-4,1,"saw"]]

const NORTH:=[
	[-6,-10,"reedbed"],
	[-5,-10,"papermill"], [-2,-10,"printer"], [-3,-11,"inkworks"],
	[-6,-9,"bindery"], [-6,-8,"copperpit"], [-7,-7,"smeltery"],
	[-2,-5,"compassmaker"], [-9,-4,"dyeplot"], [-9,-2,"dyer"],
	[2,5,"pastryshop"], [0,-8,"chartroom"],
	[-10,-4,"loft"], [-8,-5,"pavilion"], [-4,-11,"tailor"]
]

# Every good somebody makes without being asked. The shipyard builds a boat
# only for a ferry that finds none, and the Hall opens with a dozen.
static func goods(town) -> Array:
	return town.Book.GOODS.keys().filter(func(good):return good!="boat")

# Keep the original economy and its early time checks independent of
# this expansion. Every later kind also has to produce before the end.
static func village_goods(town) -> bool:
	for good in goods(town):
		if town.s.made.has(good):continue
		if not NORTH.any(func(row):return town.Book.makes(row[2],good)):return false
	return true

static func shortage(town) -> void:
	for cell in town.s.sites:
		var b:Dictionary=town.s.sites[cell]
		if not b.ready or b.kind in ["pavilion","cheese","dairy","kitchen","orchard","saltern","potter","farm","hunter","pastryshop","press","bindery","printer","chartroom","tailor","loft","dyer","smeltery","compassmaker","quartermaster","inn"]:
			print(b.kind," ",town.status(cell)," ",b.output," ",b.stock," ",town.missing(cell))
	print(town.total_stock())

static func northern_road(town, invitations: Array, hall_first := false) -> void:
	var s: Dictionary=town.s
	var start: int=s.tick
	var fort: int=town.of_kind("mine")
	var before: int=s.guards.size()
	var watch=town.Garrison
	# The streets may have grown over the fields of the first farm. A
	# player moves it to open meadow, or flour runs short for four fairs.
	for cell in s.sites.keys():
		var b:Dictionary=s.sites[cell]
		if b.kind=="farm" and b.ready and not b.closing and not town.Fields.room(town,cell):
			assert(town.retire(cell)=="")
			develop(town,[[7,8,"farm"]])
	# One log makes one board, as in Settlers II. A player doubles the wood
	# trade before ordering a whole district.
	develop(town,WOODS)
	# The unification caravans can exhaust both original quarries. Open
	# the ridge from the existing armoury road before ordering the fort.
	if hall_first:develop(town,[[-8,-4,"quarry"]])
	# Keep the far western trades covered. Freeze the other requests
	# before transferring one spare guard to the new northern watch.
	var relief:=-1
	for site in [lot(town,4,4),lot(town,4,-1),lot(town,-5,1)]:
		if not s.sites.has(site) or not s.sites[site].has("beds"):continue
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
	var spot:=Vector2i(G.offset(fort))
	develop(town,[[spot.x,spot.y,"fort"]])
	fort=lot(town,spot.x,spot.y)
	s.sites[fort].priority=true
	# The nearest open land beyond the border that the fort's first sentry
	# claims. The posts of a grown town may already hold all of it.
	var first:=-1
	for n in G.within(fort,watch.radius("fort",1)):
		if s.land.get(n)=="" and not town.territory.has(n) and (first<0 or G.distance(n,fort)<G.distance(first,fort)):first=n
	for i in 6500:
		assert(first<0 or not town.territory.has(first))
		town.advance()
		if watch.roster(s,fort):break
	assert(watch.roster(s,fort).size()>=1 and s.guards.size()==before and (first<0 or town.territory.has(first)),str([s.guards.size(),before,town.status(fort),town.missing(fort),town.total_stock().stone,s.sites[fort].stock]))
	s.sites[fort].priority=false
	# Automatic spurs replace the old northern streets, and each mine
	# order sends the geologist to the nearest seams of its ore.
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
		if hall.output==invitations.size() and goods(town).all(func(good):return s.made.has(good)):break
		if hall.output<invitations.size():
			var guest: int=invitations[hall.output]
			var why: String=town.Fair.request(town,site,guest)
			assert(not why,str([guest,why]))
	if hall.output!=invitations.size() or s.has("fair"):shortage(town)
	assert(hall.output==invitations.size() and not s.has("fair"),str([s.tick,s.get("fair"),town.status(site)]))
	for guest in invitations:assert(s.fairs.get(guest)==1)
	for good in goods(town):
		assert(s.made.get(good,0)>0,"Never made "+good)
	print("North in %.1f s. %d residents, %d goods, %d deliveries, fairs held %d"%[(s.tick-start)*town.STEP,town.population(),s.made.size(),s.deliveries,hall.output])
