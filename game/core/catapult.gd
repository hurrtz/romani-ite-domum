extends RefCounted

# A building of its own, as in Settlers II. A helper with stones in store
# waits, picks one hostile garrison in sight at random, turns the engine and
# lets fly, all without orders (RttR figures/nofCatapultMan.cpp:104-330,
# CatapultStone.cpp:86-131).
const Response=preload("counterattack.gd")
const Watch=Response.Watch
const Atlas=Response.Atlas
const G=Response.G
const Party=Response.Party
const Book=Response.Book
const Calendar=preload("calendar.gd")
const Vision=preload("vision.gd")
const Trails=preload("trails.gd")
# Stones in store (RttR gameData/BuildingConsts.h, BLD_WORK_DESC).
const STORE:=4
# Distance in steps and the wait before each shot (JobConsts.h:51,55).
const REACH:=13
const RELOAD:=217
# The arm turns by sixths of a circle from where it rests, south-east.
const REST:=1
const TURN:=15.
# A stone flies 80 game frames and bursts for ten.
const FLIGHT:=13
const IMPACT:=2
const HIT:=70

static func distance(a:int,b:int) -> int:
	return G.hops(a,b)

# Nobody throws stones at their own soldiers.
static func besieged(s:Dictionary,camp:int) -> bool:
	return s.mission.get("cell")==camp and s.mission.has("fight")

# Hostile ground in sight: a village that has made no treaty and still has
# more than one defender, a garrison an enemy has taken, or one of another
# town on this island. A Hall is no target.
static func targets(town,cell:int) -> Array:
	var s:Dictionary=town.s
	var choices:=[]
	for fort in town.forts:
		if not s.get("marches",[]).any(func(m):return m.cell==fort and m.has("fight")):choices.append(fort)
	for camp in s.landmarks:
		var e:Dictionary=s.landmarks[camp]
		if e.id>=Atlas.CULTURE and e.found>=0 and e.resolved<0 and Party.hosts(s,camp)>1 and not besieged(s,camp):
			choices.append(camp)
	for site in s.sites:
		if s.sites[site].has("captor"):choices.append(site)
	return choices.filter(func(n):return distance(cell,n)<=REACH and s.sight.get(n)==Vision.HERE)

static func pick(s:Dictionary,cell:int,list:Array) -> int:
	return list[posmod(hash([s.seed,s.tick,cell]),list.size())]

# Level targets lie east or west, all others in one of four quarters.
static func heading(a:int,b:int) -> int:
	var d:=G.pos(b)-G.pos(a)
	var across:=absf(d.x)/G.EDGE
	var down:=absf(d.y)/(G.EDGE*G.RISE*G.SQUASH)
	if down<=across/5.:return 0 if d.x>0. else 3
	if d.y>0.:return 1 if d.x>0. else 2
	return 5 if d.x>0. else 4

# How many sixths the arm turns, the shorter way round.
static func turns(way:int) -> int:
	return posmod(way-REST+3,6)-3

static func work(town,cell:int,b:Dictionary) -> void:
	var s:Dictionary=town.s
	if not b.has("engine"):
		if town.amount(cell,"stone")<1:return
		b.engine={"phase":"wait","left":RELOAD}
	var e:Dictionary=b.engine
	e.left-=1
	if e.left>0:return
	match e.phase:
		"wait":
			var list:=targets(town,cell)
			if not list:
				e.left=RELOAD
				return
			town.consume(b,{"stone":1})
			e.phase="aim"
			e.target=pick(s,cell,list)
			e.way=heading(cell,e.target)
			e.left=Trails.ticks(TURN*(absi(turns(e.way))+1))
		"aim":
			launch(town,cell,e.target,false)
			b.output+=1
			e.phase="back"
			e.left=Trails.ticks(TURN*(absi(turns(e.way))+3))
		"back":b.erase("engine")

static func status(town,cell:int) -> String:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites[cell]
	if not town.Assignments.ready(b):return "Waiting for a helper"
	if not b.has("engine"):return "Waiting for stones"
	match b.engine.phase:
		"aim":return "Taking aim"
		"back":return "Swinging the arm back"
	if not targets(town,cell):return "No enemy in reach"
	return "Next stone in %d s"%ceili(b.engine.left*Calendar.REAL_SECONDS/float(Calendar.HZ))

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
	# A stone is an act of war: the village will answer.
	if not enemy and s.landmarks.get(target,{}).get("resolved",0)<0:s.landmarks[target].besieged=true
	if enemy:town.notice("Watch",target,"A catapult is firing at your %s."%Watch.Book.NAMES[s.sites[target].kind].to_lower())

