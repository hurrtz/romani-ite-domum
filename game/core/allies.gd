extends RefCounted

# A village that has joined, by treaty or by battle, belongs to the town:
# it flies the town's flag, holds the land around it and keeps to its own
# trade. Its people carry what they make to a flag before their gate, as
# every other producer does. A road to that flag is all it needs. A village
# won in battle also sends somebody to the watch now and then.
const Atlas=preload("landmarks.gd")
const Lots=preload("building_sites.gd")
const Way=preload("approach.gd")
const Relay=preload("relay.gd")
const G=Way.G
const HZ:=10

# In the order of the peoples: Vela, Banta, Skeld, Linhai, Dunbarra.
const GOODS:=[["iron"],["coin","leather"],["fish","board"],["cloth","grain"],["stone","ale"]]
# The trade of whoever brings a good out.
const MAKERS:={"iron":"foundry","coin":"mint","leather":"tanner","fish":"pier","board":"saw",
	"cloth":"loom","grain":"farm","stone":"quarry","ale":"brew"}
# It claims as much land as a barracks.
const REACH:=8
# One good every 45 seconds: a third of what a workshop of ours makes.
const PACE:=45*HZ
# One recruit in two days, three from each village at most.
const LEVY:=300*HZ
const LEVIES:=3
# How often it looks for room for its flag, or for a buyer.
const LOOK:=5

enum Leg { OUT, BACK, HOME }
const SET:=3

static func people(e:Dictionary) -> int:
	return e.id-Atlas.CULTURE

static func ours(s:Dictionary,e:Dictionary) -> bool:
	return e.id>=Atlas.CULTURE and e.resolved>=0 and not s.sites[e.get("hall",G.HOME)].get("ruined",false)

static func villages(s:Dictionary) -> Array:
	return s.landmarks.keys().filter(func(cell):return ours(s,s.landmarks[cell]))

static func next_good(e:Dictionary) -> String:
	var goods:Array=GOODS[people(e)]
	return goods[e.get("sent",0)%goods.size()]

# What its people brought out last: they walk back empty-handed.
static func last_good(e:Dictionary) -> String:
	var goods:Array=GOODS[people(e)]
	return goods[posmod(e.get("sent",1)-1,goods.size())]

static func linked(town,cell:int) -> bool:
	var e:Dictionary=town.s.landmarks[cell]
	return e.has("facing") and town.linked.has(cell+e.facing) and town.s.markers.has(cell+e.facing)

# A flag that already stands at the gate serves the village too. Otherwise
# its people raise one, and clear a tree for it if they must.
static func raise_flag(town,cell:int) -> bool:
	var s:Dictionary=town.s
	var e:Dictionary=s.landmarks[cell]
	var free:=0
	var wooded:=0
	for step in town.Entrances.PREFERENCE:
		var n:int=cell+step
		if not s.land.has(n) or not Lots.approach(s,cell,n) or not Lots.flag_ground(s,n) or not Lots.spacing(s,n):continue
		if s.sites.has(n) or s.landmarks.has(n):continue
		if s.markers.has(n) and s.land[n]=="":
			e.facing=step
			return true
		if s.roads.has(n) or town.footprints.has(n) or town.entrances.has(n) or town.border.has(n) or not town.territory.has(n):continue
		if s.land[n]=="" and not free:free=step
		elif s.land[n]=="tree" and not s.regrowth.has(n) and not wooded:wooded=step
	var step:=free if free else wooded
	if not step:return false
	var flag:=cell+step
	if s.land[flag]=="tree":
		for path in town.field_trips().values():
			if path.has(flag):return false
		s.land[flag]=""
		town.Wildlife.forget(s,flag)
	e.facing=step
	s.roads[flag]=true
	s.markers[flag]=true
	town.reindex()
	if not town.linked.has(flag):town.notice("Council",cell,"%s raised a flag  ·  Lay a road to it for %s"%[Atlas.NAMES[e.id],wares(e)])
	return true

static func advance(town) -> void:
	var s:Dictionary=town.s
	for cell in s.landmarks:
		var e:Dictionary=s.landmarks[cell]
		if e.has("errand"):walk(town,cell,e)
		elif ours(s,e):work(town,cell,e)

