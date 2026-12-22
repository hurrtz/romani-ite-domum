extends RefCounted

# A finished good goes to the building's own flag in the hands of the
# person who made it (RttR figures/nofBuildingWorker.cpp:107-175). With
# room at the flag they walk out, set it down and go back in. With none
# they keep it, wait inside and try again. People who work out on the
# land come back to the flag first (figures/nofFarmhand.cpp:232-250).
# One good at a time, at the pace of the street.
const Way=preload("approach.gd")
const Places=preload("workplaces.gd")
const Batches=preload("batches.gd")
const Trails=preload("trails.gd")
const G=Way.G

enum Leg { OUT, BACK, HOME }
# Ticks to bend down and let go, as a carrier does at a flag.
const SET:=3
# The seat that ends the batch with the good in hand. Else the first.
const PORTER:={"mill":1,"oil":1,"dyer":1,"printer":1,"glassworks":1,"smeltery":1,"quartermaster":1}

static func seat(kind:String) -> int:
	return PORTER.get(kind,0)

static func outdoors(kind:String) -> bool:
	return Trails.REST_GF.has(kind)

# Someone whose place of work is inside or away comes out of the door.
static func from_door(s:Dictionary,kind:String) -> bool:
	return outdoors(kind) or kind=="yard" or Places.hidden(kind,s.culture)

# Where the porter stands at the bench: with the finished good at the
# end of the work, else where the next piece begins.
static func post(s:Dictionary,cell:int,end:bool,turn:=0) -> Vector2:
	var b:Dictionary=s.sites[cell]
	var kind:String=b.kind
	if from_door(s,kind):return Way.entry(s,cell,turn)
	var phase:float=Batches.DONE[kind] if end else Batches.opening(kind,b.get("turned",0))
	return Places.stand(kind,Places.job(kind,seat(kind)),seat(kind),s,cell,phase,turn)

# From the bench round the house to the flag.
static func route(s:Dictionary,cell:int,end:bool,turn:=0) -> PackedVector2Array:
	var home:=G.pos(cell,turn)
	var side:=G.side(s.sites[cell].facing,turn)
	var from:=post(s,cell,end,turn)
	var path:=PackedVector2Array([home+from])
	if not from_door(s,s.sites[cell].kind):
		path=Way.through(home,side,Way.landing(s,cell,turn),from)
		path.reverse()
		# A bench on the flag's own side needs no detour by the gate.
		if path.size()==2:path.remove_at(1)
	path.append(home+Way.flagside(s,cell,turn))
	return path

static func ticks(s:Dictionary,cell:int,end:bool) -> int:
	return maxi(1,ceili(Way.span(route(s,cell,end))/Way.DISTANCE_PER_TICK))

static func leave(s:Dictionary,cell:int,good:String,end:bool) -> void:
	s.sites[cell].errand={"leg":Leg.OUT,"good":good,"step":0,"span":ticks(s,cell,end),"end":end,"lay":0}

# A shift on the land ends beside the flag, with or without a good.
static func arrive(town,cell:int) -> void:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	leave(s,cell,town.finished_good(cell),false)
	b.errand.step=b.errand.span
	if b.errand.good:deliver(town,cell)
	else:
		b.errand.leg=Leg.HOME
		b.errand.step-=1

static func deliver(town,cell:int) -> void:
	var b:Dictionary=town.s.sites[cell]
	var e:Dictionary=b.errand
	var order:int=town.set_out(cell,e.good)
	if order<0:
		e.leg=Leg.BACK
		return
	# A catch or a harvest of several goods goes down together.
	if outdoors(b.kind):
		while town.finished_good(cell) and town.set_out(cell,town.finished_good(cell))>=0:pass
	e.leg=Leg.HOME
	e.good=""
	e.order=order
	e.lay=SET
	e.end=town.finished_good(cell)!=""
	e.span=ticks(town.s,cell,e.end)
	e.step=e.span

# One tick. Returns true while the worker is away from the work.
static func advance(town,cell:int) -> bool:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	if not b.has("errand"):
		var good:String=town.finished_good(cell)
		if not good:return false
		leave(s,cell,good,false)
	var e:Dictionary=b.errand
	match e.leg:
		Leg.OUT:
			if not e.step and town.unclaimed(cell,e.good)<=0:
				# Somebody else has come for it in the meantime.
				b.erase("errand")
				if outdoors(b.kind):Trails.rest(s,b)
				return false
			if e.step==e.span:deliver(town,cell)
			elif e.step>0 or town.way_out(cell,e.good):
				e.step+=1
				e.erase("wait")
			else:e.wait=true
		Leg.BACK:
			e.step=maxi(0,e.step-1)
			if not e.step:e.leg=Leg.OUT
		Leg.HOME:
			if e.lay:
				e.lay-=1
				if e.lay:return true
				e.erase("order")
			if e.step:
				e.step-=1
				return true
			var next:String=town.finished_good(cell)
			b.erase("errand")
			if next:
				leave(s,cell,next,e.end)
				return true
			if outdoors(b.kind):Trails.rest(s,b)
			return false
	return true

