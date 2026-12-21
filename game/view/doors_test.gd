extends "../tests/play_scene.gd"

const Doors = preload("doors.gd")
const Walk = preload("forestry.gd")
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
		if kind=="well":continue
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
	var home:=G.at(-2,2)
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
			if not b.has("harvest"):
				if b.output:
					break
				continue
			var tree := Walk.root(sim.s,b.harvest.tree)
			var shot := Walk.job(sim,lodge,tree,0)
			var opening := Doors.visit(sim,lodge,0,culture_gate)
			if last==Vector2.INF:
				assert(shot.pos==entrance and opening>0)
			if last!=Vector2.INF:
				# One flat edge in 20 GF (64 px in 10/3 ticks), a little
				# more where the drawn path rounds a corner.
				assert(last.distance_to(shot.pos)<G.EDGE/G.EDGE_TICKS*sim.rate("lodge")*1.5,str([last,shot.pos,shot.phase]))
			last=shot.pos
			if shot.phase==Wood.Phase.LEAVE and opening==1 and not trail.has("out"):
				trail.out=true
				await frame("leaving%d"%culture)
			if shot.phase==Wood.Phase.CUT:
				assert(opening==0)
			if shot.phase==Wood.Phase.STORE:
				assert(Vector2(shot.handoff.x,shot.handoff.y)==Walk.load_at(rack,b.output,Doors.landing(sim.s,lodge).sign()))
				if shot.fraction<=.24:
					assert(shot.pos==rack)
					trail.stacked=true
				if shot.fraction>=.6 and not trail.has("back"):
					trail.back=true
					await frame("return%d"%culture)
		assert(trail.size()==3 and last.distance_to(entrance)<3 and b.output==1,
			str([culture,trail,last,entrance,b.output,last.distance_to(entrance)]))
		# A household cannot sit down to eat if everyone is outside.
		# Start the meal on a quiet shore without open jobs.
		sim.begin(144,"shore",culture)
		sim.s.sites[sim.of_kind("terrace")].paused=true
		assert(sim.pave(G.at(0,1),G.at(-2,1))=="")
		sim.put(home,"house",true)
		sim.reindex()
		game.center=G.pos(home)-Vector2(0,20)
		game.selected=home
		game.close_up=true
		var house:Dictionary=sim.s.sites[home]
		var gate:=Doors.place(culture,"house")
		assert(Doors.visit(sim,home,0,gate)==0)
		house.stock.meat=1
		sim.work(home)
		for t in 17:
			if t in [0,2,4,8,11,15]:
				await frame("supper%d-%d"%[culture,t])
			if t==2:
				var leaf := Doors.visit(sim,home,0,gate)
				assert(leaf>0 and leaf<1)
				game.reset_tools()
				await frame("ajar%d"%culture)
				await restore_shot("ajar%d"%culture,"swing%d"%culture)
				sim=game.sim
				game.act("inspect/"+str(home))
				game.act("watch")
				assert(game.close_up and game.selected==home)
			if t==4:
				assert(Doors.visit(sim,home,0,gate)==1)
			sim.advance()
		assert(Doors.visit(sim,home,0,gate)==0)
		game.reset_tools()
		await frame("seated%d"%culture)
		await restore_shot("seated%d"%culture,"restored%d"%culture)
	assert(visited>10)
	print("PASS %d doors, %d carrier approaches, walk from the sill, deposit at the flag and return before supper"%[Doors.Leaves.ROWS,visited])
	await finish()
