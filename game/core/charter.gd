extends "economy.gd"

const MILESTONES := [
	{"title": "First planks", "hint": "Build a sawmill to turn logs into planks.", "goal": 6, "target": "saw", "unit": "planks"},
	{"title": "The island loaf", "hint": "Build a mill and a bakery to use your grain.", "goal": 6, "target": "mill", "unit": "loaves"},
	{"title": "Fresh water", "hint": "Build a well and draw water for the brewers and bakers.", "goal": 6, "target": "well", "unit": "buckets"},
	{"title": "Open for trade", "hint": "Build a trading quay by the sea and supply its first ship.", "goal": 1, "target": "wharf", "unit": "order"},
	{"title": "A bolt of cloth", "hint": "Raise sheep and weave wool into cloth.", "goal": 4, "target": "fold", "unit": "cloth"},
	{"title": "The island fleet", "hint": "Supply three ships. Click the quay to see what it still needs.", "goal": 3, "target": "wharf", "unit": "orders"},
	{"title": "A light at sea", "hint": "Build the lighthouse on a free stretch of coast.", "goal": 1, "target": "light", "unit": "light"}
]

func progress(chapter: int) -> int:
	match chapter:
		0: return s.made.get("board", 0)
		1: return s.made.get("bread", 0)
		2: return s.made.get("water", 0)
		3, 5: return s.orders
		4: return s.made.get("cloth", 0)
		6: return count("light")
	return 0

func next_kind() -> String:
	if s.ribbon:
		return ""
	if s.chapter == 0:
		if count("lodge",false) == 0:
			return "lodge"
		if count("quarry",false) == 0:
			return "quarry"
	if count("forester",false)==0 and count("lodge",false)>0:
		return "forester"
	if s.chapter == 1 and count("farm",false) == 0:
		return "farm"
	if s.chapter == 3 and count("pier",false) == 0:
		return "pier"
	if s.chapter == 1 and count("mill", false) > 0:
		return "oven"
	if s.chapter == 4 and count("fold", false) > 0:
		return "loom"
	return MILESTONES[s.chapter].target

func current_hint() -> String:
	if s.ribbon:
		return "Keep building at your own pace."
	match next_kind():
		"lodge": return "Place woodcutters near trees to get logs."
		"forester": return "Place a free forester near the woodcutters to replant clearings."
		"quarry": return "Build stonecutters beside a granite outcrop."
		"farm": return "Build a wheat farm to start growing grain."
		"pier": return "Build a fishing hut on the coast for the first ship."
	return MILESTONES[s.chapter].hint

# A busy port may refill every empty slot on every dispatch. Give refunded
# materials a chance to leave before the next wave of ordinary orders.
func dispatch() -> void:
	clear_ruins()
	super.dispatch()

func advance() -> void:
	super.advance()
	if s.tick % 5 == 0:
		while not s.ribbon and progress(s.chapter) >= MILESTONES[s.chapter].goal:
			notice("Town",G.home(s),"The charter: “%s” is done."%MILESTONES[s.chapter].title,"light" if s.chapter == MILESTONES.size()-1 else "milestone")
			s.chapter += 1
			s.ribbon = s.chapter == MILESTONES.size()
			if s.ribbon:
				s.finished_tick = s.tick