static func waiting(b:Dictionary) -> bool:
	return b.has("errand") and b.errand.has("wait")

# Is this the member of the crew who is out with a good, or on the way
# back from the flag?
static func away(b:Dictionary,p:Dictionary) -> bool:
	return b.has("errand") and p.phase=="ready" and p.duty=="shop" and p.seat==seat(b.kind)

# Called away in the middle of the walk: how far along it they were. The
# way home starts at that very point.
static func stopped(b:Dictionary) -> Dictionary:
	return {"end":b.errand.end,"at":float(b.errand.step)/b.errand.span}

static func rest_of_way(s:Dictionary,p:Dictionary,turn:=0) -> PackedVector2Array:
	var path:=route(s,p.site,p.stride.end,turn)
	path.reverse()
	var left:=Way.first(path,1.-p.stride.at)
	return left if left.size()>1 else PackedVector2Array([path[0],path[0]])

static func called_away(s:Dictionary,p:Dictionary) -> bool:
	var d=p.stride
	if not d is Dictionary or d.size()!=2 or not d.get("end") is bool or not d.get("at") is float:return false
	if not (d.at>=0. and d.at<=1.) or p.duty!="shop" or p.phase!="back" or p.has("work_at") or p.has("outing"):return false
	return s.sites.has(p.site) and s.sites[p.site].kind==p.kind and p.path.front()==p.site and p.position<Way.JOIN

static func label(b:Dictionary) -> String:
	if waiting(b):return "Waiting for room at the flag"
	if b.errand.leg==Leg.BACK:return "No room at the flag"
	if b.errand.good:return "Taking %s to the flag"%Batches.Book.quantity(b.errand.good,1)
	return "Setting it down at the flag" if b.errand.lay else "Walking back from the flag"

# The walk between two ticks. `down` runs from 0 to 1 while the good
# leaves the hands for its place at the flag.
static func motion(s:Dictionary,cell:int,alpha:float,turn:=0) -> Dictionary:
	var b:Dictionary=s.sites[cell]
	var e:Dictionary=b.errand
	var path:=route(s,cell,e.end,turn)
	var at:float=e.step
	var heading:=1.
	match e.leg:
		Leg.OUT:at=maxf(0.,e.step-1.+alpha) if not e.has("wait") else 0.
		_:
			heading=-1.
			at=minf(e.span,e.step+1.-alpha) if not e.lay else float(e.span)
	var u:float=at/e.span
	var down:float=(SET-e.lay+alpha)/SET if e.lay else 0.
	if e.lay:heading=1.
	var toward:=(Way.along(path,minf(1.,u+.03))-Way.along(path,maxf(0.,u-.03)))*heading
	return {"pos":Way.along(path,u),"toward":toward,"path":path,"walk":u,"down":down,"heading":heading,
		"walking":at>0. and at<e.span,"good":e.good,"order":e.get("order",-1),
		"door":Way.span(path)*u if from_door(s,b.kind) else INF}

static func valid(s:Dictionary,cell:int) -> bool:
	var b:Dictionary=s.sites[cell]
	var count:int=Batches.pieces(b.kind)
	if b.has("turned"):
		if not b.turned is int or b.turned<1 or b.turned>=count or not b.ready or b.closing:return false
		if b.progress<=0.:return false
	if not b.has("errand"):return true
	var e=b.errand
	if not e is Dictionary or not e.has_all(["leg","good","step","span","end","lay"]):return false
	if not b.ready or b.closing or not b.has("crew") or b.facing not in G.STEPS:return false
	if e.size()!=6+int(e.has("wait"))+int(e.has("order")):return false
	if not e.leg is int or e.leg not in Leg.values() or not e.good is String or not e.end is bool:return false
	if not e.step is int or not e.span is int or not e.lay is int:return false
	if e.span!=ticks(s,cell,e.end) or e.step<0 or e.step>e.span or e.lay<0 or e.lay>SET:return false
	if e.has("wait") and (not is_same(e.wait,true) or e.leg!=Leg.OUT or e.step):return false
	if e.has("order")!=(e.lay>0) or e.has("order") and not e.order is int:return false
	if e.leg==Leg.HOME:return e.good=="" and (not e.lay or e.step==e.span)
	return not e.lay and b.stock.get(e.good,0)>0
