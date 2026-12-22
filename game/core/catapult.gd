extends RefCounted

const Response=preload("counterattack.gd")
const Watch=Response.Watch
const Atlas=Response.Atlas
const G=Response.G
const Book=Response.Book
const Calendar=preload("calendar.gd")
const Vision=preload("vision.gd")
# The Settlers II catapult (RttR gameData/BuildingConsts.h:20).
const COST:={"board":4,"stone":2}
const BUILD:=60
const REACH:=13.
const RELOAD:=ceili(65.*Calendar.HZ/Calendar.REAL_SECONDS)
const FLIGHT:=7
const IMPACT:=3
const HIT:=70

static func platform(b:Dictionary) -> bool:
	return b.get("kind") in ["fort","citadel"] and b.ready and not b.closing and not b.has("captor")

static func construct(town,post:int) -> String:
	var b:Dictionary=town.s.sites.get(post,{})
	if not platform(b) or b.has("engine"):return "Choose a watchtower or fortress without a catapult"
	if not town.connected(post) or not Watch.present(town.s,post):return "Staff and connect this garrison first"
	b.engine={"work":0,"ready":0}
	return ""

static func supplies(b:Dictionary) -> Dictionary:
	if not b.has("engine"):return {}
	if b.engine.work==BUILD:return {"stone":1}
	return {} if b.engine.work else COST

static func assemble(town,post:int,b:Dictionary) -> void:
	if not b.has("engine") or b.engine.work==BUILD or Watch.present(town.s,post).is_empty():return
	if not b.engine.work:
		for good in COST:
			if town.available(post,good)<COST[good]:return
		town.consume(b,COST)
	b.engine.work+=1
	if b.engine.work==BUILD:town.notice("Watch",post,"Catapult assembled · Requesting stone")

static func ready(town,post:int) -> String:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites.get(post,{})
	if not platform(b) or not b.has("engine"):return "Build a catapult"
	if not town.connected(post):return "Reconnect the garrison"
	if b.paused or Watch.committed(s,post):return "Crew on other duties"
	if Watch.present(s,post).is_empty():return "A guard must operate the arm"
	if b.engine.work==0:return "Waiting for construction materials"
	if b.engine.work<BUILD:return "Building the frame"
	if b.engine.ready>s.tick:return "Reloading · %d s"%ceili((b.engine.ready-s.tick)*Calendar.REAL_SECONDS/Calendar.HZ)
	if town.available(post,"stone")<1:return "Waiting for a stone"
	return ""

static func targets(s:Dictionary,post:int) -> Array:
	var choices:=[]
	for camp in s.landmarks:
		var e:Dictionary=s.landmarks[camp]
		if e.id>=Atlas.CULTURE and e.found>=0 and e.resolved<0 and e.get("damage",0)<e.defence-1:
			choices.append(camp)
	for site in s.sites:
		if s.sites[site].has("captor"):choices.append(site)
	return choices.filter(func(n):return Response.distance(post,n)<=REACH and s.sight.get(n)==Vision.HERE)

static func fire(town,post:int,target:int) -> String:
	var reason:=ready(town,post)
	if reason:return reason
	var s:Dictionary=town.s
	if target not in targets(s,post):return "Choose a visible enemy within 13 plots"
	var b:Dictionary=s.sites[post]
	b.stock.stone-=1
	b.engine.ready=s.tick+RELOAD
	if s.landmarks.has(target):s.landmarks[target].besieged=true
	launch(town,post,target,false)
	return ""

# Commit the destination when the arm releases. A reload during flight
# preserves both the random result and the exact impact tick.
static func launch(town,source:int,target:int,enemy:bool) -> void:
	var s:Dictionary=town.s
	var rng:=RandomNumberGenerator.new()
	rng.seed=s.seed+G.seed_key(source)*3323+G.seed_key(target)*1723+97*s.tick
	var impact:=target
	if rng.randi_range(0,99)>=HIT:
		var choices:=G.STEPS.filter(func(step):return s.land.has(target+step))
		if choices:impact+=choices[rng.randi_range(0,choices.size()-1)]
	if not s.has("shots"):s.shots=[]
	s.shots.append({"source":source,"target":target,"impact":impact,"enemy":enemy,"start":s.tick})
	town.notice("Watch",target,"Incoming catapult stone" if enemy else "Catapult fired")

static func eligible(town,post:int) -> bool:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[post]
	if not b.has("beds") or not b.ready or b.closing or b.has("captor") or not town.connected(post):return false
	if Watch.incoming(s,post) or not town.open_trip(town.depot(post),post):return false
	if Watch.committed(s,post) and (s.mission.choice!="battle" or s.mission.stage=="packing" or s.mission.has("rally")):return false
	return b.has("secured") or Watch.roster(s,post).size()>0

