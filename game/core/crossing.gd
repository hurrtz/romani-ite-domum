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
	var goals: Dictionary = town.linked.duplicate()
	goals.erase(G.HOME)
	var best := {}
	var remaining := G.COUNT
	for cell in coasts:
		var path := G.path(cell,-1,clear,goals)
		if path.is_empty():
			continue
		var outside := path.filter(func(n): return not town.territory.has(n))
		if outside.is_empty():
			continue
		# Preserve a corridor to the water. Buildings cannot be road junctions.
		for post in G.near(outside[-1],town.POST_RADIUS):
			if not town.territory.has(post) or post in path:
				continue
			# Cover a continuous stretch from town toward the sea. A winding
			# route may need several watch posts before the shore is reachable.
			var left := outside.size()
			while left > 0 and G.distance(outside[left-1],post) <= town.POST_RADIUS:
				left -= 1
			if left >= remaining:
				continue
			var site: Dictionary = town.s.sites.get(post,{})
			var placed: bool = site.get("kind") == "post" and not site.closing and town.connected(post)
			if placed or town.can_build(post,"post") == "":
				best = {"kind":"post", "cell":post, "placed":placed}
				remaining = left
				if left == 0:
					return best
	return best
