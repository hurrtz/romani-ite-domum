extends RefCounted

const G = preload("grid.gd")
const Streets = preload("streets.gd")

static func edge(a: int, b: int) -> int:
	return G.edge(a,b)

var flags := {}
var lines := []
var owner := {}
var walking := {}
var ferries := {}
var ends := {}
var complete := false

# Trace the chosen links from one flag all the way to the next. Walk
# each undirected link once. A door opens only onto an adjacent flag.
func _init(s: Dictionary) -> void:
	if not Streets.valid(s):
		return
	var cells: Array = s.markers.keys()
	cells.sort()
	var links := 0
	for r in cells:
		var door := false
		for d in G.ROADS:
			var n: int = r+d
			if Streets.Entrances.opens(s,n,r):
				add([r,n])
				door = true
				continue
			if not s.links.has(edge(r,n)) or owner.has(edge(r,n)):
				continue
			var line := [r,n]
			while not s.markers.has(line.back()):
				var near := Streets.neighbours(s,line.back())
				line.append(near[0] if near[0]!=line[-2] else near[1])
			if line.back()==r:
				return
			links += line.size()-1
			add(line)
		var count: int = ends.get(r,[]).size()
		flags[r] = "Entrance" if door else ("Junction" if count>2 else ("Relay" if count==2 else "Endpoint"))
	complete = links==s.links.size()
	walking=owner
	for i in lines.size():
		if lines[i].size()<3 or not Streets.Sea.channel(s,lines[i][1]):continue
		if not ferries:walking=owner.duplicate()
		ferries[i]=true
		for j in range(1,lines[i].size()):walking.erase(edge(lines[i][j-1],lines[i][j]))

func add(line: Array) -> void:
	var index := lines.size()
	for n in range(1,line.size()):
		owner[edge(line[n-1],line[n])] = index
	for stop in [line.front(),line.back()]:
		if not ends.has(stop):
			ends[stop] = []
		ends[stop].append(index)
	lines.append(line)
