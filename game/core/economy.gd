extends "village.gd"

const Rowboats=preload("rowboats.gd")
const ToolOrders=preload("tool_orders.gd")
const Shares=preload("shares.gd")
const Emergency=preload("emergency.gd")
const Batches=preload("batches.gd")
const Doorstep=preload("doorstep.gd")
const Catapult=preload("catapult.gd")
const Counterattack=preload("counterattack.gd")
const Siege=preload("siege.gd")
const Clash=preload("clash.gd")
const Downfall=preload("downfall.gd")
const Expedition = preload("expedition.gd")
const Hunter = preload("hunter.gd")
const Fields = preload("fields.gd")
const Fishery = preload("fishery.gd")
const Calendar = preload("calendar.gd")
const HZ := Calendar.HZ
const STEP := 1.0 / HZ
const LOCAL_LIMIT := 6
const SUPPER := 42 * HZ

func start(world_seed := 144, culture := 0, options := Options.STANDARD, original:=false) -> void:
	super.start(world_seed,culture,options,original)
	dispatch()

# A ferry boat takes one board and 1,355 game frames (RttR shipwright,
# BLD_WORK_DESC and JobConsts.cpp:46).
const BOAT_COST := {"board":1}
const BOAT_SECONDS := 22.6

# Settlers II puts no cap on goods in transit; flags and roads limit them.
const MANIFEST := 1000
func manifest_limit() -> int:
	return MANIFEST

func servings(b: Dictionary, tick: int) -> int:
	if b.kind=="house":
		return int(b.served>tick)
	var total := 0
	for until in b.meals:
		if until>tick:
			total += 1
	return total

func fed() -> int:
	var total := 0
	for b in s.sites.values():
		if b.kind in Book.HOMES and b.ready and not b.closing:
			total += servings(b,s.tick)
	return total

func order_supper(cell: int, b: Dictionary, capacity: int) -> void:
	var hungry: int = Book.HOMES[b.kind]-servings(b,s.tick+7*HZ)
	if hungry<=0:
		return
	for good in Book.SUPPER:
		hungry -= amount(cell,good)+incoming(cell,good)
	for good in Book.SUPPER:
		while hungry>0 and s.freight.size()<capacity:
			var src := source_for(cell,good)
			if src<0:
				break
			request(src,cell,good)
			hungry -= 1

func next_meal(b: Dictionary, i: int) -> int:
	return b.served if b.kind=="house" else b.meals[i]

# A serving leaves stock at once. Remember the dish while the household
# is fed so the table and inspection can distinguish it from the next load.
func dish(b: Dictionary, i: int) -> String:
	if b.has("dishes") and next_meal(b,i)>s.tick:
		return b.dishes[i]
	return ""

func feed(cell: int, b: Dictionary) -> void:
	for i in Book.HOMES[b.kind]:
		if next_meal(b,i)>s.tick:
			continue
		for good in Book.SUPPER:
			if amount(cell,good)<=0:
				continue
			b.stock[good] -= 1
			s.eaten += 1
			if not b.has("dishes"):
				b.dishes = []
				b.dishes.resize(Book.HOMES[b.kind])
				b.dishes.fill("")
			b.dishes[i]=good
			if b.kind=="house":
				b.served = s.tick+SUPPER
			else:
				b.meals[i] = s.tick+SUPPER
			break

func incoming(cell: int, good: String) -> int:
	var count_goods := 0
	for person in s.freight.values():
		if person.to == cell and person.good == good:
			count_goods += 1
	return count_goods

func total_stock() -> Dictionary:
	var result := {}
	for good in Book.GOODS:
		result[good] = 0
	var pack: Dictionary = s.mission.get("pack",{})
	for good in pack:
		result[good] += pack[good]
	for good in s.get("salvage",{}).get("goods",{}):result[good]+=s.salvage.goods[good]
	for p in s.people.values()+s.mules:
		for good in p.get("rescued",[]):
			if good in result:result[good]+=1
	for site in s.sites.values():
		for good in site.stock:
			if good in result:result[good] += site.stock[good]
	if s.get("ships") or s.has("stores"):
		for good in result:result[good]+=Harbours.afloat(s,good)
	for person in s.freight.values():
		if person.aboard and person.good in result:
			result[person.good] += 1
	return result

func order() -> Dictionary:
	return paying(Book.ORDERS[s.orders % Book.ORDERS.size()])

func contract() -> Dictionary:
	return paying(Book.CONTRACTS[s.contracts % Book.CONTRACTS.size()])

func paying(trade: Dictionary) -> Dictionary:
	if not relics.has(Landmarks.TRADE):
		return trade
	var enriched := trade.duplicate(true)
	var good:String=trade.bring.keys().front()
	enriched.bring[good]+=1
	return enriched

func menu(b: Dictionary) -> Dictionary:
	return Book.SERVICE[1 if b.get("banquet",false) else 0]

func served() -> Dictionary:
	return Book.SERVICE[1 if s.get("banquet_served",false) else 0]

func order_menu(cell: int, banquet: bool) -> String:
	var b: Dictionary = s.sites.get(cell,{})
	if b.get("kind")!="inn" or not b.ready or b.closing:
		return "Choose a working inn"
	if banquet != b.get("banquet",false):
		if b.progress>0.:Assignments.release(self,b)
		b.banquet = banquet
		b.progress = 0.0
	return ""

func commission(cell: int, index: int, repeat_order: bool) -> String:
	var b: Dictionary = s.sites.get(cell,{})
	if b.get("kind")!="factor" or not b.ready or b.closing:
		return "Choose a working trading house"
	if index < -1 or index>=Book.COMMISSIONS.size():
		return "Choose a merchant order"
	if index!=b.order:
		if b.progress>0.:Assignments.release(self,b)
		b.progress = 0.0
		b.order = index
	b.repeat = repeat_order and index>=0
	return ""

