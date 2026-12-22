extends SceneTree

const Town=preload("voyage.gd")
const Disk=preload("../storage/saves.gd")
const Modest = preload("../tests/modest.gd")
const G=Town.G
var disk:=Disk.new()

func snapshot(town) -> Dictionary:
	var data:={"version":Disk.VERSION,"state":town.s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(data),"Invalid Hall settlement at "+str(town.s.tick))
	return data

func _init() -> void:
	var town:=Town.new()
	for mode in Town.MODES:
		for supply in 3:
			var settings:=Town.Options.STANDARD.duplicate()
			settings.supplies=supply
			town.begin_free(144,mode,supply,settings)
			var s:=town.s
			# Settlers II: the founding Hall opens as RttR's headquarters,
			# with 52 helpers, 46 guards, its specialists, pack donkeys and
			# wares, and there is no cap on goods in transit.
			var opening:Dictionary=Town.Options.HEADQUARTERS[supply]
			var specialists:=0
			for trade in opening.people:
				specialists+=opening.people[trade]
				var trained:Array=s.people.values().filter(func(p):return p.trade==trade and p.phase=="idle")
				assert(trained.size()==opening.people[trade],trade)
				assert(trained.all(func(p):return p.tool==Town.Trades.KIT[trade] and p.home==G.HOME))
			var folk:int=52+46+specialists
			assert(s.sites.keys()==[G.HOME] and s.people.size()==folk)
			assert(Town.Residents.helpers(s,G.HOME)==52 and s.guards.size()==46)
			assert(s.team==opening.donkeys and s.mules.size()==opening.donkeys)
			for kit in opening.tools:assert(s.equipment[kit]>=opening.tools[kit])
			assert(town.households()==0 and town.manifest_limit()==town.MANIFEST)
			for good in opening.goods:assert(s.sites[G.HOME].stock[good]==opening.goods[good])
			var bad:=snapshot(town)
			bad.state.sites[G.HOME].family.pop_back()
			assert(not disk.valid(bad))
			for tick in 50:town.advance()
			assert(s.sites.size()==1 and s.deliveries==0)
			# The Hall raises a helper every 25-28 ticks.
			assert(s.people.size()==folk+1 and s.carriers.size()==1 and s.carriers[0].crew.is_empty())
			snapshot(town)

	# Empty stores and no roads. A helper collects his tool in the Hall,
	# walks to the first site, comes back with it and makes way for a
	# woodcutter.
	town.begin_free(144,"shore",0,{"size":1,"resources":1,"supplies":0})
	Modest.shrink(town,true)
	var lodge:=G.at(-3,0)
	assert(town.build(lodge,"lodge",false)=="")
	assert(not town.connected(lodge))
	assert(town.pave(town.front(lodge),town.front(G.HOME))=="")
	town.advance()
	# Settlers II: the road and the Hall's door get a carrier; the lodge's
	# doorway calls one only for a load that must leave by it.
	for lane in town.s.carriers:
		assert(lane.crew.size()==int(town.Posts.road(town.s,lane) or lane.line.back()==G.HOME))
	var stages:={}
	var copy:=Town.new()
	for tick in 1800:
		town.advance()
		if tick%20==0:snapshot(town)
		for p in town.s.people.values():
			if p.phase in ["collect","out","back"] and not stages.has(p.phase):
				stages[p.phase]=true
				assert(p.home==G.HOME and not Town.Residents.is_mule(p))
				copy.restore(snapshot(town).state)
				for i in 10:
					copy.advance()
					town.advance()
				assert(copy.s==town.s)
				break
		if town.amount(G.HOME,"log")>0:break
	assert(stages.size()==3 and town.amount(G.HOME,"log")>0)
	assert(town.s.sites[lodge].ready and town.population()>52)
	snapshot(town)
	print("PASS one Hall, nine openings, manual connection, tools, homeward crew, reload and first timber from empty stores")
	quit()
