extends RefCounted

const Challenge=preload("challenge.gd")
const Transport=preload("transport.gd")
const Village=preload("../core/village.gd")
const G=Village.G
const Book=Village.Book
const Trades=Village.Trades
const Residents=Village.Residents
const Assignments=Village.Assignments
const Relay=Village.Relay
const Posts=Village.Posts

# Validate the stored journey before any component tries to sample it.
# A displaced person may have an explicit list of missing links on a
# return walk. No outward leg or freight route gets that allowance.
static func route(s: Dictionary, graph, p: Dictionary) -> bool:
	if not p.get("path") is Array or not p.get("position") is float or not is_finite(p.position):
		return false
	if not p.get("since") is int or p.since<0 or not p.get("site") is int:
		return false
	if p.has("reversing") and (p.phase!="back" or p.reversing not in ["fetch","out","post"]): return false
	var animal: bool=Residents.is_mule(p)
	var boat:bool=p.get("duty")=="flag" and p.has("hall_hand")
	if p.has("row_to"):
		if not boat or p.phase!="back" or not p.row_to is int or p.row_to<2 or p.row_to>=p.path.size():return false
		if not s.land.has(p.path[0]) or not s.land.has(p.path[p.row_to]):return false
	if p.has("pace") and (not p.pace is float or not is_finite(p.pace) or p.pace<=0.):return false
	if p.has("pickup") and (not p.pickup is int or p.pickup==G.home(s) or not G.hub(s,p.pickup) or p.phase not in ["fetch","collect"]):return false
	if p.has("return_hall"):
		if animal or p.phase!="back" or p.get("tool","")=="" or p.get("role")!=p.get("trade"):return false
		if p.get("duty") not in ["build","shop","field","recovery"] or not p.return_hall is int or not G.hub(s,p.return_hall):return false
	if p.since>s.tick:
		if animal or p.position!=0:return false
		if p.phase=="back":
			if p.since-s.tick>Residents.PICKUP or p.get("tool","") or p.path.size()<2 or not p.path[0] is int or not Village.Garrison.warehouse(s,p.path[0]):return false
		elif p.phase not in ["fetch","out"] or p.since-s.tick>2*s.next_person:return false
	if not Residents.Withdrawal.valid(p,graph.owner):return false
	if p.has("perish") and p.phase!="back":return false
	if p.has("rescued"):
		if p.phase!="back" or not (animal or p.has("hall_hand")) or not p.rescued is Array:return false
		if p.rescued.is_empty() or p.rescued.size()>(2 if animal else 1):return false
		for good in p.rescued:
			if not good is String or not (good in Book.GOODS or (good.begins_with("kit/") and good.trim_prefix("kit/") in Trades.LABELS)):return false
	var moving: bool=p.phase in ["out","fetch","back","post"]
	if not moving:
		return p.path.is_empty() and p.position==0.0
	if p.path.size()<2 or p.position<0.0 or p.position>=p.path.size()-1:
		return false
	match p.phase:
		"fetch":
			if p.path.front()!=p.home or p.path.back()!=p.get("pickup",G.home(s)): return false
		"back":
			# A wanderer who found no road ends his last walk and dies.
			if p.has("perish"):
				if not is_same(p.perish,true) or animal or p.has("return_hall"):return false
			elif p.path.back()!=p.get("return_hall",p.home): return false
		"out":
			if (p.path.front()!=p.home and not Village.Garrison.warehouse(s,p.path.front())) or p.path.back()!=p.site: return false
		"post":
			if p.path.back()!=p.site: return false
	for i in p.path.size():
		var n=p.path[i]
		if not n is int:return false
		if i>0 and i<=p.get("row_to",0):
			if i<p.row_to and not Village.Sea.wet(s,n):return false
			if not Village.Sea.edge(s,p.path[i-1],n):return false
		elif not s.land.has(n) and not (boat and p.phase=="post" and Village.Sea.channel(s,n)):return false
		if i==0: continue
		if i<p.path.size()-1 and s.sites.has(n) and s.sites[G.home(s)].has("facing"):return false
		var prev: int=p.path[i-1]
		if not G.adjacent(prev,n):return false
		if not p.has("detour") and not graph.owner.has(G.edge(prev,n)) and (p.phase!="back" or s.sites[G.home(s)].has("facing")): return false
	return true