static func work(town,cell:int,e:Dictionary) -> void:
	var look:bool=town.s.tick%LOOK==0
	if not e.has("facing"):
		if look:raise_flag(town,cell)
		return
	if not linked(town,cell):return
	levy(town,cell,e)
	if e.get("craft",0)<PACE:
		e.craft=e.get("craft",0)+1
		return
	if look and not outgoing(town,cell,next_good(e),{}).is_empty():
		e.errand={"leg":Leg.OUT,"good":next_good(e),"step":0,"span":ticks(cell,e),"lay":0}

# The delivery the next good leaves for, or nothing while the flag is full
# or nobody takes it.
static func outgoing(town,cell:int,good:String,turn:Dictionary) -> Dictionary:
	var s:Dictionary=town.s
	if not linked(town,cell):return {}
	var flag:int=cell+s.landmarks[cell].facing
	var stores:=Relay.FlagStore.new(s)
	if stores.count(flag)+stores.leaving(flag,cell)>=Relay.FlagStore.CAPACITY:return {}
	var to:int=town.client_for(flag,good,turn)
	if to<0:return {}
	var trip:Array=town.shipment(flag,to).path
	if trip.size()<2:return {}
	var order:={"path":[cell]+trip,"from":cell,"to":to,"cursor":0,"good":good,"aboard":true,"runner":-1}
	s.freight[s.serial]=order
	var room:bool=stores.open(s,flag,s.serial,cell)
	s.freight.erase(s.serial)
	return order if room else {}

static func walk(town,cell:int,e:Dictionary) -> void:
	var s:Dictionary=town.s
	var job:Dictionary=e.errand
	match job.leg:
		Leg.OUT:
			if job.step<job.span:
				job.step+=1
				return
			var turn:={}
			var order:=outgoing(town,cell,job.good,turn) if ours(s,e) else {}
			if order.is_empty():
				job.leg=Leg.BACK
				return
			job.order=s.serial
			s.freight[s.serial]=order
			s.serial+=1
			town.Shares.settle(s,turn)
			order.cursor=1
			Relay.FlagStore.put_down(s,order)
			s.made[job.good]=s.made.get(job.good,0)+1
			e.sent=e.get("sent",0)+1
			e.craft=0
			job.leg=Leg.HOME
			job.good=""
			job.lay=SET
		_:
			if job.lay:
				job.lay-=1
				if not job.lay:job.erase("order")
				return
			job.step-=1
			if job.step<=0:e.erase("errand")

static func levy(town,cell:int,e:Dictionary) -> void:
	if e.choice!="battle" or e.get("recruits",0)>=LEVIES:return
	e.levy=mini(LEVY,e.get("levy",0)+1)
	if e.levy<LEVY or town.s.tick%LOOK:return
	var s:Dictionary=town.s
	var flag:int=cell+e.facing
	var hub:int=town.Warehouses.lodge(town,flag,town.Warehouses.SOLDIER)
	var road:Array=town.route(flag,hub)
	if road.size()<2:return
	e.levy=0
	e.recruits=e.get("recruits",0)+1
	town.Garrison.recruit(s,hub,[cell]+road,people(e))
	var guard:Dictionary=s.guards.back()
	guard.levy=e.recruits
	town.notice("Watch",cell,"%s from %s joins your watch"%[town.Garrison.full_name(s,guard),Atlas.NAMES[e.id]],"recruit")

# From the door of the main house through the yard, past the well, and
# round the other houses to the flag.
const YARD:=[Vector2(9,1),Vector2(9,26)]
static func door(e:Dictionary) -> Vector2:
	var doors:Array=Way.Measurements.DOORS.get(Way.key(people(e),"outpost"),[])
	return Vector2(doors[0].x,doors[0].y) if doors else Vector2(0,14)

static func route(cell:int,e:Dictionary,turn:=0) -> PackedVector2Array:
	var home:=G.pos(cell,turn)
	var way:=G.pos(G.HOME+e.facing,turn)
	var last:=way-way.normalized()*Way.SHORT
	var path:=PackedVector2Array([home+door(e),home+YARD[0],home+YARD[1]])
	# The other houses stand to the left and right of the yard.
	Way.around(path,home,0,Way.side_of(last))
	if absf(last.y)<1.:path.append(home+Vector2(38*signf(last.x),24))
	path.append(home+last)
	return path