# A manned garrison of the player's, never the Hall.
static func eligible(town,post:int) -> bool:
	var s:Dictionary=town.s
	var b:Dictionary=s.sites.get(post,{})
	return b.has("beds") and b.ready and not b.closing and not b.has("captor") and Watch.present(s,post).size()>0

static func bombard(town,camp:int) -> void:
	var s:Dictionary=town.s
	var village:Dictionary=s.landmarks[camp]
	if not Response.hostile(s,camp):return
	# Villages have a finite magazine. Taking aim gives time to reinforce.
	if not village.has("battery"):
		village.battery={"ready":s.tick+RELOAD,"stone":ceili(village.defence/2.)}
	var siege:Dictionary=village.battery
	if not siege.stone or siege.ready>s.tick:return
	var list:Array=s.sites.keys().filter(func(post):return distance(camp,post)<=REACH and eligible(town,post))
	if not list:return
	siege.stone-=1
	siege.ready=s.tick+RELOAD
	launch(town,camp,pick(s,camp,list),true)

# A hit kills one soldier inside. A garrison left with nobody is destroyed
# (nobMilitary.cpp:1509). Whoever fights at the gate stands outside, and an
# enemy at the gate takes the building instead.
static func crush(town,post:int) -> void:
	var s:Dictionary=town.s
	var defenders:=Watch.present(s,post)
	var inside:=defenders.filter(func(g):return not g.has("outside"))
	if defenders and not inside:return
	# The last guard holds the walls while the others are on a campaign.
	if defenders.size()<2 and Watch.committed(s,post):return
	if inside:Party.Clash.slay(town,inside.front())
	if defenders.size()<2 and not Watch.fighting(s,post):town.fall(post)
	else:town.reindex()

# Stones that fly from one town to another.
static func across(players:Array) -> void:
	for town in players:
		for shot in town.s.get("shots",[]):
			if shot.enemy or not town.forts.has(shot.target):continue
			for enemy in players:
				var b:Dictionary=enemy.s.sites.get(shot.target,{})
				if is_same(enemy,town) or not b.has("beds") or b.closing:continue
				var age:int=town.s.tick-shot.start
				if age==0:enemy.notice("Watch",shot.target,"A catapult is firing at your %s."%Watch.Book.NAMES[b.kind].to_lower())
				elif age==FLIGHT and shot.impact==shot.target:crush(enemy,shot.target)

static func strike(town,shot:Dictionary) -> void:
	var s:Dictionary=town.s
	var post:int=shot.target
	if shot.impact!=post:return
	if shot.enemy:
		if eligible(town,post):crush(town,post)
	elif s.landmarks.has(post):
		var village:Dictionary=s.landmarks[post]
		if village.resolved>=0:return
		if Party.hosts(s,post)>1 and not besieged(s,post):village.losses=village.get("losses",0)+1
	elif s.sites.get(post,{}).has("captor"):
		Response.release(town,post)
		town.fall(post)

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
		var e=b.engine
		if b.kind!="catapult" or not b.ready or not e is Dictionary or e.get("phase") not in ["wait","aim","back"]:return false
		if not e.get("left") is int or e.left<1 or e.left>RELOAD:return false
		if e.phase=="wait":
			if e.size()!=2:return false
			continue
		if e.size()!=4 or not e.get("target") is int or not s.land.has(e.target) or not e.get("way") is int:return false
		if distance(post,e.target)>REACH or e.way!=heading(post,e.target):return false
		if e.left>Trails.ticks(TURN*(absi(turns(e.way))+(1 if e.phase=="aim" else 3))):return false
	for e in s.landmarks.values():
		if not (e.has("losses") or e.has("battery") or e.has("besieged")):continue
		if e.id<Atlas.CULTURE or e.found<0 or not is_same(e.get("besieged",true),true):return false
		if e.has("losses") and (not e.losses is int or e.losses<1 or e.losses>ceili(e.defence/4.)):return false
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
		if used.has(shot.source) or shot.target==shot.source or distance(shot.source,shot.target)>REACH:return false
		used[shot.source]=true
		if not shot.get("start") is int or shot.start<0 or shot.start>s.tick or s.tick-shot.start>=FLIGHT+IMPACT:return false
		if shot.impact!=shot.target and shot.impact-shot.target not in G.STEPS:return false
		if shot.enemy:
			if not s.landmarks.get(shot.source,{}).has("battery") or s.landmarks.has(shot.target):return false
		elif s.landmarks.has(shot.source):return false
	return true
