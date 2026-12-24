extends RefCounted

const Party=preload("expedition.gd")
const Watch=Party.Watch
const Atlas=Party.Atlas
const G=Party.G
const Book=Party.Book
const Skirmish=Party.Skirmish
const Clash=Party.Clash

# A village that was attacked strikes back at a garrison within its reach.
# As in Settlers II its soldier fights whoever is inside, one after the
# other, and takes the building only once nobody is left (RttR
# figures/nofAttacker.cpp). A post that was never manned is left alone.
# One soldier at a time, a private like all of a village's defenders, and
# this pause between two marches are our own. The last one stays at home.
const LULL:=1000
# From the last spot of the fight to the door.
const ENTER:=9

static func hostile(s:Dictionary,camp:int) -> bool:
	var place:Dictionary=s.landmarks.get(camp,{})
	if not place or place.id<Atlas.CULTURE or place.found<0 or place.resolved>=0:return false
	var m:Dictionary=s.mission
	return place.attempts>0 or place.get("besieged",false) or (m.get("cell")==camp and m.choice=="battle" and m.stage!="packing" and not m.has("rally"))

static func target(s:Dictionary,post:int) -> bool:
	var b:Dictionary=s.sites.get(post,{})
	return b.has("beds") and b.ready and not b.closing and not b.has("captor") and b.has("secured")

static func distance(a:int,b:int) -> float:
	return G.distance(a,b)

static func march(town,camp:int) -> bool:
	var s:Dictionary=town.s
	if Party.hosts(s,camp)<2:return false
	var targets:=[]
	for post in s.sites:
		if target(s,post) and distance(camp,post)<=Party.REACH:
			targets.append(post)
	targets.sort_custom(func(a,b):return distance(a,camp)<distance(b,camp))
	for post in targets:
		var route:=Party.route(s,post,camp)
		if not route or route.size()>Party.MAX_WALK+1 or town.Roadworks.crosses(town.closing,route):continue
		s.raid={"post":post,"camp":camp,"route":route,"grades":Party.Waytimes.profile(s,route),"stage":"back","elapsed":0,"band":[{"id":0,"rank":0,"wins":0}]}
		town.notice("Watch",post,"%s is marching on your %s." % [Atlas.NAMES[s.landmarks[camp].id],Book.NAMES[s.sites[post].kind].to_lower()])
		return true
	return false

static func retreat(g:Dictionary,road:Array,position:=0.) -> void:
	g.erase("stand")
	g.erase("arrived")
	g.erase("replacing")
	g.station=road.back()
	g.path=road if position<road.size()-1 else []
	g.position=position if g.path else 0.
	if not g.path:g.erase("footpath")

static func capture(town,post:int,camp:int) -> bool:
	var s:Dictionary=town.s
	if not hostile(s,camp) or not target(s,post) or Watch.present(s,post):return false
	var b:Dictionary=s.sites[post]
	var held:Dictionary=town.territory
	b.captor=camp
	b.seized={}
	b.erase("promotion")
	# Already reserved dispatches still belong to their original callers.
	for good in b.stock:
		var count:int=town.available(post,good)
		if count>0:
			b.seized[good]=count
			b.stock[good]-=count
	for g in s.guards:
		if g.station==post and g.path:
			var road:Array=g.path.duplicate()
			road.reverse()
			retreat(g,road,road.size()-1-g.position)
	if s.get("raid",{}).get("post")==post:s.erase("raid")
	town.reindex()
	town.notice("Watch",post,"%s has taken your %s." % [Atlas.NAMES[s.landmarks[camp].id],Book.NAMES[b.kind].to_lower()],"defeat")
	town.forfeit(held)
	town.clear_ruins()
	return true

static func release(town,post:int) -> void:
	var b:Dictionary=town.s.sites[post]
	town.receive(b,b.seized)
	b.erase("seized")
	b.erase("captor")
	town.notice("Watch",post,"The %s is yours again."%Book.NAMES[b.kind].to_lower())

# Resolve ownership before the expedition checks in. A winning column
# can occupy its own gate. A losing one must walk home over the road.
static func homecoming(town,m:Dictionary) -> void:
	var s:Dictionary=town.s
	if Party.success(m):
		if s.get("raid",{}).get("camp")==m.cell:s.erase("raid")
		for post in s.sites:
			if s.sites[post].get("captor")==m.cell:release(town,post)
	for id in m.crew:
		var g:Dictionary=s.guards[id]
		if s.sites[g.station].has("captor"):
			var hall:int=town.Warehouses.lodge(town,g.station,town.Warehouses.SOLDIER)
			var road:Array=town.route(g.station,hall)
			if not road:
				road=town.Residents.Withdrawal.route(town,g.station,hall)
				g.footpath=true
			retreat(g,road)