static func ticks(cell:int,e:Dictionary) -> int:
	return maxi(1,ceili(Way.span(route(cell,e))/Way.DISTANCE_PER_TICK))

# The walk between two ticks, in the form Doorstep.motion gives it.
static func motion(cell:int,e:Dictionary,alpha:float,turn:=0) -> Dictionary:
	var job:Dictionary=e.errand
	var path:=route(cell,e,turn)
	var out:bool=job.leg==Leg.OUT
	var at:float=maxf(0.,job.step-1.+alpha) if out else (float(job.span) if job.lay else minf(job.span,job.step+1.-alpha))
	var heading:=1. if out or job.lay else -1.
	var u:float=at/job.span
	var toward:=(Way.along(path,minf(1.,u+.03))-Way.along(path,maxf(0.,u-.03)))*heading
	return {"pos":Way.along(path,u),"toward":toward,"path":path,"walk":u,"down":(SET-job.lay+alpha)/SET if job.lay else 0.,
		"heading":heading,"walking":at>0. and at<job.span,"good":job.good,"order":job.get("order",-1),
		"door":Way.span(path)*u,"visible":u>0.,
		# In the yard they walk in front of the main house.
		"yard":Way.span(path)*u<Way.span(path.slice(0,3))+4.}

static func wares(e:Dictionary) -> String:
	return " and ".join(GOODS[people(e)].map(func(good):return Atlas.Watch.Book.GOODS[good].to_lower()))

static func status(town,cell:int) -> String:
	var e:Dictionary=town.s.landmarks[cell]
	var goods:=wares(e)
	if not ours(town.s,e):return "Its people wait until your Hall stands again"
	if not e.has("facing"):return "Clear the ground beside it for a flag"
	if not linked(town,cell):return "Lay a road to its flag to receive "+goods
	if e.get("craft",0)>=PACE and not e.has("errand"):return "Waiting for room at the flag"
	return "Brings %s to its flag"%goods

static func valid(s:Dictionary) -> bool:
	for cell in s.landmarks:
		var e:Dictionary=s.landmarks[cell]
		var joined:bool=e.id>=Atlas.CULTURE and e.resolved>=0
		for field in ["craft","sent","levy","recruits"]:
			if not e.has(field):continue
			if not joined or not e[field] is int or e[field]<0:return false
		if e.get("craft",0)>PACE or e.get("levy",0)>LEVY or e.get("recruits",0)>LEVIES or e.get("sent",0)>s.tick:return false
		if (e.has("levy") or e.has("recruits")) and e.choice!="battle":return false
		if not e.has("facing"):
			if e.has("errand") or e.has("craft"):return false
			continue
		if not joined or not e.facing is int or e.facing not in G.STEPS:return false
		var flag:int=cell+e.facing
		if s.land.get(flag)!="" or G.occupied(s,flag) or s.landmarks.has(flag):return false
		if s.roads.has(flag) and not s.markers.has(flag):return false
		if e.has("errand") and not valid_errand(s,cell,e):return false
	for g in s.guards:
		if g.has("levy") and (not g.levy is int or g.levy<1 or g.levy>LEVIES or g.get("origin",s.culture)==s.culture):return false
	return true

static func valid_errand(s:Dictionary,cell:int,e:Dictionary) -> bool:
	var job=e.errand
	if not job is Dictionary or not job.has_all(["leg","good","step","span","lay"]) or job.size()!=5+int(job.has("order")):return false
	for field in ["leg","step","span","lay"]:
		if not job[field] is int:return false
	if job.leg not in Leg.values() or job.span!=ticks(cell,e) or job.step<0 or job.step>job.span or job.lay<0 or job.lay>SET:return false
	if job.has("order")!=(job.lay>0) or (job.has("order") and (not job.order is int or job.order<0 or job.order>=s.serial)):return false
	if job.leg==Leg.HOME:return is_same(job.good,"") and (not job.lay or job.step==job.span)
	return not job.lay and job.good is String and job.good in GOODS[people(e)]