func status(cell: int) -> String:
	var b: Dictionary = s.sites[cell]
	if b.has("captor"):return "Occupied by "+Landmarks.NAMES[s.landmarks[b.captor].id]
	if s.get("raid",{}).get("post")==cell:return "Enemy soldier approaching"
	if b.closing:
		return "Returning supplies to the hall"
	if b.ready and b.kind == "inn" and s.tick < s.feast_until:
		return "%s. Workshops run %d%% faster for %d s" % [served().name,served().boost,ceili((s.feast_until-s.tick)*STEP)]
	if b.paused:
		return "Paused"
	if b.has("boxed"):
		return "Add a flag on the neighbouring road" if s.roads.has(front(cell)) else "Clear a plot beside this building"
	if not connected(cell):
		return "Needs a road to the hall"
	if b.ready and b.kind in Book.CIVIC:return "Its workshops run 25% faster"
	if b.ready and b.kind in Geology.MINES and Geology.idle(s,cell):return "Seam depleted"
	var staffing := Assignments.status(b)
	if staffing:
		return staffing
	if s.get("under_attack",{}).has(cell):return "Under attack"
	for m in s.get("marches",[]):
		if m.columns.has(cell):return Expedition.status(m)
	if Garrison.committed(s,cell):
		if s.mission.stage == "packing":
			var cargo := missing(cell)
			return "Packing" if cargo.is_empty() else "Packing. Still needs " + Book.label(cargo)
		return Expedition.status(s.mission)
	if b.ready and b.kind in Book.GARRISONS:
		if b.beds == 0:
			return "No staff requested"
		var present := Garrison.roster(s,cell).size()
		if present:
			return ""
		if not Garrison.roster(s,cell,true).is_empty():
			return "Guards on the road"
		return "Waiting for guards at the Hall"
	if b.kind=="stall" and b.ready:
		return Surplus.status(self,cell,b)
	if b.kind in Warehouses.KINDS and b.ready:
		return "Open"
	if Blueprint.grading(b):
		return Blueprint.label(b)
	if b.has("errand"):return Doorstep.label(b)
	if b.ready and b.kind in Book.RECIPES and not b.has("hunt") and rack_full(cell):
		return "Waiting for pickup"
	if b.ready and b.kind=="catapult":return Catapult.status(self,cell)
	if ordering(b):return ordering(b).status(self,cell)
	var lacking := missing(cell)
	if not lacking.is_empty():
		var still := missing(cell, true)
		if still.is_empty():
			return "Supplies on the road"
		if Emergency.holds(self,cell):return Emergency.HOLD
		return "Needs " + (Book.either() if b.ready and Book.RECIPES.get(b.kind,{}).has("any") else Book.label(still))
	if not b.ready:
		return Blueprint.label(b)
	if Book.SHORE_WORK.has(b.kind) and not Fishery.shore(s,front(cell),Book.SHORE_WORK[b.kind]):
		return "No coast within %s points" % ["seven","eight"][Book.SHORE_WORK[b.kind]-7]
	if Book.NEAR_WORK.has(b.kind) and not near_ground(cell,Book.NEAR_WORK[b.kind]):
		return "No trees within three points" if Book.NEAR_WORK[b.kind]=="tree" else "No granite within three points"
	match b.kind:
		"court","terrace": return "%d / %d families fed" % [servings(b,s.tick),Book.HOMES[b.kind]]
		"house": return "Supper served" if b.served > s.tick else "Waiting for supper"
		"hunter":
			if b.has("hunt"):
				return Hunter.task(b.hunt,b.progress)
			return "Resting before the next trip" if b.get("rest_until",0)>s.tick else "Watching for game"
		"forester":
			if b.has("tending"):
				return Forester.LABELS[Forester.phase(b.tending,b.progress)]
			if Forester.choose(self,cell).is_empty():return "No free meadow within reach"
			return "Resting before the next trip" if b.get("rest_until",0)>s.tick else "Ready to plant"
		"farm":
			if b.has("farming"):
				var step:=Fields.phase(b.farming,b.progress)
				if step==Fields.Phase.WORK:return "Sowing grain" if b.farming.sow else "Harvesting grain"
				return Fields.LABELS[step]
			# A farmer between two trips may also be waiting for grain to ripen.
			if not Fields.count(self,cell) and Fields.choose(self,cell).is_empty():return "No room for fields within two points"
			return "Resting before the next trip" if b.get("rest_until",0)>s.tick else "Working"
		"pier":
			if b.has("fishing"):return Fishery.LABELS[Fishery.phase(b.fishing,b.progress)]
			if not Fishery.reachable(self,cell):return "No fish within seven points"
			return "Resting before the next trip" if b.get("rest_until",0)>s.tick else "Working"
		"lookout": return "Watching 20 points away" if Assignments.ready(b) else "Waiting for a scout"
		"hall": return "%d trips completed" % s.deliveries
		"wharf": return "Loading the ship"
		"factor": return "Packing the order" if b.order>=0 else "Choose a merchant order"
		"market": return "Packing the order"
		"inn": return "Preparing the "+menu(b).name.to_lower()
		"barracks": return "Training a "+Book.WEAPONS[b.get("weapon","sword")].to_lower() if Assignments.ready(b) else "Waiting for a trainee"
		"light": return "The light is shining"
		"yard":
			if b.has("skiff_for"):
				if not connected(b.skiff_for) or not route(cell,b.skiff_for):return "Reconnect the fishing hut"
				return "Building a rowing boat"
			if b.has("ships"):return "Building a ship, step %d of %d"%[b.ships+1,Ships.STEPS]
			return Book.STAGES[b.stage].name if on_skylark(b) else "Building boats"
	if b.kind=="quarry":
		if b.has("cutting"):
			return Granite.LABELS[Granite.phase(b.cutting,b.progress)]
		if not gathering_routes(cell,"quarry"):return "No reachable granite left"
		if b.get("rest_until",0)>s.tick:return "Resting before the next trip"
		if not Granite.available(self,cell):return "Waiting for a free rock face"
	if b.kind == "lodge":
		if b.has("harvest"):
			return Woodland.LABELS[Woodland.phase(b.harvest,b.progress)]
		if b.get("rest_until",0)>s.tick:return "Resting before the next trip"
		if Woodland.choose(s,cell).is_empty():
			return "Waiting for reachable trees"
	return "Digging in the deep galleries" if b.has("deep") else "Working"

