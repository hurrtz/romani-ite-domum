extends "../tests/play_scene.gd"

const Doors = preload("doors.gd")
const Walk = preload("forestry.gd")
const Porter = preload("doorstep.gd")
const Pen = preload("brush.gd")
const Wood = Walk.Wood

# The Celtic terrace's only front door is on its left house, so the
# picture stands as far left as its cell allows and the door is 14.5
# units from the street tile.
const FAR_CELTIC := ["terrace"]

func check_portals() -> void:
	var seen := {}
	for site in Doors.Sills:
		var culture := floori(float(site)/Pen.Measurements.STRIDE)
		var kind: String = Pen.TYPES[site%Pen.Measurements.STRIDE]
		var house := Pen.silhouette(kind,culture)
		for gate in Doors.list(culture,kind):
			assert(not seen.has(gate.z))
			seen[gate.z]=true
			var sill:=Vector2(gate.x,gate.y)
			for i in 8:
				var crop:=Pen.Frames.bounds(Doors.Leaves,gate.z*8+i)
				var point := sill+(crop.position-Doors.Leaves.PIVOT)/2
				assert(house.encloses(Rect2(point,crop.size/2)))
				# Check the actual moving aperture, including the diagonal
				# across its sill. The solid door surround is wider.
				var span:=crop.size/Doors.Leaves.DENSITY
				# Keep the minimum aperture independent of the smaller walkers.
				assert(span.x>=6.5 and span.y>=14.,str([kind,culture,i,span]))
				if kind=="post":
					assert(span.x>=7. and span.y>=16.,str([kind,culture,i,span]))
					assert(Pen.silhouette("hall",culture).size.x>house.size.x*1.5)
	assert(seen.size()==Doors.Leaves.ROWS)
	for kind in Pen.Measurements.DISTRICT+Pen.Measurements.VILLAGE:
		# The doors of a village open on its own yard.
		if kind in ["well","outpost"]:continue
		for culture in Pen.HOUSES.size():
			var gate:=Doors.place(culture,kind)
			assert(gate.x>0 and gate.y>0 and gate.z in seen)
			assert(Doors.list(culture+Pen.HOUSES.size(),kind).is_empty())
			var face: Vector2=Vector2(gate.x,gate.y)
			var reach:=15.0 if culture==4 and kind in FAR_CELTIC else 8.0
			# Doors sit on the drawn front wall, a 2:1 diagonal of the art.
			assert(face.distance_to(G.wall(1)*.375)<reach,str([kind,culture,face]))

func run() -> void:
	check_portals()
	start()
	var visited:=0
	for culture in 4:
		var sim=game.Sim.new()
		sim.begin(144,"village",culture)
		var lodge: int=sim.of_kind("lodge")
		var culture_gate := Doors.place(culture,"lodge")
		var sill := Doors.entry(sim.s,lodge)
		var entrance := G.pos(lodge)+sill
		var rack := G.pos(lodge)+Doors.landing(sim.s,lodge)
		var flag:=G.pos(sim.front(lodge))
		assert(rack.distance_to(flag)<entrance.distance_to(flag) and sill.dot(rack-G.pos(lodge))>0)
		game.replace_game(sim,G.pos(lodge)-Vector2(0,29),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		var b: Dictionary=sim.s.sites[lodge]
		var trail:={}
		var last:=Vector2.INF
		for i in 400:
			sim.advance()
			var stances: Dictionary=game.world.life.roads(sim,0.)
			for porter in sim.s.carriers:
				if not porter.has("staff"): continue
				var spots:={}
				var p:Vector2=stances[porter.id].centre
				Doors.approach(spots,sim,porter,p,0)
				for k in spots:
					var path:=Doors.Haul.track(porter)
					assert(k.x in [path.front(),path.back()] and spots[k]>0 and spots[k]<=1)
					var d:=Doors.Haul.along(porter,0.)*(path.size()-1)
					if path.back()==k.x:d=path.size()-1-d
					if d<=.45:assert(spots[k]==1.)
					visited+=1
			if b.has("errand"):
				# Settlers II: the log goes down at the lodge's flag.
				var step:=Porter.job(sim,lodge,0.)
				if last!=Vector2.INF:assert(last.distance_to(step.pos)<G.EDGE/G.EDGE_TICKS*1.5,str([last,step.pos]))
				last=step.pos
				if b.errand.lay==3:
					assert(step.pos.distance_to(rack)<34.)
					trail.stacked=true
				if b.errand.leg==Porter.Step.Leg.HOME and not b.errand.lay and not trail.has("back"):
					trail.back=true
					await frame("return%d"%culture)
				continue
			if not b.has("harvest"):
				# Indoors, and the door stays shut.
				if b.output:
					sim.advance()
					assert(Doors.visit(sim,lodge,0.,culture_gate)==0. and Doors.visit(sim,lodge,.7,culture_gate)==0.)
					break
				continue
			var tree := Walk.root(sim.s,b.harvest.tree)
			var shot := Walk.job(sim,lodge,tree,0)
			var opening := Doors.visit(sim,lodge,0,culture_gate)
			if last==Vector2.INF:
				assert(shot.pos==entrance and Doors.visit(sim,lodge,.6,culture_gate)>0)
			if last!=Vector2.INF:
				# One flat edge in 20 GF (64 px in 10/3 ticks), a little
				# more where the drawn path rounds a corner.
				assert(last.distance_to(shot.pos)<G.EDGE/G.EDGE_TICKS*sim.rate("lodge")*1.5,str([last,shot.pos,shot.phase]))
			last=shot.pos
			if shot.phase==Wood.Phase.LEAVE and opening>.7 and not trail.has("out"):
				trail.out=true
				await frame("leaving%d"%culture)
			if shot.phase==Wood.Phase.CUT:
				assert(opening==0)
		assert(trail.size()==3 and last.distance_to(entrance)<G.EDGE/G.EDGE_TICKS and b.output==1,
			str([culture,trail,last,entrance,b.output,last.distance_to(entrance)]))
	assert(visited>10)
	print("PASS %d doors, %d carrier approaches, walk from the sill, deposit at the flag and return"%[Doors.Leaves.ROWS,visited])
	await finish()
