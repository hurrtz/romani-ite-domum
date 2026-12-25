extends RefCounted

# Settlers II: the Hall, a landing and every storehouse are warehouses with
# the same rules (RttR buildings/nobBaseWarehouse.cpp; a storehouse adds
# nothing of its own, buildings/nobStorehouse.cpp). Each takes in every good
# and person and gives them out again. Three settings per good and trade:
# Stop refuses new arrivals, Send clears the stock, Collect fetches from the
# other warehouses.
const G=preload("grid.gd")
const Book=preload("catalog.gd")
const Trades=preload("trades.gd")
const Residents=preload("residents.gd")
const Withdrawal=preload("withdrawal.gd")
const STOP:=1
const SEND:=2
const COLLECT:=4
# One piece leaves every 25 game frames and one is ordered every 80
# (empty_INTERVAL and STORE_INTERVAL, nobBaseWarehouse.cpp:41-43).
const SEND_TICKS:=4
const COLLECT_TICKS:=13
# Tools are kept in one chest for the whole town and have no setting.
const JOB:="job/"
const HELPER:=JOB
const SOLDIER:=JOB+Trades.WATCH
# Donkeys are a good on the shelf and an animal in the stable. One setting
# rules both.
const DONKEY:="mule"
# A harbour is a storehouse with ships (nobHarborBuilding.cpp).
const KINDS:=["store","harbour"]

# What people of this trade are called in the settings.
static func key_of(p:Dictionary) -> String:
	if Residents.is_mule(p):return DONKEY
	return SOLDIER if p.trade in [Trades.WATCH,Trades.BOW] else JOB+p.trade

static func known(key:String) -> bool:
	if Book.GOODS.has(key):return true
	if not key.begins_with(JOB):return false
	return key in [HELPER,SOLDIER] or (Trades.KIT.has(key.trim_prefix(JOB)) and key!=JOB+Trades.BOW)

static func title(key:String) -> String:
	if not key.begins_with(JOB):return Book.GOODS[key]
	match key:
		HELPER:return "Helper"
		SOLDIER:return "Soldier"
	return key.trim_prefix(JOB)

static func rule(s:Dictionary,cell:int,key:String) -> int:
	return s.sites[cell].get("rules",{}).get(key,0)

# The finished storehouses, in the order of their sites.
static func stores(s:Dictionary) -> Array:
	var result:=[]
	for cell in s.sites:
		var b:Dictionary=s.sites[cell]
		if b.kind in KINDS and b.ready and not b.closing:result.append(cell)
	return result

static func register(s:Dictionary) -> void:
	var found:=stores(s)
	if found:s.stores=found
	else:s.erase("stores")

# Collect stands alone, Stop and Send may be combined
# (gameTypes/InventorySetting.h:41-52).
static func toggled(state:int,setting:int) -> int:
	state^=setting
	return state&COLLECT if setting==COLLECT else state&~COLLECT

static func toggle(town,cell:int,key:String,setting:int) -> String:
	if not G.hub(town.s,cell):return "Choose a Hall or a finished storehouse"
	if not known(key) or setting not in [STOP,SEND,COLLECT]:return "Choose a good or a trade"
	put(town.s.sites[cell],key,toggled(rule(town.s,cell,key),setting))
	return ""

# Every good or every trade at once: on everywhere unless it already is
# (ingameWindows/iwBaseWarehouse.cpp:148-207).
static func toggle_all(town,cell:int,keys:Array,setting:int) -> String:
	if not G.hub(town.s,cell):return "Choose a Hall or a finished storehouse"
	if setting not in [STOP,SEND,COLLECT]:return "Choose a setting"
	var every:=keys.all(func(key):return rule(town.s,cell,key)&setting)
	for key in keys:
		if bool(rule(town.s,cell,key)&setting)==every:put(town.s.sites[cell],key,toggled(rule(town.s,cell,key),setting))
	return ""

static func put(b:Dictionary,key:String,state:int) -> void:
	if not b.has("rules"):b.rules={}
	if state:b.rules[key]=state
	else:b.rules.erase(key)
	if b.rules.is_empty():b.erase("rules")

static func valid(b:Dictionary) -> bool:
	if not b.has("rules"):return true
	if (b.kind!="hall" and b.kind not in KINDS) or not b.get("ready",false) or not b.rules is Dictionary or b.rules.is_empty():return false
	for key in b.rules:
		if not key is String or not known(key) or not b.rules[key] is int or b.rules[key] not in [STOP,SEND,STOP|SEND,COLLECT]:return false
	return true