func train_as(cell:int,weapon:String) -> String:
	var b:Dictionary=s.sites.get(cell,{})
	if b.get("kind")!="barracks" or not b.ready or b.closing or weapon not in Book.WEAPONS:
		return "Choose a working drill hall and a weapon"
	# Once the resident leaves home, changing the order only affects
	# the following class. Never swap equipment during a drill.
	if b.progress>0 or b.get("crew",[]).size()==2:
		if b.get("weapon","sword")==weapon:b.erase("next_weapon")
		else:b.next_weapon=weapon
	else:
		b.weapon=weapon
		b.erase("next_weapon")
	return ""

# What a bathhouse or an academy wants depends on the town: on the weather,
# or on what is being studied. Both answer for themselves.
static func ordering(b: Dictionary):
	return (Climate if b.kind==Climate.KIND else Research if b.kind==Research.KIND else null) if b.ready else null

func needs(b: Dictionary) -> Dictionary:
	if b.has("captor"):return {}
	if not b.ready:
		return Book.cost(b)
	if b.kind=="stall":
		return Surplus.needs(b)
	if b.kind=="factor":
		return Book.COMMISSIONS[b.order].cargo if b.order>=0 else {}
	if b.kind == "barracks":
		# Settlers II: gear and an idle helper are the only limits.
		return mixture(b)
	if b.kind in Book.GARRISONS and s.mission:
		for post in Garrison.origins(s.mission):
			if is_same(s.sites[post],b):return Expedition.supplies(s,post)
	if b.kind in Book.GARRISONS:
		var coins:=Garrison.purse(s,b)
		return {"coin":coins} if coins else {}
	if b.kind=="catapult":return {"stone":Catapult.STORE}
	if ordering(b):return {}
	if b.kind == "wharf":
		return order().cargo
	if b.kind == "market":
		return contract().cargo
	if b.kind == "inn":
		return menu(b).cargo if s.feast_until - s.tick < 10 * HZ else {}
	if b.kind == "yard":
		if b.has("skiff_for"):return Rowboats.COST
		if b.has("boat_order"):return BOAT_COST
		if b.has("ships"):return Ships.STEP_COST
		return Book.STAGES[b.stage].needs if on_skylark(b) else BOAT_COST
	if b.kind in Geology.MINES and Geology.spent(s,b):return {}
	if Book.RECIPES.has(b.kind):
		if not Book.RECIPES[b.kind].has("any"):return mixture(b)
		return {} if b.has("spared") else serving(b)
	return {}

# What a batch takes. A good that may stand in for another one goes in when
# the workshop holds more of it (research.gd). Once begun, it stays with that.
func mixture(b:Dictionary) -> Dictionary:
	var usual:Dictionary=Book.outfit(b) if b.kind=="barracks" else Research.recipe(s,b.kind)
	if b.has("spared"):
		usual=usual.duplicate()
		usual.erase(Research.SPARED[b.kind][1])
	for swap in Research.swaps(s,b.kind):
		var other:bool=swap[0] in b.get("instead",[]) if b.progress>0. else b.stock.get(swap[1],0)>b.stock.get(swap[0],0)
		if other and usual.has(swap[0]):usual=swapped(usual,swap)
	return usual

# What was decided for the last batch, and its picture, stay until this one
# begins.
func take_up(cell:int,b:Dictionary) -> void:
	if b.progress>0.:return
	var target:=needs(b)
	var others:=Research.swaps(s,b.kind).filter(func(swap):return target.has(swap[1])).map(func(swap):return swap[0])
	if others:b.instead=others
	else:b.erase("instead")
	if b.kind in Geology.MINES and not Geology.left(s,cell):b.deep=true
	else:b.erase("deep")

static func swapped(goods:Dictionary,swap:Array) -> Dictionary:
	var other:=goods.duplicate()
	other[swap[1]]=other[swap[0]]
	other.erase(swap[0])
	return other

# The shipyard that builds the Skylark: the one that has begun, else the
# first that is not building ships.
func slip() -> int:
	var first:=-1
	var any:=-1
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind!="yard" or b.closing:continue
		if b.stage>0:return cell
		if any<0:any=cell
		if first<0 and not b.has("ships"):first=cell
	return first if first>=0 else any

func on_skylark(b:Dictionary) -> bool:
	if not s.ribbon or s.has("launch_tick") or b.has("ships") or b.closing:return false
	return is_same(s.sites.get(slip()),b)

# The one food the next shift in a mine eats: whatever it holds most of
# (RttR nobUsual::consumeWares).
func serving(b: Dictionary) -> Dictionary:
	var best := ""
	for food in Book.MINER_FOOD:
		if b.stock.get(food,0)>b.stock.get(best,0):best = food
	return {best if best else "bread":1}

# What this site is really waiting for. A mine without any food takes what
# is on its way, then what a store can send, then what the island makes.
func batch(cell: int) -> Dictionary:
	var b: Dictionary = s.sites[cell]
	if ordering(b):return ordering(b).batch(self,cell)
	var target := needs(b)
	for swap in Research.swaps(s,b.kind) if b.ready else []:
		if not target.has(swap[0]) or amount(cell,swap[0]) or incoming(cell,swap[0]):continue
		if incoming(cell,swap[1]) or source_for(cell,swap[0])<0 and source_for(cell,swap[1])>=0:target=swapped(target,swap)
	if not b.ready or not target or not Book.RECIPES.get(b.kind,{}).has("any") or amount(cell,target.keys()[0]):return target
	for test in [func(food):return incoming(cell,food)>0,func(food):return source_for(cell,food)>=0,
		func(food):return s.sites.values().any(func(site):return not site.paused and Book.makes(site.kind,food))]:
		for food in Book.MINER_FOOD:
			if test.call(food):return {food:1}
	return target