func barter(good:String) -> String:
	var terms:=Book.offer(good)
	if not terms:return "Choose a trade good"
	var payment:String=terms.keys().front()
	if available(G.home(s),payment)<terms[payment]:
		return "Keep "+Book.label(terms)+" free at the Hall"
	var hall:Dictionary=s.sites[G.home(s)]
	consume(hall,terms)
	receive(hall,{good:1})
	return ""

# A flag takes its building along, as in Settlers II (GameWorld::DestroyFlag).
func remove_road(cell:int) -> String:
	return Roadworks.order(self,cell,true)

func retirement_problem(cell:int) -> String:
	if G.hall(s,cell) or not s.sites.has(cell):
		return "Choose a workshop or cottage"
	var b: Dictionary = s.sites[cell]
	if b.closing:
		return "Already being cleared"
	if b.has("family") and b.kind not in Warehouses.KINDS:
		if population()<=b.family.size():
			return "Keep one home for your residents"
		for id in b.family:
			if s.people[id].phase=="watch":
				return "This is a guard’s home"
	if b.kind in Book.GARRISONS and b.ready:
		return Garrison.closing_problem(self,cell)
	return ""

# Settlers II gives nothing back: the building burns with everything in it,
# a building site just goes, and the flag and its roads stay (RttR
# buildings/noBaseBuilding.cpp:84, nobUsual.cpp:95, noBuildingSite.cpp:101).
func retire(cell:int) -> String:
	var problem:=retirement_problem(cell)
	if problem:return problem
	salvage(cell)
	fall(cell)
	return ""

# What can be saved goes out to the flag as far as there is room, planks and
# stone by turns (RttR noBaseBuilding::destroy). The rest burns.
func salvage(cell:int) -> void:
	var b:Dictionary=s.sites[cell]
	var back:=Research.salvage(s,b)
	while back:
		for good in back.keys():
			b.stock[good]=b.stock.get(good,0)+1
			if set_out(cell,good)<0:
				b.stock[good]-=1
				return
			back[good]-=1
			if not back[good]:back.erase(good)

func fall(cell:int) -> void:
	var held:=territory
	raze(cell)
	forfeit(held)
	clear_ruins()

