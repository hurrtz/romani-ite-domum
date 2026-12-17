extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Drill=preload("drill.gd")
const Craft=Drill.Craft
const Sheet=Drill.Sheet
const Pen=Drill.Pen
const Sound=preload("../audio/work.gd")
const Watch=preload("watch.gd")
const Errands=preload("errands.gd")

func range_marks(n:int) -> void:
	# Check the actual tip on each ring on contact, including the bull.
	var board:Vector2=Pen.Measurements.TARGETS[n]
	var image:Image=Pen.Frames.texture(Sheet,n*Sheet.PER_BANK).get_image()
	for k in 3:
		var frame:=Craft.source("barracks",n,Sheet.CUES[k*2+1][1])
		var target:Vector2=board-Sheet.LINE+Sheet.RINGS[k]
		var point:=Sheet.PIVOT+target*Sheet.DENSITY
		var bounds:=Pen.Frames.bounds(Sheet,frame)
		assert(bounds.has_point(point))
		var pos:=Vector2i(Pen.Frames.origin(Sheet,frame)+point-bounds.position)
		assert(image.get_pixelv(pos).to_html(false)=="6a2f2c",str([n,k,pos,image.get_pixelv(pos)]))

func check_exit(sim,cell:int) -> int:
	var b:Dictionary=sim.s.sites[cell]
	var span:float=sim.work_seconds(b)
	var sill:=G.pos(cell)+Drill.Doors.entry(sim.s,cell)
	var p:=G.pos(cell)+Craft.station("barracks",sim.s.culture,b.facing,18,Sheet.LEAVING-1)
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
	assert(steps>15 and inside==19)
	b.progress=0.
	var identities:Array=b.crew.duplicate()
	for j in 3:
		var member:Dictionary=sim.s.people[identities[j]]
		var role:=Errands.role("barracks",j,Errands.Workers.SHOP)
		assert(G.pos(cell)+Craft.station("barracks",sim.s.culture,b.facing,role)==Errands.locate(sim.s,member,0.))
	var heard:=[]
	for k in 220:
		var old:float=b.progress
		sim.work(cell)
		assert(b.output==int(k==219))
		var id:=Sound.work(sim,cell,old)
		if not id:continue
		var cue:Array=Sheet.CUES[heard.size()]
		heard.append(id)
		assert(cue[0]==id and absf(span*cue[1]-b.progress)<sim.STEP+.001)
		var pin:Vector2=Pen.Measurements.TARGETS[sim.s.culture]
		if id=="bow":pin=Sheet.LINE+Sheet.RELEASE
		if id=="shield":pin=Sheet.LINE+Sheet.IMPACT
		assert(Sound.source_point(sim,cell,id)==G.pos(cell)+pin*Craft.axis("barracks",sim.s.culture,b.facing))
	assert(heard==["bow","straw","bow","straw","bow","straw","shield","shield","shield"])
	var g:Dictionary=sim.s.guards.back()
	assert(g.resident==identities[2] and Watch.road(sim.s,g,0.)==sill)
	assert(g.path.front()==cell and g.path.back()==G.HOME)
	return steps

func run() -> void:
	start()
	var steps:=0
	for n in 4:
		range_marks(n)
		for i in 4:
			var sim=game.Sim.new()
			sim.begin(144,"village",n)
			var cell:=Shift.fit(sim,"barracks",G.STEPS[i])
			var b:Dictionary=sim.s.sites[cell]
			var label:="drill-%d-%d"%[n,i]
			game.replace_game(sim,G.pos(cell)+Vector2(0,-16),3.2)
			game.set_speed(0)
			game.hidden_ui=true
			game.selected=cell
			var axis:=Pen.direction(n,b.kind,b.facing)
			assert(Craft.axis("barracks",n,b.facing)==axis)
			for stage in [0,5,7]:
				var instant:float=Sheet.CUES[stage][1]
				b.progress=sim.work_seconds(b)*instant
				await frame(label+"-beat"+str(stage))
				if DisplayServer.get_name()=="headless":continue
				var feet:Dictionary=game.world.life.staff.feet
				var pose:=Craft.source("barracks",0,instant)
				for role in [11,18,19]:
					var key:=Vector3i(cell,role,Errands.Workers.SHOP)
					assert(feet[key]==G.pos(cell)+Craft.station("barracks",n,b.facing,role,pose))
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
	print("PASS three target contacts, two trainers and one trainee, %d walking samples and 16 guard departures"%steps)
	await finish()