static func resident(s: Dictionary, graph, id: int, p, claims: Dictionary) -> bool:
	if not p is Dictionary or not p.get("id") is int or p.id!=id:
		return false
	if not p.get("home") is int or not s.sites.has(p.home) or Residents.is_mule(p):
		return false
	if not p.get("phase") is String or not p.get("role") is String or not p.get("seat") is int:
		return false
	if not p.get("trade") is String or not p.get("tool") is String or not p.get("duty") is String:
		return false
	if p.has("hall_hand") and (not p.hall_hand is bool or not p.hall_hand or not G.hub(s,p.home) or p.duty!="flag" or p.trade or p.seat!=0):
		return false
	if p.has("trips") or p.has("last_trip"):
		if not p.get("trips") is int or p.trips<=0 or p.trips>s.tick or not Transport.receipt(s,p.get("last_trip")):
			return false
	if p.trade=="":
		if p.tool!="": return false
	elif Trades.KIT.get(p.trade)!=p.tool:
		return false
	if not route(s,graph,p): return false
	if p.has("level_at"):
		if p.duty!="build" or p.seat!=0 or p.get("kind") not in Trades.Plans.PLANS:return false
		if not p.level_at is float or not is_finite(p.level_at) or p.level_at<=0. or p.level_at>=Trades.Plans.grade(p.kind):return false
	if p.has("work_at") and (p.duty!="shop" or not p.work_at is float or not is_finite(p.work_at) or p.work_at<=0. or p.work_at>1.):
		return false
	if p.has("outing") and not Residents.Field.valid(s,p):return false
	if p.has("stride") and not Residents.Doorstep.called_away(s,p):return false
	if p.has("last_lane") and (p.duty!="flag" or not p.last_lane is int or p.last_lane<0 or p.last_lane>=s.badges):
		return false
	if p.has("rank") and (p.duty!="flag" or not p.rank is int or p.rank<0 or p.rank>2):
		return false
	# The road just left: on the way home, or on the way over to the
	# road one was lent to, with the place one stood in beside it.
	if p.has("road") and (p.duty!="flag" or p.phase!=("post" if p.has("stood") else "back") or not p.road is int or p.road<0 or p.road>=s.badges):
		return false
	if p.has("stood") and (not p.has("road") or p.path.is_empty() or not p.stood is int or p.stood<0 or p.stood>2):
		return false
	# Where a road's carrier stands between two loads at a flag.
	if p.has("turn"):
		var note=p.turn
		if p.duty!="flag" or not note is Dictionary or note.size()!=3 or not note.has_all(["flag","place","lift"]):return false
		# The flag may have been pulled up since: then nobody stands there.
		if not note.flag is int or note.flag<0 or not note.lift is bool:return false
		if not note.place is int or note.place<(0 if note.lift else -1) or note.place>=Relay.FlagStore.PLACES:return false
	if p.has("return_step") and p.duty!="shop":return false
	if p.phase=="idle":
		return p.duty=="" and p.role=="" and p.site==-1 and p.seat==-1
	if p.seat<0:return false
	if not s.land.has(p.site) and not (p.has("hall_hand") and Village.Sea.channel(s,p.site)):return false
	# On the way from one warehouse to the next.
	if p.duty=="move":return p.phase=="back" and p.role==p.trade and p.seat==0
	if p.phase=="watch":
		return p.duty=="watch" and p.role==p.trade and p.trade in [Trades.WATCH,Trades.BOW] and p.site==G.home(s)
	if p.duty=="flag":
		return p.role==Trades.CARRIER and p.seat<3 and p.phase in ["out","ready","carry","post","back"]
	if p.duty=="voyage":
		if p.phase in ["fetch","collect"]:
			if p.trade!="" or p.role not in Trades.KIT:return false
			claims[Trades.KIT[p.role]]-=1
			return claims[Trades.KIT[p.role]]>=0
		return p.phase in ["out","ready","back"] and (p.role in Trades.HELPERS or p.trade==p.role or (p.phase=="back" and p.trade==""))
	if p.duty in ["field","recovery"]:
		if p.duty=="recovery" and p.role!="Scout":return false
		if p.role not in ["Scout","Geologist","Surveyor"] or p.seat!=0 or p.get("kind")!=("hunter" if p.role=="Scout" else "quarry"):return false
	elif p.duty not in ["shop","build"] or not Trades.Plans.PLANS.has(p.get("kind")):
		return false
	var jobs:=Assignments.jobs({"kind":p.kind,"ready":p.duty=="shop"})
	var earlier:bool=p.duty=="shop" and p.kind=="barracks" and p.seat==1 and p.role==Trades.WATCH
	if not earlier and p.duty not in ["field","recovery"] and (p.seat>=jobs.size() or p.role!=jobs[p.seat]): return false
	if p.has("return_step"):
		if p.phase not in ["back","ready"] or p.duty!="shop" or p.has("work_at") or not s.sites.has(p.site):return false
		if p.kind not in Residents.Places.YARDS or p.kind=="barracks" or s.sites[p.site].kind!=p.kind:return false
		if not p.return_step is int or p.return_step<0 or p.return_step>=Residents.Places.reset_ticks(s,p):return false
	if p.phase in ["fetch","collect"]:
		if p.trade!="" or p.role not in Trades.KIT: return false
		var kit: String=Trades.KIT[p.role]
		claims[kit]-=1
		return claims[kit]>=0
	if p.phase not in ["out","ready","back"]: return false
	if p.role==Trades.TRAINEE:return p.trade=="" and p.duty=="shop" and p.kind=="barracks"
	# A cancelled apprentice walks home before collecting any tool.
	return p.role in Trades.HELPERS or p.trade==p.role or (p.phase=="back" and p.trade=="")