func input_count(cell: int, good: String) -> int:
	# Sites with selectable orders can be returning a newly requested good.
	var site: Dictionary = s.sites[cell]
	return available(cell,good) if site.has("beds") or site.kind in ["inn","factor","stall","barracks","wharf","market","yard"] else amount(cell,good)

func missing(cell: int, include_routes := false) -> Dictionary:
	var target := batch(cell)
	var result := {}
	for good in target:
		var left: int = target[good] - input_count(cell, good)
		if include_routes:
			left -= incoming(cell, good)
		if left > 0:
			result[good] = left
	return result

func supplies(cell: int, good: String) -> bool:
	var site: Dictionary = s.sites[cell]
	if G.hub(s,cell):return connected(cell)
	if not Book.makes(site.kind,good):
		return false
	# A staffed workshop pushes its goods out over its flag instead.
	if site.has("crew"):return false
	return site.ready and connected(cell)

# Report physical stock in disjoint categories. A reservation is still on
# the source shelf. It becomes cargo only when a resident collects it.
func stock_report(good: String, preferred := "") -> Dictionary:
	var producers := Book.producers(good)
	if producers.size()>1 and preferred not in producers:
		for kind in producers:
			if of_kind(kind)>=0:
				preferred = kind
				break
	var report := {
		"free":0, "booked":0, "moving":s.mission.get("pack",{}).get(good,0), "held":0,
		# Boats have no recipe: the shipyard builds one when a ferry asks.
		"producers":producers, "producer":preferred if preferred in producers else (producers.front() if producers else ""),
		"workshops":[], "requests":[]
	}
	report.moving+=s.get("salvage",{}).get("goods",{}).get(good,0)
	report.moving+=Harbours.afloat(s,good)
	for p in s.people.values()+s.mules:report.moving+=p.get("rescued",[]).count(good)
	for person in s.freight.values():
		if person.good == good and person.aboard:
			report.moving += 1
	for cell in s.sites:
		var site: Dictionary = s.sites[cell]
		var stock := amount(cell,good)
		if stock > 0:
			var usable := available(cell,good)
			report.booked += stock - usable
			if supplies(cell,good):
				report.free += usable
			else:
				report.held += usable
		if site.closing:
			continue
		if site.kind == report.producer:
			report.workshops.append(cell)
		if not site.paused:
			var target: int = (wanted(cell) if ordering(site) else needs(site)).get(good,0)
			stock = input_count(cell,good)
			if target <= stock:
				continue
			var due := incoming(cell,good)
			if target - stock > due:
				report.requests.append({"cell":cell,"missing":target-stock-due,"incoming":due})
	return report

func can_ship(src:int,dst:int) -> bool:
	if not sections.ferries:return open_trip(src,dst)
	if not connected(src) or not connected(dst):return false
	var path:Array=shipment(src,dst).path
	return not path.is_empty() and not Roadworks.crosses(closing,path)

func source_for(dest: int, good: String) -> int:
	if not Emergency.allows(s,dest,good):return -1
	var nearest := -1
	var best := INF
	for i in s.sites:
		if i == dest or not supplies(i,good) or available(i, good) <= 0 or not can_ship(i,dest):
			continue
		var distance: float = shipment(i,dest).time
		if distance > 0 and distance < best:
			best = distance
			nearest = i
	return nearest

func request(src: int, dst: int, good: String) -> void:
	if src<0 or not connected(src) or not connected(dst):return
	if not can_ship(src,dst):
		return
	var trip:Array=shipment(src,dst).path
	assert(trip.size() >= 3)
	s.freight[s.serial] = {
		"path":trip, "from":src, "to":dst, "cursor":0,
		"good":good, "aboard":false, "runner":-1
	}
	s.serial += 1

func return_spares() -> void:
	# Return prizes and cancelled ingredients as ordinary section traffic.
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if not b.has("beds") and b.kind not in ["inn","factor","stall","barracks","wharf","market","yard"] and not (b.kind in Geology.MINES and Geology.idle(s,cell)):
			continue
		if not b.ready or b.closing or b.has("captor") or b.stock.is_empty() or not connected(cell):
			continue
		var required: Dictionary = wanted(cell) if b.kind=="yard" else needs(b)
		if b.has("skiff_for") and on_skylark(b):
			required=required.duplicate()
			for material in Book.STAGES[b.stage].needs:
				required[material]=required.get(material,0)+Book.STAGES[b.stage].needs[material]
		# With a party on its way a garrison only orders provisions. The
		# coins it has in store stay for its guards.
		if Garrison.committed(s,cell):
			required=required.duplicate()
			required.coin=required.get("coin",0)+Garrison.purse(s,b)
		for good in b.stock:
			var extra: int = available(cell,good) - required.get(good,0)
			for i in range(extra):
				if s.freight.size() >= manifest_limit():
					return
				var hub:=Warehouses.keep(self,cell,good)
				if hub<0:break
				request(cell,hub,good)

func prioritize(good:String) -> void:
	if good not in Book.GOODS:return
	if s.get("priority_good")==good:s.erase("priority_good")
	else:s.priority_good=good
	s.erase("defer_priority")
	for p in s.carriers:p.erase("ordinary_next")