static func advance(town) -> void:
	var s:Dictionary=town.s
	if s.has("raid"):
		var r:Dictionary=s.raid
		r.elapsed+=1
		if r.stage!="back":fight(town,r)
		elif r.elapsed>=Party.travel(r,true):arrive(town,r)
	elif s.tick%10==0 and s.tick>=s.get("lull",0):
		for camp in s.landmarks:
			if hostile(s,camp) and march(town,camp):break

# Everybody inside comes out to meet them, the strongest first.
static func arrive(town,r:Dictionary) -> void:
	var s:Dictionary=town.s
	if not target(s,r.post) or not hostile(s,r.camp):
		over(s)
		return
	r.stage="fight"
	r.elapsed=0
	r.fight=Skirmish.fresh()
	for key in ["grades","lost_steps"]:r.erase(key)

static func over(s:Dictionary) -> void:
	s.erase("raid")
	s.lull=s.tick+LULL

static func sides(town,r:Dictionary) -> Array:
	var guards:Array=town.s.guards
	var here:=Watch.present(town.s,r.post).map(func(g):return g.id)
	here.sort_custom(func(a,b):
		var one:=Clash.health(guards[a])
		var two:=Clash.health(guards[b])
		return one>two if one!=two else a<b)
	var people:int=town.s.landmarks[r.camp].id-Atlas.CULTURE
	return [{"guards":r.band,"crew":[] if r.band[0].has("dead") else [0],"s":{"culture":people,"seed":town.s.seed}},Skirmish.side(town,here)]

static func fight(town,r:Dictionary) -> void:
	var s:Dictionary=town.s
	var both:=sides(town,r)
	if not hostile(s,r.camp):
		Skirmish.over(r.fight,both,s.tick)
		over(s)
		return
	if r.stage=="enter":
		if both[1].crew:r.stage="fight"
		elif r.elapsed>=ENTER:
			over(s)
			capture(town,r.post,r.camp)
		return
	var state:=Skirmish.step(town,town.front(r.post),r.fight,both[0],both[1],1,s.tick,r.post,town.cosy.has(r.post))
	if state<0:
		r.stage="enter"
		r.elapsed=0
	elif state>0:
		Skirmish.over(r.fight,both,s.tick)
		var place:Dictionary=s.landmarks[r.camp]
		place.losses=place.get("losses",0)+1
		town.notice("Watch",r.post,"Your soldiers have beaten the attacker from %s."%Atlas.NAMES[place.id])
		over(s)

static func valid(s:Dictionary) -> bool:
	if s.has("lull") and (not s.lull is int or s.lull<=0 or s.lull>s.tick+LULL):return false
	for post in s.sites:
		var b:Dictionary=s.sites[post]
		if b.has("secured") and (not b.has("beds") or not b.ready or not is_same(b.secured,true)):return false
		if b.has("captor")!=b.has("seized"):return false
		if not b.has("captor"):continue
		if not b.captor is int or not hostile(s,b.captor) or not b.has("beds") or not b.ready or b.closing:return false
		if distance(post,b.captor)>Party.REACH or Watch.present(s,post) or not b.seized is Dictionary:return false
		for good in b.seized:
			if good not in Book.GOODS or not b.seized[good] is int or b.seized[good]<=0:return false
	if not s.has("raid"):return true
	var r=s.raid
	if not r is Dictionary or not r.get("camp") is int or not hostile(s,r.camp):return false
	if not r.get("post") is int or not s.sites.get(r.post,{}).has("beds") or s.sites[r.post].has("captor"):return false
	if distance(r.camp,r.post)>Party.REACH or not r.get("route") is Array or r.route.size()<2 or r.route.size()>Party.MAX_WALK+1:return false
	if r.route.front()!=r.post or r.route.back()!=r.camp or r.get("stage") not in ["back","fight","enter"]:return false
	if not r.get("band") is Array or r.band.size()!=1 or not r.band[0] is Dictionary:return false
	var raider:Dictionary=r.band[0]
	if raider.get("id")!=0 or raider.get("rank")!=0 or not raider.get("wins") is int or raider.has("dead") or not Clash.sound(s,raider):return false
	if not r.get("elapsed") is int or r.elapsed<0 or r.has("fight")!=(r.stage!="back"):return false
	if r.stage!="back":
		if r.stage=="enter" and r.elapsed>=ENTER:return false
		var here:=Watch.present(s,r.post).map(func(g):return g.id)
		return Skirmish.valid(r.fight,{"guards":r.band,"crew":[0]},{"guards":s.guards,"crew":here},1,s.tick)
	if not r.has("grades") or not Party.Waytimes.valid(s,r,r.route) or not Party.passage(s,r):return false
	return r.elapsed<Party.travel(r,true)
