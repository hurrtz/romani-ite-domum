extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Drill=preload("drill.gd")
const Craft=Drill.Craft
const Archery=Craft.ARCHERY
const Pen=Drill.Pen
const Sound=preload("../audio/work.gd")
const Watch=preload("watch.gd")
const Errands=preload("errands.gd")
# One lattice step for each of the four drawn walls. The art is placed by
# the wall, G.side(step), never by the lattice step itself.
const WALL_STEPS:=[G.FAN[0],G.FAN[2],G.FAN[4],G.FAN[5]]

func range_marks(n:int) -> void:
	# Check the actual tip on each ring on contact, including the bull.
	var board:Vector2=Pen.Measurements.TARGETS[n]
	var image:Image=Pen.Frames.texture(Archery,n*Archery.PER_BANK).get_image()
	for k in Archery.RINGS.size():
		var frame:=Craft.source("barracks",n,Archery.CUES[k*2+1][1])
		var target:Vector2=board-Archery.LINE+Archery.RINGS[k]
		var point:=Archery.PIVOT+target*Archery.DENSITY
		var bounds:=Pen.Frames.bounds(Archery,frame)
		assert(bounds.has_point(point))
		var pos:=Vector2i(Pen.Frames.origin(Archery,frame)+point-bounds.position)
		assert(image.get_pixelv(pos).to_html(false)=="6a2f2c",str([n,k,pos,image.get_pixelv(pos)]))

func check_exit(sim,cell:int) -> int:
	var b:Dictionary=sim.s.sites[cell]
	var sheet=Craft.training(b)
	var bow:bool=sheet==Archery
	var span:float=sim.work_seconds(b)
	var sill:=G.pos(cell)+Drill.Doors.entry(sim.s,cell)
	var side:=G.side(b.facing,0)
	var p:=G.pos(cell)+Craft.station("barracks",sim.s.culture,side,18,sheet.LEAVING-1,b)
	var steps:=0
	var inside:=0
	for i in range(18*60,22*60+1):
		var pose:=Drill.route(sim.s,cell,i/60.,span)
		if not pose:continue
		assert(pose.point.distance_to(p)<=Drill.Rounds.PACE/60.+.001)
		p=pose.point
		if pose.walking:steps+=1
		if pose.inside:
			assert(p==sill and pose.gate==1.)
			inside+=1
	# The Settlers II pace crosses the yard in about nine frames at 60 Hz.
	assert(steps>6 and inside==19,str([steps,inside,Drill.Rounds.PACE]))
	b.progress=0.
	var identities:Array=b.crew.duplicate()
	for j in 2:
		var member:Dictionary=sim.s.people[identities[j]]
		var role:=Errands.role("barracks",j,Errands.Workers.SHOP)
		assert(G.pos(cell)+Craft.station("barracks",sim.s.culture,side,role,1,b)==Errands.locate(sim.s,member,0.))
	var heard:=[]
	for k in 220:
		var old:float=b.progress
		sim.work(cell)
		assert(b.output==int(k==219))
		var id:=Sound.work(sim,cell,old)
		if not id:continue
		var cue:Array=sheet.CUES[heard.size()]
		heard.append(id)
		assert(cue[0]==id and absf(span*cue[1]-b.progress)<sim.STEP+.001)
		var pin:Vector2=Pen.Measurements.TARGETS[sim.s.culture]
		if id=="bow":pin=sheet.LINE+sheet.RELEASE
		if id=="shield":pin=sheet.LINE+sheet.IMPACT
		assert(Sound.source_point(sim,cell,id)==G.pos(cell)+pin*Craft.axis("barracks",sim.s.culture,side))
	if bow:
		assert(heard.size()==12)
		for index in 6:assert(heard.slice(index*2,index*2+2)==["bow","straw"])
	else:assert(heard.size()==7 and heard.count("shield")==7)
	var g:Dictionary=sim.s.guards.back()
	assert((g.arm=="longbow")==bow)
	assert(g.resident==identities[1] and Watch.road(sim.s,g,0.)==sill)
	assert(g.path.front()==cell and g.path.back()==G.HOME)
	return steps

func run() -> void:
	start()
	var steps:=0
	for n in 4:
		range_marks(n)
		for visit in 8:
			var i:=visit%4
			var sim=game.Sim.new()
			sim.begin(144,"village",n)
			# Settlers II: recruits only fill empty beds of the watch, and the
			# village has none beyond the Hall's four guards. Add a fort.
			var fort:=-1
			for plot in G.near(G.HOME,8.):
				if fort<0 and sim.can_build(plot,"fort")=="":fort=plot
			assert(fort>=0)
			sim.put(fort,"fort",true)
			sim.reindex()
			var cell:=Shift.fit(sim,"barracks",WALL_STEPS[i],"longbow" if visit>=4 else "sword")
			var b:Dictionary=sim.s.sites[cell]
			var sheet=Craft.training(b)
			var label:="%s-%d-%d"%["range" if visit>=4 else "drill",n,i]
			assert(sheet.PER_BANK==Drill.Sheet.PER_BANK and sheet.LEAVING==Drill.Sheet.LEAVING)
			game.replace_game(sim,G.pos(cell)+Vector2(0,-16),3.2)
			game.set_speed(0)
			game.hidden_ui=true
			game.selected=cell
			var side:=G.side(b.facing,0)
			assert(side==G.AXES[i])
			var axis:=Pen.direction(n,b.kind,side)
			assert(Craft.axis("barracks",n,side)==axis)
			for stage in [0,3,sheet.CUES.size()-1]:
				var instant:float=sheet.CUES[stage][1]
				b.progress=sim.work_seconds(b)*instant
				await frame(label+"-beat"+str(stage))
				if DisplayServer.get_name()=="headless":continue
				var feet:Dictionary=game.world.life.staff.feet
				var pose:=Craft.source("barracks",0,instant)
				for role in [11,18]:
					var key:=Vector3i(cell,role,Errands.Workers.SHOP)
					assert(feet[key]==G.pos(cell)+Craft.station("barracks",n,side,role,pose,b))
				for id in b.crew:assert(not game.world.life.walkers.has(id))
			b.progress=21.52
			await frame(label+"-walk")
			var trainee:=Vector3i(cell,18,Errands.Workers.SHOP)
			if DisplayServer.get_name()!="headless":
				assert(game.world.life.staff.feet[trainee]==Drill.route(sim.s,cell,21.52,22.).point)
			b.progress=21.89
			await frame(label+"-sill")
			if DisplayServer.get_name()!="headless":assert(not game.world.life.staff.feet.has(trainee))
			if i==n:
				game.reset_tools()
				b.progress=20.74 if i>=2 else 4.82
				await frame(label+"-pause")
				await restore_shot(label+"-pause",label+"-saved")
			steps+=check_exit(sim,cell)
	print("PASS six arrows, seven shield strikes, one instructor and one trainee, %d walking samples and 32 guard departures"%steps)
	await finish()
