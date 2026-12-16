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