# A workshop crew belongs to one address. A road crew may stand at
# any plot of its own road: beside the middle or at either flag.
static func roster(s: Dictionary, address, team: Array, duty: String, assigned: Dictionary) -> int:
	var bits:=0
	var seats:={}
	for i in team.size():
		var id=team[i]
		if not id is int or assigned.has(id) or not s.people.has(id): return -1
		var p: Dictionary=s.people[id]
		var elsewhere: bool=p.site not in address if address is Array else p.site!=address
		if p.phase in ["idle","watch","back"] or seats.has(p.seat) or p.duty!=duty or elsewhere:
			return -1
		seats[p.seat]=true
		if duty!="flag" and (p.seat!=i or p.kind!=s.sites[address].kind): return -1
		if p.phase=="ready": bits|=1<<i
		assigned[id]=true
	return bits

static func households(s: Dictionary, assigned: Dictionary) -> bool:
	var seen:={}
	for cell in s.sites:
		var b: Dictionary=s.sites[cell]
		for key in ["weapon","next_weapon"]:
			if b.has(key) and (b.kind!="barracks" or not b.ready or b[key] not in Book.WEAPONS):return false
		if b.has("hiring") or b.has("builders"): return false
		if b.has("founding") and (not is_same(b.founding,true) or not b.ready or (b.kind not in Book.RESIDENTS and (cell!=G.home(s) or b.kind!="hall"))):return false
		var beds:=Residents.capacity(s,b)
		if (beds>0 or b.has("family")) and b.ready:
			if not b.get("family") is Array or b.kind not in ["hall","store","harbour"]:return false
			for id in b.family:
				if not id is int or seen.has(id) or not s.people.has(id) or s.people[id].home!=cell: return false
				seen[id]=true
		elif b.has("family"): return false
		if not b.get("vacancy","") is String: return false
		if b.has("lacking") and (not b.has("vacancy") or b.lacking not in Trades.LABELS): return false
		if not b.has("crew"):
			if b.has("present"): return false
			continue
		if b.closing or not b.crew is Array or b.crew.is_empty() or not b.get("present") is int or b.present<0:
			return false
		var jobs:=Assignments.jobs(b)
		if b.crew.size()!=jobs.size() and (b.crew.size()!=1 or (b.ready and b.kind!="barracks")):return false
		if roster(s,cell,b.crew,"shop" if b.ready else "build",assigned)!=b.present: return false
	for id in s.people:
		if not seen.has(id):return false
	return not seen.is_empty()