# The town is counted again afterwards, once for all that go together.
func demolish(cell:int,burns:=true) -> void:
	var b:Dictionary=s.sites[cell]
	Rowboats.remove(self,cell)
	if b.kind in Book.GARRISONS:
		Garrison.abandon(self,cell)
	if b.kind=="stall" and b.ready:
		Surplus.list_goods(self,cell,"",b.sale.keep)
	Assignments.release(self,b)
	if b.erase("turned"):b.progress=0.
	b.erase("tending")
	b.erase("farming")
	b.erase("fishing")
	if b.has("hunt"):
		Hunter.deliver(self,b)
	Woodland.finish(self,b)
	Granite.release(self,b,false)
	b.closing = true
	b.paused = true
	if b.ready and burns:Fire.ignite(s,cell,b.kind)
	if b.kind==Harbours.KIND and b.ready:Harbours.close(self,cell)
	if b.kind=="hall":s.landings.erase(cell)
	if not s.get("landings",[0]):s.erase("landings")
	if b.kind in Warehouses.KINDS or b.kind=="hall":
		Warehouses.register(s)
		Warehouses.vacate(self,cell)
		Roadworks.unhook(self)
	turn_away(cell)

func raze(cell:int) -> void:
	demolish(cell)
	reindex()
	Relay.Rerouting.refresh(self)

# What goes over with a building: its walls and everything in it.
func estate(cell:int) -> Dictionary:
	var b:Dictionary=s.sites[cell]
	return {"kind":b.kind,"facing":b.facing,"stock":b.stock.duplicate(),"origin":b.get("origin",s.culture)}

# Whatever opens onto the same flag changes hands with a garrison or a Hall.
# Nothing does if that takes a Hall or a harbour along with a garrison.
func tenants(cell:int) -> Array:
	var others:Array=s.sites.keys().filter(func(n):return n!=cell and front(n)==front(cell))
	if s.sites[cell].kind!="hall" and others.any(func(n):return G.hall(s,n) or s.sites[n].kind==Harbours.KIND):return []
	for n in others:
		if not s.sites[n].ready and not s.sites[n].closing:raze(n)
	return [cell]+others.filter(func(n):return s.sites[n].ready and not s.sites[n].closing)

# These buildings and their flags go over to somebody else as they stand
# (owner, 2026-12-26). The roads there end. Whoever lived or worked in them
# runs off: home as far as a road still leads there, otherwise across the
# land until they drop. → what the others receive.
func cede(cells:Array,cuts:={}) -> Dictionary:
	var passed:={}
	var ends:Dictionary=s.get("cuts",{}).duplicate()
	ends.merge(cuts)
	for cell in cells:
		passed[cell]=estate(cell)
		ends[front(cell)]=true
		demolish(cell,false)
	reindex()
	closing=Roadworks.plan(self,ends)
	Roadworks.finish(self)
	# What came from there and is still on our roads goes on as the Hall's.
	for q in s.freight.values():
		if q.from in cells:
			q.from=G.home(s)
			q.path[0]=q.from
	for cell in cells:
		for id in s.sites[cell].get("family",[]).duplicate():
			if s.people[id].phase!="idle":Residents.move_in(s,s.people[id],G.home(s))
		Residents.depart(s,s.sites[cell])
		s.sites.erase(cell)
	reindex()
	for p in s.people.values()+s.mules:
		if p.phase!="back" or not cells.any(func(cell):return p.site==cell or cell in p.path):continue
		p.erase("outing")
		p.erase("stride")
		Residents.Withdrawal.remember(p,sections.owner)
	return passed