# One early booking, then an ordinary dispatch with no overrides. Look
# first within the site priority classes, in their usual rotation.
func expedite(queues:Array) -> void:
	if not s.has("priority_good"):return
	if s.erase("defer_priority"):return
	var good:String=s.priority_good
	for rank in queues.size():
		var group:Array=queues[rank]
		var first:=group.find(s.turns.get(rank,-1))+1
		for k in group.size():
			var cell:int=group[(first+k)%group.size()]
			var b:Dictionary=s.sites[cell]
			if b.ready and b.kind in Book.HOMES:continue
			var target:int=(wanted(cell) if ordering(b) or Book.RECIPES.get(b.kind,{}).has("any") or Research.swaps(s,b.kind) else needs(b)).get(good,0)
			if target<=0 or target<=input_count(cell,good)+incoming(cell,good):continue
			var source:=source_for(cell,good)
			if source<0:continue
			request(source,cell,good)
			s.turns[rank]=cell
			s.defer_priority=true
			return

# Settlers II: a workshop has room for six of each input, a mine for two of
# each food (RttR BLD_WORK_DESC). A recipe of our own that takes more than
# three at once still keeps two batches.
const SHELF:=6
const LARDER:=2

func wanted(cell:int) -> Dictionary:
	var b:Dictionary=s.sites[cell]
	var target:=needs(b)
	# Boards for the next boats or the next steps of a ship.
	if ordering(b):return ordering(b).wanted(self,cell)
	if b.kind=="yard" and b.ready and not b.has("skiff_for") and not on_skylark(b):return {"board":SHELF}
	if b.ready and b.kind=="barracks" and Research.swaps(s,b.kind):return batch(cell)
	if not b.ready or not Book.RECIPES.has(b.kind) or not target and not b.has("spared"):return target
	if b.kind in Geology.MINES and Geology.left(s,cell)<=Book.RECIPES[b.kind].units:return batch(cell)
	var any:bool=Book.RECIPES[b.kind].has("any")
	var room:={}
	var usual:=Research.recipe(s,b.kind)
	for good in usual:room[good]=LARDER if any else maxi(SHELF,2*usual[good])
	# Two goods that do the same share the room of one.
	for swap in Research.swaps(s,b.kind):
		for good in swap:room[good]=SHELF/2
	return room

# RttR noBuildingSite::calcDistributionPoints: what was ordered first is
# supplied first, unless a later site is much closer to completion. Lower
# goes first.
func standing(cell:int,place:int) -> int:
	var short:=0
	var target:=needs(s.sites[cell])
	for good in target:short+=maxi(0,target[good]-input_count(cell,good)-incoming(cell,good))
	return place*30+short*20

# Unfinished sites in the order they are supplied.
func in_line(cells:Array) -> Array:
	var points:={}
	for i in cells.size():points[cells[i]]=standing(cells[i],i)
	var line:=cells.duplicate()
	line.sort_custom(func(a,b):return points[a]<points[b] if points[a]!=points[b] else cells.find(a)<cells.find(b))
	return line

func dispatch() -> void:
	Emergency.update(self)
	var capacity := manifest_limit()
	if s.freight.size()>=capacity:return
	# If demand regularly fills the last slot, give the next producer
	# a turn after three other bookings. Never displace a booked load.
	if s.freight.size()*2>=capacity and s.serial>=s.get("next_collection",3):
		collect_output(s.freight.size()+1)
		if s.freight.size()>=capacity:return
	ToolOrders.dispatch(self,capacity)
	if s.freight.size() >= capacity:
		return
	# Prioritized, unfinished, then operating sites.
	var stalls:=[]
	var queues := [[], [], []]
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.paused or not connected(cell) or G.hub(s,cell):
			continue
		if b.ready and b.kind=="stall":
			stalls.append(cell)
			continue
		var rank := 0 if b.priority or (s.mission.get("stage")=="packing" and Garrison.committed(s,cell)) else (2 if b.ready else 1)
		queues[rank].append(cell)
	# Round-robin inside each priority class. A congested road can
	# otherwise leave later workshops without a turn for a whole season.
	if not s.has("turns"):
		s.turns = {}
	expedite(queues)
	if s.freight.size()>=capacity:return
	for rank in queues.size():
		var group: Array = queues[rank]
		var settled := Shares.divide(self,group,capacity) if rank==2 else {}
		if s.freight.size()>=capacity:return
		# Sites in the order they were placed, workshops in turn.
		if rank==1:group = in_line(group)
		var first := 0 if rank==1 else group.find(s.turns.get(rank,-1))+1
		for offset in group.size():
			var cell: int = group[(first+offset)%group.size()]
			var b: Dictionary = s.sites[cell]
			var count_orders: int = s.freight.size()
			if b.kind in Book.HOMES and b.ready:
				order_supper(cell,b,capacity)
			else:
				var target := wanted(cell)
				for good in target:
					if settled.has(good) or (rank==2 and good=="coin" and b.has("beds")):continue
					var remaining: int = target[good] - input_count(cell, good) - incoming(cell, good)
					for n in range(remaining):
						var src := source_for(cell, good)
						if src < 0:
							break
						request(src, cell, good)
						if s.freight.size() >= capacity:
							s.turns[rank] = cell
							return
			if s.freight.size()>count_orders:
				s.turns[rank] = cell
			if s.freight.size() >= capacity:
				return
	# Harnesses for waiting road teams are useful now. Ordinary orders
	# (including a merchant who ordered one) still have the first claim.
	if s.made.has("harness") and s.team>s.get("rigged",0)+hall_stock("harness")+incoming(G.home(s),"harness"):
		request(source_for(G.home(s),"harness"),G.home(s),"harness")
		if s.freight.size()>=capacity:
			return
	Garrison.pay(self,capacity)
	if s.freight.size() >= capacity:
		return
	return_spares()
	if s.freight.size() >= capacity:
		return
	# Book an entire sale only after ordinary orders and returns.
	for cell in stalls:
		if s.freight.size()+Surplus.LOT>capacity:
			break
		if open_trip(depot(cell),cell):
			Surplus.book(self,cell,s.sites[cell])
	if s.freight.size()>=capacity:
		return
	collect_output(capacity)