# The nearest warehouse that passes the test. The one somebody already
# stands in comes first. Goods may cross on a ferry, people walk.
static func nearest(town,cell:int,test:Callable,goods:=false) -> int:
	var best:=INF
	var choice:=-1
	for hub in G.hubs(town.s):
		if not test.call(hub):continue
		if hub==cell:return hub
		var trip:Dictionary=town.shipment(cell,hub) if goods else town.journey(cell,hub)
		if trip.time<best:
			best=trip.time
			choice=hub
	return choice

static func reachable(town,cell:int,hub:int) -> bool:
	return hub==cell or not town.journey(cell,hub).path.is_empty()

# Where a good without a buyer goes: to a warehouse that collects it, else
# to one that takes it and does not send it on, else to any that takes it
# (GamePlayer::findWarehouseForWare). -1 while nobody takes it.
static func keep(town,cell:int,good:String) -> int:
	var s:Dictionary=town.s
	var open:=G.hubs(s).filter(func(hub):return hub==cell or town.can_ship(cell,hub))
	for test in [
		func(hub):return hub in open and rule(s,hub,good)&COLLECT,
		func(hub):return hub in open and not rule(s,hub,good)&(STOP|SEND),
		func(hub):return hub in open and not rule(s,hub,good)&STOP]:
		var hub:=nearest(town,cell,test,true)
		if hub>=0:return hub
	return -1

# Settlers II sends whoever goes home to the nearest warehouse that takes
# the trade. If all refuse, the nearest one takes them all the same.
static func lodge(town,cell:int,key:String) -> int:
	var s:Dictionary=town.s
	var hub:=nearest(town,cell,func(at):return not rule(s,at,key)&STOP and reachable(town,cell,at))
	return hub if hub>=0 else town.depot(cell)

static func advance(town) -> void:
	var s:Dictionary=town.s
	for cell in G.hubs(s):
		var b:Dictionary=s.sites[cell]
		if not b.has("rules") or not town.connected(cell):continue
		if posmod(s.tick+cell,SEND_TICKS)==0:send_out(town,cell,b)
		if posmod(s.tick+cell,COLLECT_TICKS)==0:collect(town,cell,b)

# People and animals of this kind who are at home here.
static func at_home(s:Dictionary,cell:int,key:String) -> Array:
	if key==DONKEY:return s.mules.filter(func(p):return p.home==cell and p.phase=="idle")
	if key==SOLDIER:return s.guards.filter(func(g):return g.station==cell and g.path.is_empty() and not g.has("sea") and not g.has("away"))
	if not key.begins_with(JOB):return []
	var trade:=key.trim_prefix(JOB)
	var found:=[]
	for id in s.sites[cell].get("family",[]):
		var p:Dictionary=s.people[id]
		if p.phase=="idle" and p.trade==trade:found.append(p)
	return found

# Everybody at home here by trade, counted in one go.
static func tally(s:Dictionary,cell:int) -> Dictionary:
	var result:={SOLDIER:at_home(s,cell,SOLDIER).size()}
	for id in s.sites[cell].get("family",[]):
		var p:Dictionary=s.people[id]
		if p.phase=="idle":result[JOB+p.trade]=result.get(JOB+p.trade,0)+1
	return result

# How many of a good or a trade are here, for the settings.
static func count(town,cell:int,key:String) -> int:
	return (0 if key.begins_with(JOB) else town.amount(cell,key))+at_home(town.s,cell,key).size()

# One good or person at random every interval, as in handleSendoutEvent.
static func send_out(town,cell:int,b:Dictionary) -> void:
	var s:Dictionary=town.s
	var choices:=[]
	var inside:=0
	for q in s.freight.values():
		if q.from==cell and not q.aboard:inside+=1
	var room:bool=town.Relay.FlagStore.new(s).count(town.front(cell))+inside<town.Relay.FlagStore.CAPACITY and s.freight.size()<town.manifest_limit()
	for key in b.rules:
		if not b.rules[key]&SEND:continue
		if room and not key.begins_with(JOB) and town.available(cell,key)>0:choices.append([key,false])
		if at_home(s,cell,key):choices.append([key,true])
	if choices.is_empty():return
	var pick:Array=choices[posmod(hash([s.seed,s.tick,cell]),choices.size())]
	var key:String=pick[0]
	if not pick[1]:
		var turn:={}
		var goal:int=town.client_for(cell,key,turn)
		if goal>=0 and goal!=cell:
			town.Shares.settle(s,turn)
			town.request(cell,goal,key)
		return
	var hub:=nearest(town,cell,func(at):return at!=cell and not rule(s,at,key)&(STOP|SEND) and reachable(town,cell,at))
	# Settlers II would let them wander off. Here they wait inside.
	if hub>=0:move(town,at_home(s,cell,key).front(),cell,hub)

