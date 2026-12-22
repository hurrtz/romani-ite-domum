extends SceneTree

const G = preload("../core/grid.gd")
const March = preload("march.gd")
const Party = preload("../core/expedition.gd")
const Guard = preload("../core/garrison.gd")
const Visits = preload("visits.gd")
const Sim = preload("../core/voyage.gd")
var steps := 0
var furthest := 0.0
var peak := 0.0
var travel_peak := 0.0
var close := 0
var widest := 0.

func _init() -> void:
	var sim := Sim.new()
	sim.begin(144,"village")
	var origin := G.at(-2,2)
	sim.put(origin,"citadel",true)
	sim.s.guards.clear()
	for i in 7:
		Guard.recruit(sim.s,origin)
	for a in G.STEPS:
		sim.s.sites[origin].facing=a
		for b in G.STEPS:
			if abs(a)==abs(b):
				continue
			var path := [origin,origin+a,origin+2*a,origin+2*a+b,origin+2*a+2*b,origin+a+2*b,origin+a+3*b,origin+4*b+a,origin+5*b+a]
			for i in range(1,path.size()-1):
				var entering := March.sample(path,i-.0001)
				var leaving := March.sample(path,i+.0001)
				assert(entering.origin.distance_to(leaving.origin)<.02)
				assert(entering.x.dot(leaving.x)>.9999)
				assert(entering.x.is_normalized() and leaving.y.is_normalized())
			for stage in ["out","back"]:
				for choice in ["offer","battle","search","games","caravan"]:
					var m := {"stage":stage,"choice":choice,"elapsed":0,"crew":[0,1,2,3,4,5] if choice in Party.MATCHES else [],
						"pack":{"mule":2 if stage=="back" else 1},
						"post":origin,"route":path,"cell":path.back()}
					walk(sim.s,m)
	print("Camera spread %.2f"%furthest)
	print("Marching samples %d, largest move %.2f (on road %.2f), short separations %d" % [steps,peak,travel_peak,close])
	# The bounds were set for 12 ticks per edge; one Settlers II pace
	# covers an edge in fewer ticks, so a sample moves further.
	var pace:=12./Party.TILE_TICKS
	assert(furthest < 90 and travel_peak < 2*pace and peak < 4*pace)
	assert(close==0 and steps>39000)
	print("Maximum distance from path %.2f pixels"%widest)
	# The outer soldier swings out at a sharp bend.
	assert(widest<10.5)
	print("PASS smooth approach and departure on all bends, rank separation, scout, allied return, team and loaded caravan")
	quit()

func walk(s: Dictionary,m: Dictionary) -> void:
	var count := March.count(m)
	var span: int = Party.duration(m)
	var last := []
	for i in count:
		last.append(Vector2.ZERO)
	for step in span*6+1:
		m.elapsed = floori(step/6.0)
		var alpha := (step%6)/6.0
		var distance := Party.distance(m,alpha)
		var center := Visits.point(m,alpha,s)
		for index in count:
			var pose := March.member(s,m,index,alpha)
			var p := pose.origin
			if distance==0:
				var station:=March.gate(s,m,index)
				if m.choice in Party.MATCHES:assert(pose.y==Vector2.ZERO)
				assert(p.distance_to(G.pos(m.post)+station)<.1)
				if index==0 and m.choice not in Party.MATCHES:
					assert(p==G.pos(m.post)+March.Doors.entry(s,m.post))
			if distance==m.route.size()-1:
				assert(p.distance_to(G.pos(m.cell)+March.arrival(s,m,index,m.stage=="back"))<.1)
			furthest = maxf(furthest,center.distance_to(p))
			if step > 0:
				var delta := p.distance_to(last[index])
				peak = maxf(peak,delta)
				if distance>2 and distance<m.route.size()-3:
					var gap:=INF
					for i in range(1,m.route.size()):
						var a:=G.pos(m.route[i-1])
						var b:=G.pos(m.route[i])
						gap=minf(gap,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
					widest=maxf(widest,gap)
					travel_peak = maxf(travel_peak,delta)
					steps += 1
					for j in index:
						if p.distance_to(last[j]) < 8:
							close += 1
			last[index] = p
