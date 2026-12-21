extends SceneTree

const G = preload("../core/grid.gd")
const March = preload("march.gd")
const Party = preload("../core/expedition.gd")

var checked := 0
var nearest := INF
var peak := 0.0

func _init() -> void:
	# Buildings never touch on the Settlers II lattice, so the shortest
	# trip from a post to its host is two edges, door to flag to door.
	for a in G.STEPS:
		for b in G.STEPS:
			if a==-b:
				continue
			trip([a,b])
			for c in G.STEPS:
				if b==-c:
					continue
				for pattern in [[a,b,c],[a,a,b,c],[a,a,b,b,c],[a,a,b,b,c,c],[a,a,a,b,b,c,c],[a,a,b,b,b,c,c,c]]:
					trip(pattern)
	print("Caravan samples %d, closest %.2f pixels, peak move %.2f" % [checked,nearest,peak])
	# Edges are 64 pixels on every bearing now and a road may turn by 120
	# degrees one edge before the host, so the file closes up to 10 pixels.
	assert(checked>400000 and nearest>10 and peak<1.3)
	print("PASS groups longer than a road, one and two animals, no step backwards at either doorway")
	quit()

func trip(steps: Array) -> void:
	var state:={"sites":{G.HOME:{"ready":true,"facing":steps[0],"kind":"citadel"}},"culture":0}
	var path := [G.HOME]
	for step in steps:
		path.append(path.back()+step)
	for stage in ["out","back"]:
		var m := {"stage":stage,"choice":"caravan","elapsed":0,"crew":[],
			"pack":{"mule":2 if stage=="back" else 1},"post":G.HOME,"route":path,"cell":path.back()}
		var last := [Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
		for step in steps.size()*Party.TILE_TICKS*6+1:
			m.elapsed = floori(step/6.0)
			for index in March.count(m):
				var pose := March.member(state,m,index,(step%6)/6.0)
				var p := pose.origin
				if step>0:
					var v: Vector2 = p-last[index]
					# A member that pauses may drift by a fraction of a
					# pixel, which never shows as a step backwards.
					assert(v.dot(pose.x)>0 or v.length()<.01,str([steps,stage,step,index,v]))
					peak = maxf(peak,v.length())
				for j in index:
					nearest = minf(nearest,p.distance_to(last[j]))
				last[index] = p
				checked += 1