# Every stretch carries its own crew. Only a road between two flags
# takes a number from the player. A doorstep stays automatic.
static func crews(s: Dictionary, assigned: Dictionary,legacy:=false) -> bool:
	if s.has("posts"): return false
	for b in s.carriers:
		if not b.get("crew") is Array or b.crew.size()>3:return false
		if b.has("former_team") and (not is_same(b.former_team,true) or (b.crew.size()<2 and (not b.get("staff") is Array or b.staff.size()<2))):return false
		if not legacy and (not b.get("need") is int or b.need>1 or (b.crew.size()>1 and not b.has("former_team"))):return false
		if not b.get("quota") is int or b.quota< -1 or b.quota>3: return false
		if b.quota>=0 and not Posts.road(s,b): return false
		if not b.get("need") is int or b.need<0 or b.need>3: return false
		if not b.get("last") is int or b.last<0 or b.last>s.tick or not b.get("finishing",false) is bool: return false
		if roster(s,b.line,b.crew,"flag",assigned)<0: return false
	return true

static func guards(s: Dictionary, assigned: Dictionary) -> bool:
	for g in s.guards:
		if g.has("dead"):continue
		# A volunteer of an allied village is nobody of this town. Recruits of
		# a captured drill hall are.
		if g.get("origin",s.culture)!=s.culture and not g.has("resident"):continue
		var id=g.get("resident")
		if not id is int or not s.people.has(id) or assigned.has(id): return false
		if s.people[id].phase!="watch" or s.people[id].seat!=g.id: return false
		if (s.people[id].trade==Trades.BOW)!=(g.get("arm","sword")=="longbow"):return false
		assigned[id]=true
	return true

static func animals(s: Dictionary, graph) -> bool:
	if not s.get("mules") is Array or s.mules.size()!=s.team: return false
	var tack:=0
	for i in s.mules.size():
		var a=s.mules[i]
		if not a is Dictionary or not a.get("id") is int or a.id!=i or not a.get("tack") is bool: return false
		if not a.get("home") is int or not G.hub(s,a.home) or a.get("phase") not in ["idle","back","out","post","ready","carry"]: return false
		if not route(s,graph,a): return false
		if a.has("road") and (a.phase!="back" or not a.road is int or a.road<0 or a.road>=s.badges): return false
		if a.phase=="idle":
			if a.site!=-1: return false
		elif a.phase!="back" and not s.roads.has(a.site): return false
		if a.tack: tack+=1
	return tack==s.get("rigged",0)

static func teams(s: Dictionary,legacy:=false) -> bool:
	var carrying:={}
	var posted:={}
	for lane in s.carriers:
		if not lane.get("spares",[]) is Array or not lane.get("train",[]) is Array:return false
		if lane.has("spares") and (not lane.has("pack") or lane.spares.size() not in [1,2] or not Posts.road(s,lane)):return false
		if lane.has("train"):
			if not lane.has("staff") or not lane.mule or lane.train.size() not in [1,2]:return false
			for i in lane.train.size():
				if lane.train[i] not in lane.get("spares",[]) or lane.train.find(lane.train[i])!=i:return false
		if lane.mule and not lane.has("pack"):return false
		for n in Relay.PackTrains.assigned(lane):
			if not n is int or n<0 or n>=s.team or posted.has(n):return false
			posted[n]=true
			var a:Dictionary=s.mules[n]
			if a.phase in ["idle","back"]:return false
			if n==lane.pack:
				if lane.mule and a.phase=="out":return false
				if not lane.mule and a.phase=="ready" and not lane.has("staff"):return false
				if lane.get("harness",false)!=(lane.mule and a.tack):return false
			var working:bool=lane.has("staff") and n in Relay.PackTrains.travelling(lane)
			if (a.phase=="carry")!=working:return false
			if working and a.site!=lane.get("post"):return false
			if not lane.has("staff") and not lane.line.has(a.site):return false
		if (lane.job>=0)!=lane.has("called"): return false
		if not lane.has("staff"):
			if lane.has("post") or lane.job>=0 or lane.wait: return false
			continue
		if not lane.staff is Array or not lane.get("post") is int or not Relay.FlagStore.track(lane).has(lane.post): return false
		var required:=1
		var shared:bool=not lane.mule and (legacy or lane.has("former_team")) and lane.staff.size()>1
		if shared and lane.job>=0:required=Relay.PREVIOUS_HANDS.get(s.freight[lane.job].good,1)
		if lane.job<0:
			if not lane.has("receipt") or lane.receipt.mule!=lane.mule: return false
			if lane.receipt.loads.size()>Relay.baskets(s,lane):return false
			var delay:=Relay.RELEASE_TICKS+Relay.unloading_gap(lane.receipt)
			if lane.wait<1 or lane.wait>delay or s.tick-lane.receipt.tick!=delay-lane.wait: return false
			if shared: required=Relay.PREVIOUS_HANDS.get(lane.receipt.loads[0].good,1)
		elif lane.wait>required+1+Relay.loading_gap(s,lane) or (not lane.loaded and lane.wait): return false
		if required!=lane.staff.size() and not (lane.mule and lane.staff.is_empty()): return false
		for id in lane.staff:
			if not id is int or not s.people.has(id) or carrying.has(id): return false
			var member: Dictionary=s.people[id]
			if member.phase!="carry" or member.site!=lane.post or member.get("last_lane")!=lane.badge: return false
			carrying[id]=true
	for p in s.people.values():
		if (p.phase=="carry")!=carrying.has(p.id): return false
	for animal in s.mules:
		if (animal.phase not in ["idle","back"])!=posted.has(animal.id): return false
	return Relay.FlagStore.new(s).valid(s)