static func bombard(town,camp:int) -> void:
	var s:Dictionary=town.s
	var village:Dictionary=s.landmarks[camp]
	if not Response.hostile(s,camp):return
	# Villages have a finite magazine. Taking aim gives time to reinforce.
	if not village.has("battery"):
		village.battery={"ready":s.tick+RELOAD,"stone":ceili(village.defence/2.)}
	var siege:Dictionary=village.battery
	if not siege.stone or siege.ready>s.tick:return
	var target:=-1
	var priority:=INF
	for post in s.sites:
		if not eligible(town,post):continue
		var distance:=Response.distance(camp,post)
		if distance>REACH:continue
		var score:=distance+REACH*Watch.present(s,post).size()
		if score<priority:
			priority=score
			target=post
	if target<0:return
	siege.stone-=1
	siege.ready=s.tick+RELOAD
	launch(town,camp,target,true)

static func strike(town,shot:Dictionary) -> void:
	var s:Dictionary=town.s
	var post:int=shot.target
	if shot.impact!=post:
		town.notice("Watch",post,"Catapult stone missed")
		return
	if shot.enemy:
		if not Response.hostile(s,shot.source) or not s.sites.has(post) or not eligible(town,post):return
		var defenders:=Watch.present(s,post)
		if Watch.fighting(s,post):
			# Whoever duels stands outside the walls.
			defenders=defenders.filter(func(g):return g.id!=s.raid.guard)
			if not defenders:return
		if defenders.is_empty():
			Response.capture(town,post,shot.source)
		else:
			s.sites[post].secured=true
			var g:Dictionary=defenders.front()
			Response.retreat(g,town.route(post,town.Warehouses.lodge(town,post,town.Warehouses.SOLDIER)))
			town.reindex()
			town.notice("Watch",post,Watch.full_name(s,g)+" wounded · Returning to the Hall")
	elif s.landmarks.has(post):
		var village:Dictionary=s.landmarks[post]
		if village.resolved>=0:return
		village.damage=mini(village.defence-1,village.get("damage",0)+4)
		town.notice("Watch",post,Atlas.NAMES[village.id]+" · Defence reduced to "+str(village.defence-village.damage))
	elif s.sites.get(post,{}).has("captor"):
		Response.release(town,post)
		town.reindex()

static func advance(town) -> void:
	var s:Dictionary=town.s
	for shot in s.get("shots",[]).duplicate():
		var age:int=s.tick-shot.start
		if age==FLIGHT:strike(town,shot)
		if age>=FLIGHT+IMPACT:s.shots.erase(shot)
	if s.has("shots") and not s.shots:s.erase("shots")
	if s.tick%5==0:
		for camp in s.landmarks:
			if s.landmarks[camp].id>=Atlas.CULTURE:bombard(town,camp)

static func valid(s:Dictionary) -> bool:
	for post in s.sites:
		var b:Dictionary=s.sites[post]
		if not b.has("engine"):continue
		if b.kind not in ["fort","citadel"] or not b.ready or not b.engine is Dictionary:return false
		if not b.engine.get("work") is int or b.engine.work<0 or b.engine.work>BUILD:return false
		if not b.engine.get("ready") is int or b.engine.ready<0 or b.engine.ready>s.tick+RELOAD:return false
		if b.engine.work<BUILD and b.engine.ready!=0:return false
	for e in s.landmarks.values():
		if not (e.has("damage") or e.has("battery") or e.has("besieged")):continue
		if e.id<Atlas.CULTURE or e.found<0 or not is_same(e.get("besieged",true),true):return false
		if not e.get("damage",0) is int or e.get("damage",0)<0 or e.get("damage",0)>=e.defence:return false
		if e.has("battery"):
			var a=e.battery
			if not a is Dictionary or not a.get("stone") is int or not a.get("ready") is int:return false
			if a.stone<0 or a.stone>ceili(e.defence/2.) or a.ready<0 or a.ready>s.tick+RELOAD:return false
	if not s.get("shots",[]) is Array:return false
	var used:={}
	for shot in s.get("shots",[]):
		if not shot is Dictionary or not shot.get("enemy") is bool:return false
		for field in ["source","target","impact"]:
			if not shot.get(field) is int or not s.land.has(shot[field]):return false
		if used.has(shot.source) or shot.target==shot.source or Response.distance(shot.source,shot.target)>REACH:return false
		used[shot.source]=true
		if not shot.get("start") is int or shot.start<0 or shot.start>s.tick or s.tick-shot.start>=FLIGHT+IMPACT:return false
		if shot.impact!=shot.target and shot.impact-shot.target not in G.STEPS:return false
		if shot.enemy:
			if not s.landmarks.get(shot.source,{}).has("battery") or s.landmarks.has(shot.target):return false
		elif s.landmarks.has(shot.source):return false
	return true
