extends RefCounted

const G = preload("../core/grid.gd")
# An ordinary starter layout. Use the same construction commands as a player,
# including spurs to the main street. The two coasts stay open for the charter.
const ORDERS := [
	[-2,2,"saw"], [0,2,"mill"], [0,4,"oven"], [2,0,"well"],
	[2,2,"brew"], [3,2,"ranch"], [-2,0,"tanner"], [-3,2,"apiary"],
	[2,-2,"mine"], [2,-3,"pan"], [0,-1,"kiln"], [0,-2,"foundry"],
	[-3,-3,"smith"], [-2,-1,"mint"], [4,-2,"pantry"],
	[-1,4,"fold"], [-1,-3,"loom"], [-5,-2,"inn"], [1,4,"stable"],
	[4,-3,"market"], [0,5,"house"], [-4,-3,"house"]
]

static func plan(town) -> void:
	for road in [[-1,1,-1,-2],[-1,-2,-4,-2],[3,1,3,-3],[1,3,-2,3],[1,3,4,3]]:
		var result: String = town.pave(G.at(road[0],road[1]),G.at(road[2],road[3]))
		assert(result.is_empty())
	for entry in ORDERS:
		var cell := G.at(entry[0],entry[1])
		var reason: String = town.build(cell,entry[2])
		assert(reason.is_empty(),"%s at %s, %s" % [entry[2],G.offset(cell),reason])

const HARVEST := [
	[6,4,"saltern"], [6,9,"press"], [2,7,"claypit"], [3,7,"potter"],
	[4,5,"dairy"], [4,7,"orchard"], [4,8,"kitchen"], [6,8,"cheese"]
]
const GARDEN := [
	[-2,2,"saw"], [2,0,"well"], [0,-1,"kiln"], [4,2,"saltern"],
	[-2,0,"claypit"], [3,2,"potter"], [0,2,"dairy"], [4,-1,"orchard"],
	[0,-2,"cheese"], [2,2,"press"], [2,-2,"kitchen"]
]

static func southern_road(town) -> void:
	# Leave the cache at (6,6) undisturbed. Some larger settlements already have this street.
	if not town.s.roads.has(G.at(5,6)):
		var link: String = town.pave(G.at(2,6),G.at(5,6))
		assert(link.is_empty(),link)
	develop(town,HARVEST)
	# Continue the cart track past the western watch instead of filling the
	# single pass between the outcrop and the south-western landing.
	for road in [[-4,4,-8,5],[-7,5,-7,2],[-8,4,-8,6]]:
		var link: String = town.pave(G.at(road[0],road[1]),G.at(road[2],road[3]))
		assert(link=="",link)
	develop(town,[[-7,1,"hunter"],[-6,2,"curer"],[-6,3,"olive"],[-6,4,"oil"],
		[-6,6,"glassworks"],[-7,6,"fitter"],[-8,3,"cooper"],[-9,4,"saddler"],
		[-9,6,"joiner"],[-8,7,"quartermaster"]])
	var beach := [4,-1,"sandpit"] if town.of_kind("light")<0 else [7,6,"sandpit"]
	develop(town,[beach])

static func develop(town, lots: Array) -> void:
	for row in lots:
		var cell := G.at(row[0], row[1])
		var why: String = town.build(cell,row[2])
		assert(why.is_empty(),"Cannot build %s at %s, %s" % [row[2],G.offset(cell),why])
