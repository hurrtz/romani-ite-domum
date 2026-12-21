extends RefCounted

const G = preload("grid.gd")
const Lots = preload("building_sites.gd")

# Give a suggestion, never a free road or an exception to site validation.
# Only requested on demand after the charter, so a search can cover the island.
static func suggest(town) -> Dictionary:
	if not town.s.ribbon or town.s.has("launch_tick"):
		return {}
	var yard: int = town.of_kind("yard")
	if yard >= 0:
		return {"kind":"yard", "cell":yard, "placed":true}
	var clear := {}
	var coasts := []
	for cell in town.s.land:
		if town.s.land[cell] != "" or town.s.sites.has(cell) or town.Landmarks.blocks(town.s,cell):
			continue
		clear[cell] = true
		if not town.s.roads.has(cell) and G.distance(cell) > town.HALL_RADIUS and Lots.seaside(town.s,cell):
			coasts.append(cell)
	coasts.sort_custom(func(a,b): return G.distance_squared(a,G.HOME) < G.distance_squared(b,G.HOME))
	for cell in coasts:
		if town.can_build(cell,"yard") == "":
			return {"kind":"yard", "cell":cell, "placed":false}
	# A post may have opened a long coast road. The player can choose
	# to put down a stop before deciding where to place the shipyard.
	for cell in coasts:
		if town.can_build(cell,"yard",false)!="": continue
		var flag: int=town.branch_point(cell)
		if flag>=0:
			return {"kind":"yard","cell":cell,"placed":false,"flag":flag}
	# Push the claim toward the nearest shore that takes a shipyard: a
	# post where a plot allows, else a picket, as a Settlers II
	# player would. An unmanned garrison on the way is waited for.
	for site in town.s.sites:
		var b: Dictionary = town.s.sites[site]
		if b.kind in ["post","picket"] and not b.closing and town.connected(site) and town.Garrison.roster(town.s,site).is_empty():
			return {"kind":b.kind, "cell":site, "placed":true}
	var size: int = town.Blueprint.size_of("yard")
	var shores := []
	for cell in coasts:
		if Lots.capacity(town.s,cell)>=size and Lots.terrain(town.s,town.veins,cell)==Lots.Terrain.PLAIN:
			shores.append(cell)
	if shores.is_empty():
		return {}
	# The outermost ring of a claim is its border, which takes no road.
	# Try the nearest shore first. When granite, slopes or spacing leave
	# no plot toward it, turn to the next one.
	var holders := []
	for site in town.s.sites:
		var b: Dictionary = town.s.sites[site]
		var reach: float = town.hall_reach(site) if b.kind=="hall" else town.Book.GARRISONS.get(b.kind,{}).get("reach",-1.)
		if reach >= 0. and not b.get("closing",false):holders.append([site,reach])
	var held := {}
	for cell in shores:
		held[cell] = INF
		for h in holders:held[cell] = minf(held[cell],gap([cell],h[0],h[1]))
	shores.sort_custom(func(a,b):return held[a]<held[b])
	var options := []
	for kind in ["post","picket"]:
		var reach: float = town.Book.GARRISONS[kind].reach
		for site in town.open_land:
			if not town.border.has(site) and town.can_build(site,kind) == "":options.append([site,kind,reach])
	for cell in shores:
		var best := {}
		var nearest: float = held[cell]-.5
		for o in options:
			var short := gap([cell],o[0],o[2])-(.5 if o[1]=="post" else 0.)
			if short < nearest:
				nearest = short
				best = {"kind":o[1], "cell":o[0], "placed":false}
		if best:return best
	return {}

# Claims count edges (RttR MapBase::CalcDistance), so does the gap.
static func gap(shores:Array, site:int, reach:float) -> float:
	var best := INF
	for cell in shores:
		best = minf(best,G.hops(cell,site)-(reach-1.))
	return best
