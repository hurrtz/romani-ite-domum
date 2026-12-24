extends SceneTree

const Town = preload("voyage.gd")
const Party = Town.Expedition
const Watch = Town.Garrison
const Disk = preload("../storage/saves.gd")
const Partner = preload("../tests/partner.gd")

func _init() -> void:
	for method in ["offer","battle"]:
		var sim := Town.new()
		var pair := Partner.meet(sim)
		assert(Party.begin(sim,pair.cell,pair.post,"games",2)!="")
		# No stones from the village meanwhile, and nobody to replace later.
		pair.place.battery={"ready":0,"stone":0}
		Partner.ally(sim,pair,method)
		for g in sim.s.guards.duplicate():
			if g.has("dead"):Watch.recruit(sim.s,pair.post,[],1)
		# Ranks come from coins alone: send a team that surely wins.
		sim.s.sites[pair.post].coins=false
		for g in sim.s.guards:g.rank=Watch.TOP
		var declaration: Dictionary = pair.place.duplicate(true)
		var before := sim.total_stock()
		var sentry: Dictionary = sim.s.guards[3].duplicate()
		assert(Party.begin(sim,pair.cell,pair.post,"games",4)!="")
		assert(Party.begin(sim,pair.cell,pair.post,"games",2,[1,1])!="")
		assert(Party.begin(sim,pair.cell,pair.post,"games",2,[1,9])!="")
		for i in 9:
			var host := Party.opponent(pair.place)
			assert(host==pair.place.defence+mini(3,i)*2)
			var crew := [2,0,1]
			assert(Party.strength(sim.s,crew)>=host+4)
			var earned: int = sim.s.guards[1].get("medals",0)
			var victories: int = sim.s.guards[1].wins
			attend(sim,pair,crew)
			assert(sim.s.report.result=="medal")
			assert(sim.s.guards[1].medals==earned+1 and sim.s.guards[1].rank==Watch.TOP)
			assert(sim.s.guards[1].wins==victories)
			assert(sim.s.guards[3]==sentry)
			assert(pair.place.games==i+1 and pair.place.medals==i+1)
			for id in crew:
				assert(sim.s.guards[id].medals==i+1)
			assert(sim.total_stock()==before)
			assert(not sim.s.has("shells") and sim.relics.size()==1)
		assert(Watch.rank(sim.s.guards[1])==4)
		for key in declaration:
			assert(pair.place[key]==declaration[key])
		var malformed := sim.s.duplicate(true)
		malformed.guards[0].medals=-1
		assert(not Watch.valid(malformed))
		malformed = sim.s.duplicate(true)
		malformed.landmarks[pair.cell].medals=12
		assert(not Town.Landmarks.valid(malformed))
		# A lone, inexperienced guard cannot overcome the strongest hosts.
		var lone := [3]
		sim.s.guards[3].rank=0
		sentry.rank=0
		assert(Party.strength(sim.s,lone)+4<Party.opponent(pair.place))
		attend(sim,pair,lone)
		# Only the entrance clock changes on coming home from a lost match.
		assert(sim.s.tick>sentry.arrived)
		sentry.arrived=sim.s.tick
		assert(sim.s.report.result=="rematch" and sim.s.guards[3]==sentry)
		assert(pair.place.games==10 and pair.place.medals==9)
		assert(sim.total_stock()==before)
	print("PASS voluntary games, exact rounds, loss, 18 wins, named participants, cap, supplies and no repeat spoils")
	quit()

func attend(sim, pair: Dictionary, crew: Array) -> void:
	var size := crew.size()
	var choice := "games"
	assert(Party.begin(sim,pair.cell,pair.post,choice,size,crew)=="")
	assert(sim.missing(pair.post)=={"ration":size,"cider":1,"meal":1})
	Partner.add(sim,Party.supplies(sim.s))
	var seen := {}
	var disk := Disk.new()
	var copy := Town.new()
	copy.restore(bytes_to_var(var_to_bytes(sim.s)))
	for i in 3500:
		sim.advance()
		copy.advance()
		if sim.s.mission.is_empty():
			break
		var m: Dictionary = sim.s.mission
		var key := "%s %d" % [m.stage,m.rounds.size()]
		if not seen.has(key):
			var envelope := {"version":disk.VERSION,"state":sim.s,"center":Vector2.ZERO,"zoom":1.0}
			assert(disk.valid(envelope))
			if not m.rounds.is_empty():
				var altered := envelope.duplicate(true)
				altered.state.mission.rounds[0]=not m.rounds[0]
				assert(not disk.valid(altered))
			assert(sim.s==copy.s)
			copy.restore(bytes_to_var(var_to_bytes(sim.s)))
			seen[key]=true
	assert(seen.has_all(["packing 0","out 0","meet 0","meet 1","meet 2","back 3"]))
	assert(sim.s==copy.s and sim.s.mission.is_empty())
	assert(Party.valid(sim.s) and Watch.valid(sim.s))