func collect_output(capacity:int) -> void:
	# Producers set their goods down at their own flag (carry_out). Only
	# goods still inside a building without a worker are collected here.
	var cells: Array = s.sites.keys()
	var start := (cells.find(s.get("last_supplier",-1))+1)%cells.size()
	for i in cells.size():
		var cell: int = cells[(i+start)%cells.size()]
		var b: Dictionary = s.sites[cell]
		if not b.ready or not Book.RECIPES.has(b.kind) or not connected(cell) or b.has("crew"):
			continue
		# A warehouse takes every unit left after local orders, including
		# gear and by-products. Only free consignments limit pickup.
		for out in Book.products(b.kind):
			var home := Warehouses.keep(self,cell,out)
			if home<0:continue
			for n in range(available(cell,out)):
				request(cell, home, out)
				s.next_collection=s.serial+3
				if s.freight.size() >= capacity:
					s.last_supplier = cell
					return
	s.erase("last_supplier")

func walk() -> void:
	# Settlers II has one pace; only the relic still rewards a town.
	Relay.walk(self,1.1 if relics.has(Landmarks.MOVEMENT) else 1.0,1.25 if relics.has(Landmarks.FREIGHT) else 1.0)

func work_seconds(site: Dictionary) -> float:
	if not site.ready:
		return Blueprint.seconds(site.kind)
	if site.has("skiff_for"):return Rowboats.SECONDS
	if site.has("boat_order"):return BOAT_SECONDS
	if site.has("ships"):return Ships.STEP_SECONDS
	if site.has("cutting"):
		return Granite.times(site.cutting).back()
	if site.has("hunt"):
		return Hunter.times(site.hunt).back()
	if site.has("tending"):
		return Forester.times(site.tending).back()
	if site.has("harvest"):
		return Woodland.times(site.harvest).back()
	if site.has("farming"):
		return Fields.times(site.farming).back()
	if site.has("fishing"):
		return Fishery.times(site.fishing).back()
	if site.kind == "barracks":
		return Garrison.RECRUIT_SECONDS
	if site.kind=="stall":
		return Surplus.SECONDS
	if site.kind=="factor":
		return 14.0
	if site.kind == "market":
		return 8.0
	if site.kind == "inn":
		return 6.0
	if site.kind == "wharf":
		return 10.0
	if site.kind == "yard":
		return Book.STAGES[site.stage].seconds if on_skylark(site) else BOAT_SECONDS
	if not Book.RECIPES.has(site.kind):return 1.
	return Batches.seconds(site.kind,Batches.long(site)) if not Doorstep.outdoors(site.kind) else float(Book.RECIPES[site.kind].seconds)

# Returns are real stock at the receiving workshop. Ordinary carriers
# collect them below the priority of pending work and construction.
static func receive(b:Dictionary,goods:Dictionary) -> void:
	for good in goods:b.stock[good]=b.stock.get(good,0)+goods[good]

func consume(b: Dictionary, goods: Dictionary) -> void:
	for good in goods:
		b.stock[good] -= goods[good]
		assert(b.stock[good] >= 0)

func near_ground(cell:int,land:String) -> bool:
	for ring in Trails.rings(cell,3):
		for n in ring:
			if s.land.get(n)==land:return true
	return false

func producing(cell: int) -> bool:
	var b: Dictionary = s.sites[cell]
	if not b.ready or b.paused or not Assignments.ready(b) or not Book.RECIPES.has(b.kind) or not connected(cell):
		return false
	if b.kind in Geology.MINES and Geology.idle(s,cell):return false
	if b.kind=="quarry" and Granite.path(self,cell).is_empty():return false
	if Book.SHORE_WORK.has(b.kind) and not Fishery.shore(s,front(cell),Book.SHORE_WORK[b.kind]):return false
	if Book.NEAR_WORK.has(b.kind) and not near_ground(cell,Book.NEAR_WORK[b.kind]):return false
	return not b.has("errand") and rack_full(cell)=="" and missing(cell).is_empty()

# Settlers II: the worker carries each finished good out to the flag and
# waits with it while the flag is full (nofBuildingWorker). The next piece
# starts only once everything made is lying at the flag. This names the
# good that waits for a place there.
func rack_full(cell: int) -> String:
	var b:Dictionary=s.sites[cell]
	if b.has("errand"):return b.errand.good if Doorstep.waiting(b) else ""
	return finished_good(cell)

func finished_good(cell:int) -> String:
	var b:Dictionary=s.sites[cell]
	for good in b.stock:
		if b.stock[good]>0 and output_good(b.kind,good) and unclaimed(cell,good)>0:return good
	return ""

# What lies in a building and no carrier has already come to fetch.
func unclaimed(cell:int,good:String) -> int:
	var n:int=s.sites[cell].stock.get(good,0)
	for q in s.freight.values():
		if q.from==cell and q.good==good and q.runner>=0 and not q.aboard:n-=1
	return n

# Only the people who work there bring a workshop's own goods outside. A
# carrier fetches them from a building without a crew.
func by_hand(q:Dictionary) -> bool:
	if q.aboard or q.cursor!=0:return false
	var b:Dictionary=s.sites.get(q.from,{})
	return b.get("ready",false) and not b.closing and Assignments.ready(b) and output_good(b.kind,q.good)

static func output_good(kind:String,good:String) -> bool:
	if kind=="yard":return good=="boat"
	if good.begins_with("kit/"):return Book.RECIPES.get(kind,{}).has("tool")
	return Book.makes(kind,good)