# A building taken from others. It keeps the look of its builders, and
# whatever lies in it is ours. Nobody works there before a road leads to it.
func occupy(cell:int,b:Dictionary) -> void:
	if b.kind=="hall":
		if not s.has("landings"):s.landings=[]
		s.landings.append(cell)
	put(cell,b.kind,true,false,b.facing,false)
	var site:Dictionary=s.sites[cell]
	site.stock=b.stock
	if b.origin!=s.culture:site.origin=b.origin
	if b.kind=="hall":site.family=[]
	s.roads[cell+b.facing]=true
	s.markers[cell+b.facing]=true
	# The tools in the chest and the donkeys in the stable of a founding Hall.
	for kit in b.get("chest",{}):s.equipment[kit]+=b.chest[kit]
	for tack in b.get("donkeys",[]):
		PackTrains.add(s,cell)
		s.team+=1
		s.mules.back().tack=tack
		if tack:s.rigged=s.get("rigged",0)+1

# Whether a building of others falls to us: it and its flag stand on our
# land, inside the border stones.
func gains(cell:int,flag:int) -> bool:
	return [cell,flag].all(func(n):return territory.has(n) and not border.has(n))

# Settlers II: what stands on land that is lost, or that has become the
# border, is lost: buildings, sites, flags and the roads across it. A
# Hall and a manned garrison hold land of their own (RttR
# world/GameWorld.cpp:416-444, 656-692).
func forfeited(held:Dictionary,left:Dictionary) -> Dictionary:
	var gone:={}
	for n in held:
		if left.has(n):continue
		gone[n]=true
		for d in G.FAN:
			if left.has(n+d):gone[n+d]=true
	var sites:=[]
	var spared:={}
	var safe:=havens()
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		var flag:=front(cell)
		if not gone.has(cell) and not gone.has(flag):continue
		if G.hall(s,cell) or b.has("captor") or on_watch(cell) or cell in safe:spared[flag]=true
		elif not b.closing:sites.append(cell)
	var streets:={}
	for n in gone:
		if s.roads.has(n) and not spared.has(n):streets[n]=true
	return {"sites":sites,"roads":streets,"spared":spared}

# What is finished and stands on the land of somebody else now is theirs. The
# rest burns.
func forfeit(held:Dictionary,players:=[]) -> int:
	var lost:=forfeited(held,territory)
	var heirs:={}
	for cell in lost.sites:
		var flag:=front(cell)
		for town in players:
			if town!=self and s.sites[cell].ready and not lost.spared.has(flag) and town.gains(cell,flag):heirs[cell]=town
		if not heirs.has(cell):demolish(cell)
	if lost.sites.size()>heirs.size():
		reindex()
		Relay.Rerouting.refresh(self)
	if heirs:
		var passed:=cede(heirs.keys(),lost.roads)
		for town in players:
			var ours:=passed.keys().filter(func(cell):return heirs[cell]==town)
			if not ours:continue
			for cell in ours:town.occupy(cell,passed[cell])
			town.reindex()
			town.won(ours)
	elif lost.roads:
		var cuts:Dictionary=s.get("cuts",{}).duplicate()
		cuts.merge(lost.roads)
		closing=Roadworks.plan(self,cuts)
		Roadworks.finish(self)
	if lost.sites:
		var burnt:int=lost.sites.size()-heirs.size()
		var words:="%s burnt with it"%Book.numbered(burnt,"building") if burnt else ""
		if heirs:words="%s went over to the enemy"%Book.numbered(heirs.size(),"building")+(", and %s burnt"%Book.numbered(burnt,"building") if burnt else "")
		notice("Watch",lost.sites[0],"You lost land, and %s."%words if not heirs or not burnt else "You lost land. %s."%words,"defeat")
	return lost.sites.size()