# One good from the nearest warehouse that has it and does not collect it
# itself; people only when no good was ordered (handleCollectEvent).
static func collect(town,cell:int,b:Dictionary) -> void:
	var s:Dictionary=town.s
	if s.freight.size()<town.manifest_limit():
		for good in Book.GOODS:
			if not b.rules.get(good,0)&COLLECT:continue
			var from:=nearest(town,cell,func(hub):return hub!=cell and not rule(s,hub,good)&COLLECT and town.available(hub,good)>0 and town.can_ship(hub,cell),true)
			if from<0:continue
			town.request(from,cell,good)
			return
	for key in b.rules:
		if not b.rules[key]&COLLECT:continue
		var from:=nearest(town,cell,func(hub):return hub!=cell and not rule(s,hub,key)&COLLECT and not at_home(s,hub,key).is_empty() and reachable(town,cell,hub))
		if from<0:continue
		move(town,at_home(s,from,key).front(),from,cell)
		return

# Somebody at home in one warehouse walks over to another and lives there.
static func move(town,p:Dictionary,from:int,to:int) -> void:
	var s:Dictionary=town.s
	var road:Array=town.route(from,to)
	if road.size()<3:return
	if p.has("station"):
		p.station=to
		p.path=road
		p.position=0.
		return
	if Residents.is_mule(p):p.home=to
	else:
		Residents.move_in(s,p,to)
		pack_up(p)
	p.site=from
	Residents.leave(s,p,"back",road)
	Withdrawal.remember(p,town.sections.owner)

static func pack_up(p:Dictionary) -> void:
	p.duty="move"
	p.role=p.trade
	p.seat=0

# A storehouse is coming down. Goods on their way turn off to another
# warehouse, whoever lives here leaves for the next one and everybody else
# who belongs here finds a new home.
static func vacate(town,cell:int) -> void:
	var s:Dictionary=town.s
	s.sites[cell].erase("rules")
	s.sites[cell].erase("next_helper")
	for key in s.freight.keys():
		var q:Dictionary=s.freight[key]
		if q.to!=cell or q.runner>=0:continue
		if not q.aboard:s.freight.erase(key)
		elif q.has("slot"):q.reroute=true
	for p in s.people.values()+s.mules:
		if p.phase=="collect" and p.get("pickup",-1)==cell:Residents.equip(town,p)
		if p.home!=cell and p.get("return_hall",-1)!=cell:continue
		var hub:=lodge(town,p.site if s.sites.has(p.site) or s.roads.has(p.site) else cell,key_of(p))
		if p.phase=="idle":
			move(town,p,cell,hub)
			if p.phase=="idle":
				# Cut off as well: they look for a way across the land.
				if not Residents.is_mule(p):pack_up(p)
				p.site=town.front(cell)
				Withdrawal.send_home(town,p,[[p.site],0.])
		elif p.phase=="back" and p.path.back()==cell:
			p.erase("return_hall")
			Withdrawal.send_home(town,p,[p.path,p.position])
		if p.home!=cell:continue
		if Residents.is_mule(p):p.home=hub
		elif not p.has("perish"):Residents.move_in(s,p,hub)
	for g in s.guards:
		if g.station!=cell:continue
		if g.has("sea"):g.station=G.home(s)
		else:shelter(town,g,cell)

# A soldier whose building is gone, or who was on the way to it, walks on
# to the nearest warehouse that takes soldiers.
static func shelter(town,g:Dictionary,cell:int) -> void:
	var i:=ceili(g.position)
	var walked:Array=g.path.slice(0,i+1) if g.path else [cell]
	# Called back on the last step: turn round before the door.
	if g.path and walked.back()==cell:
		walked=[cell]
		g.position=i-g.position
	var hub:=lodge(town,walked.back(),SOLDIER)
	var road:Array=town.route(walked.back(),hub)
	if not road:
		road=Withdrawal.route(town,walked.back(),hub)
		g.footpath=true
	g.erase("stand")
	g.erase("arrived")
	g.station=hub
	g.path=walked+road.slice(1)