static func scout(s:Dictionary,assigned:Dictionary) -> bool:
	var m=s.get("mission",{})
	if not m is Dictionary:return false
	if not m.has("scout"):return true
	if not m.scout is int or m.get("choice")!="search":return false
	if m.scout==-1:return m.get("stage")=="packing"
	if not s.people.has(m.scout) or assigned.has(m.scout):return false
	var p:Dictionary=s.people[m.scout]
	if p.duty!="recovery" or p.site!=m.get("post"):return false
	if m.get("stage")=="delivery":
		return p.phase=="back" and p.has("return_hall") and p.return_hall==m.get("hall") and p.path.front()==p.site and p.path.back()==m.hall
	if m.get("stage")=="packing":
		if p.phase not in ["fetch","collect","out","ready"]:return false
	elif p.phase!="ready":return false
	assigned[m.scout]=true
	return true

static func valid(s: Dictionary,legacy:=false) -> bool:
	if not s.get("people") is Dictionary or not s.get("equipment") is Dictionary: return false
	if not s.get("next_person") is int or s.next_person<0 or s.has("returning"): return false
	if s.equipment.size()!=Trades.LABELS.size(): return false
	if s.has("tool_orders"):
		var orders=s.tool_orders
		if not orders is Array or orders.is_empty() or orders.size()>Trades.LABELS.size():return false
		for kit in orders:
			if not kit is String or not Trades.LABELS.has(kit) or orders.count(kit)>1:return false
	for kit in Trades.LABELS:
		if not s.equipment.get(kit) is int or s.equipment[kit]<0: return false
	for field in ["shift","cuts"]:
		if not s.get(field,{}) is Dictionary: return false
	for rank in s.get("shift",{}):
		if not rank is int or rank<0 or rank>3 or not s.shift[rank] is int or not s.land.has(s.shift[rank]): return false
	if s.has("cuts"):
		if s.cuts.is_empty(): return false
		for cell in s.cuts:
			if not cell is int or not s.roads.has(cell) or not is_same(s.cuts[cell],true): return false
	if s.sites[G.home(s)].has("facing"):
		for b in s.sites.values():
			for task in ["harvest","hunt","tending"]:
				if b.has(task) and b[task].trail.slice(1).any(func(n):return s.sites.has(n)):return false
	var graph:=Village.Sections.new(s)
	var claims: Dictionary=s.equipment.duplicate()
	for id in s.people:
		if not id is int or id<0 or id>=s.next_person or not resident(s,graph,id,s.people[id],claims): return false
		var p:Dictionary=s.people[id]
		# Settlers II: a trained worker keeps the tool while living in a Hall.
		if not legacy and p.tool and p.phase not in ["idle","back"] and (p.duty=="flag" or p.role in Trades.HELPERS):return false
	var assigned:={}
	if not households(s,assigned) or not crews(s,assigned,legacy) or not guards(s,assigned): return false
	if not Village.Harbours.valid(s,assigned) or not Village.Patrol.valid(s,assigned) or not Village.Geology.valid(s) or not scout(s,assigned) or not Challenge.scout(s,assigned):return false
	for person in s.people.values():
		if assigned.has(person.id)!=(person.phase not in ["idle","back"]): return false
	return animals(s,graph) and teams(s,legacy)
