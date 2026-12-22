extends RefCounted
# A small opening for tests of one mechanism: four guards, two donkeys, no
# trained specialists, one tool per trade and the landing table's wares.
# The real Settlers II headquarters is checked by hall_start_test,
# island_options_test and the scenario runs, which never use this.

const G = preload("../core/grid.gd")
const Options = preload("../core/island_options.gd")
const Residents = preload("../core/residents.gd")
const PackTrains = preload("../core/pack_trains.gd")

static func shrink(town, shore:=false) -> void:
	var s:Dictionary=town.s
	assert(s.tick==0)
	var hall:Dictionary=s.sites[G.HOME]
	hall.stock=(Options.SHORE if shore else Options.VILLAGE)[s.options.supplies].goods.duplicate()
	s.equipment=Residents.Trades.tools()
	s.guards=s.guards.slice(0,4)
	for g in s.guards:g.erase("resident")
	s.people={}
	s.next_person=0
	hall.family=[]
	for i in Residents.START_HELPERS:hall.family.append(Residents.create(s,G.HOME))
	Residents.founders(s)
	s.team=2
	PackTrains.start(s)
	town.reindex()
