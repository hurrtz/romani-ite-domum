extends RefCounted

const G = preload("grid.gd")
const SPAN := 4

# The same undirected edge owns freight in both directions.
static func edge(a: int, b: int) -> int:
	return mini(a,b) * G.COUNT + maxi(a,b)

var flags := {}
var lines := []
var owner := {}
var ends := {}

func _init(roads: Dictionary, sites: Dictionary, markers: Dictionary) -> void:
	var plots := roads.keys()
	plots.sort()
	for r in plots:
		var steps := []
		var door := false
		for d in G.STEPS:
			if roads.has(r+d):
				steps.append(d)
			elif sites.has(r+d):
				door = true
		if door or steps.size() != 2 or steps[0] != -steps[1]:
			flags[r] = "Entrance" if door else "Junction"
		elif markers.has(r):
			flags[r] = "Relay"
	# Corners are stops, so every remaining run is straight. Visit only its
	# increasing end. A new stop always lies ahead in row-major order.
	for r in plots:
		if not flags.has(r):
			continue
		for d in G.STEPS:
			if sites.has(r+d):
				add([r,r+d])
			elif d > 0 and roads.has(r+d):
				var line := [r]
				for n in range(1,SPAN+1):
					var cell: int = r + n*d
					line.append(cell)
					if flags.has(cell):
						break
					if n == SPAN:
						flags[cell] = "Distance"
				add(line)

func add(line: Array) -> void:
	var index := lines.size()
	for n in range(1,line.size()):
		owner[edge(line[n-1],line[n])] = index
	for stop in [line.front(),line.back()]:
		if not ends.has(stop):
			ends[stop] = []
		ends[stop].append(index)
	lines.append(line)