# A good set down at a flag goes to a building that still needs it: a
# priority site, then construction, then the workshops by their shares.
# Otherwise a warehouse takes it (GamePlayer::findClientForWare).
func client_for(cell:int,good:String,turn:={}) -> int:
	var claims:=[{},{},{}]
	var posts:={}
	if not good.begins_with("kit/"):
		for other in s.sites:
			var b:Dictionary=s.sites[other]
			if other==cell or b.paused or b.closing or G.hub(s,other) or not connected(other):continue
			var want:int=wanted(other).get(good,0)
			if not want or not Emergency.allows(s,other,good):continue
			var held:=input_count(other,good)+incoming(other,good)
			if want<=held or not can_ship(cell,other):continue
			var rank:=0 if b.priority else 1 if not b.ready else 2
			var trip:Dictionary=shipment(cell,other)
			if good=="coin" and rank==2 and b.has("beds"):posts[other]=[held,trip.path.size()-1]
			else:claims[rank][other]=[held,trip.time]
	if claims[0]:return Shares.pick(s,good,claims[0],turn)
	# A trade set to nothing gets no fresh goods, only what lies in a store.
	for other in claims[2].keys():
		if not Shares.weight(s,good,s.sites[other].kind):claims[2].erase(other)
	var building:bool=not claims[1].is_empty()
	var turns:bool=Shares.WEIGHTS.get(good,{}).has(Shares.SITE)
	if turns:building=building and Shares.weight(s,good,Shares.SITE)>0
	if building or claims[2]:
		var next:=Shares.pick(s,good,claims[2],turn,building) if turns or not building else Shares.BUILD
		if next!=Shares.BUILD:return next
		return in_line(s.sites.keys().filter(func(site):return claims[1].has(site)))[0]
	if posts:return Garrison.best(self,posts)
	return Warehouses.keep(self,cell,good)

# A staffed workshop has no door carrier: whoever made the goods takes
# them out one by one. True while that keeps the work waiting.
func carry_out(cell:int) -> bool:
	var b:Dictionary=s.sites[cell]
	if not b.ready or b.closing or not Assignments.ready(b):return false
	if not b.has("errand") and b.crew.any(func(id):return s.people[id].has("return_step")):return false
	return Doorstep.advance(self,cell)

# Whether this good could be set down at the flag now.
func way_out(cell:int,good:String) -> bool:
	return not outgoing(cell,good).is_empty()

# The delivery this good leaves for, new or already promised, if the flag
# has room for it.
func outgoing(cell:int,good:String) -> Dictionary:
	var flag:=front(cell)
	if not connected(cell) or not s.markers.has(flag):return {}
	var stores:=Relay.FlagStore.new(s)
	# Goods already promised to a delivery leave the same way.
	for key in s.freight:
		var q:Dictionary=s.freight[key]
		if q.from!=cell or q.good!=good or q.aboard or q.runner>=0 or q.cursor!=0 or q.path.size()<3 or q.path[1]!=flag:continue
		return {"key":key} if stores.open(s,flag,key,cell) else {}
	if available(cell,good)<=0 or stores.count(flag)+stores.leaving(flag,cell)>=Relay.FlagStore.CAPACITY:return {}
	var turn:={}
	var dst:=client_for(cell,good,turn)
	if dst<0:return {}
	var trip:Array=shipment(cell,dst).path
	if trip.size()<3 or trip[1]!=flag:return {}
	# Keep the last place free where it would close a ring of full
	# flags (FlagStore.open); the worker waits with the good instead.
	var order:={"path":trip, "from":cell, "to":dst, "cursor":0,
		"good":good, "aboard":true, "runner":-1}
	s.freight[s.serial]=order
	var room:bool=stores.open(s,flag,s.serial,cell)
	s.freight.erase(s.serial)
	return {"order":order,"turn":turn} if room else {}

# Set the good down at the flag. Returns its delivery, or -1 without room.
func set_out(cell:int,good:String) -> int:
	var next:=outgoing(cell,good)
	if next.is_empty():return -1
	var key:int=next.get("key",s.serial)
	if next.has("order"):
		s.freight[key]=next.order
		s.serial+=1
		Shares.settle(s,next.turn)
	var q:Dictionary=s.freight[key]
	s.sites[cell].stock[good]-=1
	q.cursor=1
	q.aboard=true
	Relay.FlagStore.put_down(s,q)
	return key

# How long a dish helps the workshops, in seconds.
func feast(dish:Dictionary) -> int:
	return dish.seconds*(Artifacts.LASTING if Artifacts.has(s,Artifacts.GLASS) else 1)

func deposit(b: Dictionary, goods: Dictionary) -> void:
	for good in goods:
		b.stock[good] = b.stock.get(good,0)+goods[good]
		s.made[good] = s.made.get(good,0)+goods[good]
	b.output += goods.get(Book.RECIPES[b.kind].out,0)

func rate(kind: String) -> float:
	var bonus := Communities.bonus(s.culture,kind)
	for id in relics:
		if id >= Landmarks.CULTURE:
			bonus = maxf(bonus,Communities.bonus(id-Landmarks.CULTURE,kind))
	# One landmark is enough, whoever has built it.
	if patrons.has(kind) and patrons[kind].any(func(cell):
		var b:Dictionary=s.sites[cell]
		return b.ready and not b.paused and not b.closing and connected(cell)):bonus*=1.25
	return bonus * (1.0+served().boost*.01 if s.feast_until > s.tick else 1.0)

# How fast a building gets on: the craft of its people, the feast, the
# weather. The pictures use the same figure between two ticks.
func pace(cell: int) -> float:
	var b: Dictionary = s.sites[cell]
	if not b.ready and Blueprint.grading(b) and Artifacts.has(s,Artifacts.GROMA):return Artifacts.HASTE*Climate.comfort(self,cell)
	if not b.ready and not Blueprint.grading(b) and Research.has(s,"crane"):return Research.CRANE*Climate.comfort(self,cell)
	return (rate(b.kind) if b.ready and (Book.RECIPES.has(b.kind) or b.kind=="forester") else 1.0)*Climate.comfort(self,cell,b.kind if b.ready else "")