# Buildings that fell to us with the land, the dearest ones by name.
const NAMED:=4
func won(cells:Array) -> void:
	var tally:={}
	for cell in cells:tally[s.sites[cell].kind]=tally.get(s.sites[cell].kind,0)+1
	var worth:=func(kind):return Book.COST[kind].values().reduce(func(sum,n):return sum+n,0)
	var kinds:=tally.keys()
	kinds.sort_custom(func(a,b):return worth.call(a)>worth.call(b) if worth.call(a)!=worth.call(b) else a<b)
	kinds=kinds.slice(0,NAMED)
	var names:=kinds.map(func(kind):return Book.NAMES[kind].to_lower()+(" (%d)"%tally[kind] if tally[kind]>1 else ""))
	var rest:int=cells.size()-kinds.reduce(func(sum,kind):return sum+tally[kind],0)
	if rest:names.append("%d more"%rest)
	notice("Watch",cells[0],"%s on the new land %s yours: %s. A road is all %s."%[Book.numbered(cells.size(),"building"),"is" if cells.size()==1 else "are",", ".join(names),"it needs" if cells.size()==1 else "they need"],"border")

# What the player would lose besides the garrison itself.
func toll(cell:int) -> Array:
	if not on_watch(cell):return []
	return forfeited(territory,coverage(cell,0)).sites.filter(func(at):return at!=cell)

# Nothing leaves a ruin any more and nothing is brought to it. Goods lying at
# a flag on their way there turn off to a warehouse.
func turn_away(cell:int) -> void:
	for key in s.freight.keys():
		var q:Dictionary=s.freight[key]
		if q.from!=cell and q.to!=cell:continue
		if q.aboard:
			if q.to==cell and q.has("slot"):q.reroute=true
			continue
		if q.runner>=0:
			var lane:Dictionary=s.carriers[q.runner]
			Posts.turn_back(s,lane)
			PackTrains.hitch(s,lane)
		s.freight.erase(key)
	s.sites[cell].stock.clear()

# The plot stays taken until everybody is out and no load is underway there.
func clear_ruins() -> void:
	var cleared := false
	for cell in s.sites.keys():
		var b: Dictionary = s.sites[cell]
		if not b.closing:
			continue
		# Whatever a carrier still brought in is lost with the rest.
		b.stock.clear()
		var waiting := Garrison.marching(s,cell)
		for person in s.people.values():
			# Whoever is past the flag on the way home no longer needs the door.
			if person.phase=="back" and person.path.front()==cell and person.position>=1. and not person.has("lost_steps") and not person.has("row_to") and person.path.size()>2:
				Residents.Withdrawal.shorten(person)
			# Every other walk through this door has to end first.
			if cell in person.path:waiting=true
		for animal in s.mules:
			if cell in animal.path:waiting=true
		for lane in s.carriers:
			if lane.has("trip") and cell in lane.trip: waiting=true
		for id in b.get("family",[]):
			if s.people[id].phase!="idle": waiting=true
		for q in s.freight.values():
			if q.to == cell or q.from == cell:
				waiting = true
		for index in sections.ends.get(cell,[]):
			if s.carriers[index].has("staff"): waiting=true
		if not waiting:
			for index in sections.ends.get(cell,[]):
				var lane: Dictionary=s.carriers[index]
				for id in lane.crew.duplicate():Posts.depart(self,lane,id)
				if lane.has("pack"): PackTrains.release(self,lane)
			Residents.depart(s,b)
			s.sites.erase(cell)
			cleared = true
	if cleared:
		reindex()

func day() -> int:
	return Calendar.day(s.tick)

func season() -> int:
	return Calendar.season_at(float(s.tick)/HZ,Climate.year(s))

func raining() -> bool:
	# Wait for the first audible drops before switching the ambience.
	var now := Calendar.cycle(s.seed,float(s.tick)/HZ)
	return now.y>=Calendar.STARTS+1. and not Calendar.dry(s.seed,int(now.x),Climate.year(s))

func town_name() -> String:
	if s.get("mode") == "guild":
		return "Gullhaven"
	return island_name(s.seed)

static func island_name(number: int) -> String:
	if number == 144:
		return "Alder Bay"
	var first := ["Juniper", "Ember", "Moss", "Rowan", "Willow", "Wind", "Hazel", "Bell"]
	var last := ["Cove", "Reach", "Haven", "Bank", "Sound", "Isle", "Bay"]
	return first[number % first.size()] + " " + last[floori(number / 8.0) % last.size()]
