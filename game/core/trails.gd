extends RefCounted

const G = preload("grid.gd")
const Atlas = preload("landmarks.gd")
const Book = preload("catalog.gd")
const RADIUS := 3.1
const WOODS_RADIUS := 5.1

# Give each reachable deposit its shortest footpath. The placement check
# considers the mature grove. The work check also accounts for competing
# cutters and for stumps, which the worker can currently cross.
static func paths(s: Dictionary, start: int, kind: String, today := false, avoid := -1) -> Array:
	var resource: String = Book.RESOURCE[kind]
	var omitted := {}
	if today:
		for b in s.sites.values():
			if b.has("harvest"):
				omitted[b.harvest.tree] = true
	var origin := G.offset(start)
	var parent := {start:-1}
	var queue := [start]
	var cursor := 0
	var result := []
	while cursor < queue.size():
		var prev: int = queue[cursor]
		cursor += 1
		for delta in G.STEPS:
			var n: int = prev+delta
			if n==avoid or s.plots.has(n) or parent.has(n) or not s.land.has(n) or s.sites.has(n):
				continue
			if origin.distance_squared_to(G.offset(n))>RADIUS*RADIUS or Atlas.blocks(s,n):
				continue
			parent[n] = prev
			if s.land[n]=="" or (today and (s.regrowth.has(n) or s.stumps.has(n))):
				queue.append(n)
			elif s.land[n]==resource and not omitted.has(n):
				var road := [n]
				while road.front()!=start:
					road.push_front(parent[road.front()])
				result.append(road)
	result.sort_custom(func(a,b):
		if a.size()!=b.size():
			return a.size()<b.size()
		var left := origin.distance_squared_to(G.offset(a.back()))
		var right := origin.distance_squared_to(G.offset(b.back()))
		return left<right or (left==right and a.back()<b.back()))
	return result

# Only a cell on one known route could cut off every route. Probe those
# cells for a detour on an edit, so ordinary cursor motion stays cheap.
static func crossings(s: Dictionary) -> Dictionary:
	var reserved := {}
	for cell in s.sites:
		var b: Dictionary = s.sites[cell]
		if b.closing or b.kind not in ["lodge","quarry"]:
			continue
		var ways := paths(s,cell,b.kind)
		if ways.is_empty():
			continue
		var nearest: Array = ways.front()
		for i in range(1,nearest.size()-1):
			var n: int = nearest[i]
			if not s.roads.has(n) and not reserved.has(n) and paths(s,cell,b.kind,false,n).is_empty():
				reserved[n] = cell
	return reserved

# Foresters and hunters may walk through woods, including the edge of a grove.
static func woods(s: Dictionary, cell: int) -> Dictionary:
	var origin := G.offset(cell)
	var queue := [cell]
	var cursor := 0
	var result := {cell:[cell]}
	while cursor<queue.size():
		var prev: int = queue[cursor]
		cursor += 1
		for delta in G.STEPS:
			var n: int = prev+delta
			if result.has(n) or not s.land.has(n) or s.sites.has(n) or s.land[n]=="rock":
				continue
			if origin.distance_squared_to(G.offset(n))>WOODS_RADIUS*WOODS_RADIUS or Atlas.blocks(s,n):
				continue
			queue.append(n)
			result[n] = result[prev]+[n]
	result.erase(cell)
	return result