func work(cell: int) -> void:
	var b: Dictionary = s.sites[cell]
	if b.paused or b.closing or (not connected(cell) and not b.has("beds")):
		return
	if b.ready and b.kind in Book.HOMES:
		feed(cell,b)
		return
	if b.ready and b.kind in Book.GARRISONS:
		if not b.has("captor"):Garrison.promote(self,cell,b)
		return
	if not Assignments.ready(b):
		return
	var ease:=Climate.comfort(self,cell,b.kind if b.ready else "")
	if not b.ready:
		if Blueprint.grading(b):
			var before:float=b.progress
			ease=pace(cell)
			b.progress = minf(Blueprint.grade(b.kind),snappedf(b.progress+STEP*ease,STEP*minf(ease,1.)))
			# A levelled point changes plot sizes and walking times around it.
			if Relief.level(s,cell,b.facing,before,b.progress):
				paths.clear()
				refresh_land()
			return
		if not missing(cell).is_empty():
			return
		b.progress += STEP*pace(cell)
		if b.progress + 0.0001 >= work_seconds(b):
			if b.kind==Harbours.KIND:Harbours.opened(self,cell)
			Assignments.release(self,b)
			consume(b, Book.cost(b))
			b.ready = true
			b.progress = 0.0
			Residents.settle(s,cell)
			if b.kind in Warehouses.KINDS:Warehouses.register(s)
			if b.kind==Harbours.KIND:reindex()
			# Only what opens a new part of the country is worth a letter.
			if b.kind in Warehouses.KINDS or b.kind in Book.CIVIC or b.kind=="light":
				notice("Town",cell,"The %s is finished."%(Book.NAMES[b.kind] if b.kind in Book.CIVIC else Book.NAMES[b.kind].to_lower()),"done" if b.kind!="light" else "")
			# Replace the scaffold entrance with this elevation’s actual
			# sill in the street, stone pavers and outdoor walks.
			revision += 1
		return
	if b.has("errand") or b.crew.any(func(id):return s.people[id].has("return_step")):return
	if b.kind=="catapult":
		Catapult.work(self,cell,b)
		return
	if b.kind==Climate.KIND:
		Climate.stoke(self,cell,b)
		return
	if b.kind==Research.KIND:
		Research.work(self,cell,b)
		return
	if b.kind=="hunter":
		Hunter.work(self,cell,b)
		return
	if b.kind=="forester":
		Forester.work(self,cell,b)
		return
	if b.kind=="farm":
		Fields.work(self,cell,b)
		return
	if b.kind=="pier":
		Fishery.work(self,cell,b)
		return
	if b.kind == "barracks":
		if not missing(cell).is_empty():
			return
		take_up(cell,b)
		b.progress += STEP*ease
		if b.progress + 0.0001 >= work_seconds(b):
			consume(b,needs(b))
			b.progress = 0.0
			b.output += 1
			var hub:=Warehouses.lodge(self,cell,Warehouses.SOLDIER)
			# Whoever built the drill hall trains soldiers of their own kind there.
			var guard:=Garrison.recruit(s,hub,route(cell,hub),b.get("origin",-1))
			guard.arm=b.get("weapon","sword")
			Residents.watch(s,guard,b.crew.back())
			Assignments.end_class(self,b)
			if b.has("next_weapon"):
				b.weapon=b.next_weapon
				b.erase("next_weapon")
		return
	if b.kind == "yard":
		if not Fishery.shore(s,front(cell),Book.SHORE_WORK.yard):
			return
		if b.has("skiff_for"):
			if missing(cell).is_empty() and connected(b.skiff_for) and route(cell,b.skiff_for):Rowboats.work(self,cell)
			return
		# A ferry waiting for a boat comes before the Skylark's next stage.
		if b.has("ships"):
			Ships.work(self,cell)
			return
		# As in Settlers II a shipyard goes on building boats.
		if not b.has("boat_order") and (s.get("boats_wanted",false) or not on_skylark(b)) and b.has("crew"):
			s.erase("boats_wanted")
			b.boat_order=b.progress
			b.progress=0.
		if b.has("boat_order"):
			if not missing(cell).is_empty():return
			b.progress+=STEP*ease
			if b.progress+.0001>=BOAT_SECONDS:
				consume(b,BOAT_COST)
				b.progress=b.boat_order
				b.erase("boat_order")
				b.stock.boat=b.stock.get("boat",0)+1
				carry_out(cell)
			return
		if not missing(cell).is_empty():
			return
		b.progress += STEP*ease
		if b.progress + 0.0001 >= work_seconds(b):
			consume(b, needs(b))
			b.progress = 0.0
			b.stage += 1
			if b.stage == Book.STAGES.size():
				s.launch_tick = s.tick
				receive(b,Book.LAUNCH_CARGO)
				notice("Town",cell,"The Skylark has set sail. She leaves %s behind."%Book.label(Book.LAUNCH_CARGO),"launch")
		return
	if b.kind == "inn":
		if s.feast_until > s.tick or not missing(cell).is_empty():
			return
		b.progress += STEP*ease
		if b.progress + 0.0001 >= work_seconds(b):
			var service := menu(b)
			consume(b,service.cargo)
			b.progress = 0.0
			s.banquet_served = b.get("banquet",false)
			if s.banquet_served:
				s.banquets = s.get("banquets",0)+1
			s.feast_until = s.tick + feast(service)*HZ
			b.output += 1
		return
	if b.kind=="stall":
		Surplus.work(self,cell,b)
		return
	if b.kind=="factor":
		if b.order<0 or not missing(cell).is_empty():
			return
		b.progress += STEP*ease
		if b.progress+.0001 >= work_seconds(b):
			var paid := paying(Book.COMMISSIONS[b.order])
			consume(b,paid.cargo)
			b.progress = 0.0
			b.output += 1
			receive(b,paid.bring)
			if not s.has("commissions"):
				s.commissions = {}
			s.commissions[b.order] = s.commissions.get(b.order,0)+1
			if not b.repeat:
				b.order = -1
		return
	if b.kind == "market":
		if missing(cell).is_empty():
			b.progress += STEP*ease
			if b.progress + 0.0001 >= work_seconds(b):
				var paid := contract()
				consume(b,paid.cargo)
				b.progress = 0.0
				b.output += 1
				receive(b,paid.bring)
				s.contracts += 1
		return
	if b.kind == "wharf":
		if missing(cell).is_empty():
			b.progress += STEP*ease
			if b.progress + 0.0001 >= work_seconds(b):
				var paid := order()
				consume(b, paid.cargo)
				b.progress = 0.0
				receive(b,paid.bring)
				s.last_sailing = s.tick
				s.orders += 1
		return
	if not Book.RECIPES.has(b.kind):
		return
	var recipe: Dictionary = Book.RECIPES[b.kind]
	if not producing(cell):
		return
	if b.kind=="quarry" and not Granite.begin(self,cell):return
	if b.kind == "lodge" and not b.has("harvest"):
		if s.tick % 5 != 1 or not Woodland.begin(s,cell):
			return
	if recipe.has("tool") and not b.has("making"):
		ToolOrders.start(s,cell)
		if not b.has("making"):return
	take_up(cell,b)
	b.progress += STEP * pace(cell)
	var made:int=b.get("turned",0)
	if b.progress + 0.0001 >= work_seconds(b):
		consume(b, needs(b))
		Research.alternate(s,b)
		if b.kind in Geology.MINES and not b.has("deep"):Geology.extract(self,cell)
		b.erase("turned")
		if b.has("making"):
			b.stock[Trades.Equipment.cargo(b.making)]=1
			b.output+=1
			b.erase("making")
			Annals.count(s,"tools")
		else:
			deposit(b,Research.yields(s,b,Artifacts.struck(s,Batches.goods(b.kind,made))))
		if b.has("light_hull"):b.light_hull=true
		if b.kind == "lodge":
			Woodland.finish(self,b)
		elif b.kind=="quarry":
			Granite.release(self,b,true)
		b.progress = 0.0
		if Doorstep.outdoors(b.kind):Doorstep.arrive(self,cell)
		else:Doorstep.leave(s,cell,finished_good(cell),true)
	elif made<Batches.pieces(b.kind)-1 and b.progress+.0001>=work_seconds(b)*Batches.mark(b.kind,made):
		# One piece of the batch is finished and goes out first.
		b.turned=made+1
		deposit(b,Batches.goods(b.kind,made))
		Doorstep.leave(s,cell,finished_good(cell),true)
		Residents.next_batch(s,b)

