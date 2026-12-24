extends RefCounted

const Party=preload("expedition.gd")
const Posts=preload("posts.gd")
const G=Party.G
const CROSSING:=100
const DELAY:=50
const LIMIT:=6

# The champions of both Halls. They fight one pair at a time.
static func plan(town) -> Dictionary:
	return {"ours":Party.volunteers(town.s,G.HOME).slice(0,LIMIT),"theirs":Party.volunteers(town.rival.s,G.HOME).slice(0,LIMIT)}

static func reason(town) -> String:
	if not town.rival or town.s.has("siege") or town.winner():return "The race is already decided"
	if town.s.mission:return "Wait for the party to return"
	if town.s.has("cuts"):return "Wait for the road to close"
	if town.available(G.HOME,"bread")<1:return "Keep one free loaf at the founding Hall"
	if plan(town).ours.is_empty():return "Keep two guards at the founding Hall"
	return ""

static func challenge(town) -> String:
	var error:=reason(town)
	if error:return error
	var m:=plan(town)
	m.merge({"stage":"duel","started":town.s.tick,"elapsed":0,"fight":Party.Skirmish.fresh()})
	town.s.sites[G.HOME].stock.bread-=1
	town.s.siege=m
	return ""

static func won(s:Dictionary) -> bool:
	return s.siege.get("won",false)

static func fallen(s:Dictionary) -> bool:
	return s.sites[G.HOME].get("ruined",false)

# Nothing in a carrier's hands or already waiting on a flag was in the Hall
# when it fell. The rest of the stores lies in the ruins, and the town burns.
static func fall(loser) -> void:
	preload("downfall.gd").burn(loser,loser)
	loser.relics=Party.Atlas.discover(loser)

static func sides(town) -> Array:
	var m:Dictionary=town.s.siege
	return [Party.Skirmish.side(town,m.ours),Party.Skirmish.side(town.rival,m.theirs)]

# Time stands still in both towns while they fight.
static func fight(town) -> void:
	var m:Dictionary=town.s.siege
	m.elapsed+=1
	var both:=sides(town)
	var state:=Party.Skirmish.step(null,G.HOME,m.fight,both[0],both[1],1,m.started+m.elapsed)
	if not state:return
	Party.Skirmish.over(m.fight,both,m.started+m.elapsed)
	m.erase("fight")
	m.elapsed=0
	m.stage="ruins"
	m.won=state<0
	fall(town.rival if m.won else town)
	town.notice("Watch",G.HOME,"Gullhaven’s Hall has fallen, and the town burns." if m.won else "Your Hall has fallen, and the town burns.","won" if m.won else "lost")

static func relics(s:Dictionary) -> Array:
	var result:=[]
	for e in s.landmarks.values():
		if e.resolved>=0 and e.get("hall",G.HOME)==G.HOME:result.append(e.id)
	return result

static func send(town) -> void:
	if town.s.get("siege",{}).get("stage")!="ruins":return
	town.s.siege.stage="voyage"
	var winner=town if won(town.s) else town.rival
	winner.s.salvage={"person":-1,"stage":"call","elapsed":0,"goods":{},"problem":""}

static func hire(town,pool) -> void:
	var m:Dictionary=town.s.salvage
	if m.person>=0 or not town.s.markers.has(town.front(G.HOME)):return
	var crew:Array=pool.call_up(town,town.front(G.HOME),["Scout"],"recovery")
	if crew:m.person=crew.front()
	else:m.problem=pool.problem

static func return_cargo(town, winner, loser) -> void:
	var m:Dictionary=winner.s.salvage
	if m.person<0:return
	var p:Dictionary=winner.s.people[m.person]
	match m.stage:
		"call":
			if p.phase=="ready":m.stage="out"
		"out","back":
			m.elapsed+=1
			if m.elapsed<CROSSING:return
			m.elapsed=0
			if m.stage=="out":
				var ruins:Dictionary=loser.s.sites[G.HOME]
				m.goods=ruins.stock
				ruins.stock={}
				ruins.cleared=true
				m.stage="back"
			else:
				m.stage="deposit"
				winner.Residents.recall(winner,p)
		"deposit":
			if p.has("return_hall"):return
			var stock:Dictionary=winner.s.sites[G.HOME].stock
			for good in m.goods:stock[good]=stock.get(good,0)+m.goods[good]
			winner.s.spoils=relics(loser.s)
			winner.s.erase("salvage")
			winner.relics=Party.Atlas.discover(winner)
			town.s.siege.stage="claimed"

static func recover(town) -> void:
	var m:Dictionary=town.s.siege
	var ours:=won(town.s)
	if m.stage=="ruins" and not ours and town.rival.s.tick>=m.started+DELAY:send(town)
	if m.stage=="voyage":
		return_cargo(town,town if ours else town.rival,town.rival if ours else town)