func advance() -> void:
	s.tick += 1
	Climate.advance(self)
	if s.has("research"):
		Research.advance(self)
		if Research.has(s,"reserve"):Wildlife.tend(self)
		if Research.has(s,"season"):Fishery.refill(self)
		if Research.has(s,"coppice"):Forester.coppice(self)
	if s.has("burns"):Fire.advance(self)
	if not s.has("home"):
		Woodland.grow(s)
		Fields.advance(self)
		Wildlife.advance(s)
		if s.has("strays"):Downfall.disperse(s)
	if s.has("graves"):Clash.clear(s)
	Residents.advance(self)
	if s.has("patrols"):Patrol.advance(self)
	PackTrains.advance(self)
	if s.tick%5==1:
		var pool:=Hiring.new(s)
		if s.has("salvage"):Siege.hire(self,pool)
		Expedition.offer_scout(self,pool)
		for flag in s.get("patrols",{}):Patrol.offer(self,pool,flag)
		Assignments.hire(self,pool)
		Posts.staff(self)
	walk()
	Roadworks.finish(self)
	for cell in s.sites:
		var b: Dictionary=s.sites[cell]
		if b.has("crew") and b.paused:
			if b.ready and b.kind=="barracks":Assignments.end_class(self,b)
			elif not b.ready and not b.has("sea"):Assignments.release(self,b)
		# The last step onto the scaffold takes this tick. Turning the
		# winch starts on the next one, including after a paused job.
		if not b.ready and b.has("crew") and b.crew.any(func(id):return s.people[id].since==s.tick):
			continue
		var before: float=b.progress
		var was_ready:bool=b.ready
		if b.ready and (b.has("errand") or Book.RECIPES.has(b.kind) or b.kind=="yard"):carry_out(cell)
		work(cell)
		if was_ready and s.tick%HZ==0:Reports.sample(self,cell,b,b.progress!=before)
		# A stocked bench keeps its crew and equipment across batches.
		if b.ready and b.kind!="barracks" and b.has("crew") and before>0 and b.progress==0:
			if not Assignments.needed(self,cell,b):Assignments.release(self,b,true)
			else:Residents.next_batch(s,b)
	Garrison.advance(self)
	Expedition.advance(self)
	Allies.advance(self)
	Catapult.advance(self)
	Counterattack.advance(self)
	if s.tick % 5 == 0:
		dispatch()
	Warehouses.advance(self)
	Harbours.advance(self)
	if s.tick % HZ == 0:
		for cell in s.traffic:
			s.traffic[cell] *= 0.96
	if s.tick % (HZ * 10) == 0:
		s.history.append(total_stock())
		if s.history.size() > 36:
			s.history.pop_front()
	Annals.advance(self)
