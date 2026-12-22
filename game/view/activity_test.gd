extends SceneTree

const Shift=preload("../tests/shift.gd")
const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Forestry = preload("forestry.gd")
const Activity = preload("activity.gd")
const Doorstep = preload("doorstep.gd")
const Life = preload("life.gd")

# Everyone who works on the land can be seen there, whatever the trade.
func abroad() -> void:
	for kind in Activity.Field.TASK:
		var sim:=Sim.new()
		sim.begin(144,"village")
		var cell:int=sim.of_kind(kind)
		if cell<0:cell=Shift.fit(sim,kind,G.STEPS[1])
		var b:Dictionary=sim.s.sites[cell]
		var seen:=0
		for i in 900:
			if b.has(Activity.Field.TASK[kind]):
				var act:=Life.field(sim,cell,0.)
				assert(act and act.has("pos"),kind)
				if act.visible:
					seen+=1
					assert(act.pos.distance_to(G.pos(cell))<G.EDGE*24.,str([kind,act.pos]))
			if seen>=20:break
			sim.advance()
		assert(seen>=20,str([kind,seen,b]))

func _init() -> void:
	abroad()
	var sim := Sim.new()
	sim.begin(144,"village")
	for cell in sim.s.sites:
		var b: Dictionary = sim.s.sites[cell]
		if not Activity.WORKERS.has(b.kind):
			continue
		assert(not sim.producing(cell))
		Shift.staff(sim,cell)
		assert(not Activity.out(sim,cell))
		# What lies inside goes to the flag before the first shift.
		assert(Shift.until(sim,func():return not b.has("errand") and sim.finished_good(cell)=="",400))
		# Out on a shift at a randomly chosen face.
		b.rest_until=sim.s.tick
		for i in 60:
			if Activity.out(sim,cell):break
			sim.work(cell)
		assert(Activity.out(sim,cell),b.kind)
		var task:Dictionary=b[Activity.Field.TASK[b.kind]]
		var ends:Array=Activity.Field.CLOCK[b.kind].times(task)
		b.progress=0.
		var departure := Activity.worker(sim,cell,0)
		var door:=G.pos(cell)+Forestry.Doors.entry(sim.s,cell)
		assert(not departure.visible and departure.pos.distance_to(door)<.01)
		b.progress=(ends[0]+ends[1])/2.
		var work := Activity.worker(sim,cell,0)
		assert(work.visible and work.stage==Activity.Stage.WORK)
		assert(work.pos.distance_to(Forestry.Lens.pos(task.trail.back()))<34.)
		b.progress = ends[2]-.001
		var back := Activity.worker(sim,cell,0)
		assert(back.pos.distance_to(Forestry.Lens.pos(sim.front(cell)))<34. and back.walk<.01)
		# On hold, the figure stands still between two ticks.
		b.paused = true
		assert(not sim.producing(cell) and Activity.worker(sim,cell,.9)==Activity.worker(sim,cell,0.))
	var lodge := sim.of_kind("lodge")
	var b: Dictionary = sim.s.sites[lodge]
	assert(Shift.until(sim,func():return b.has("harvest"),300))
	var origin := G.pos(lodge)+Forestry.Doors.landing(sim.s,lodge)
	var doorway := G.pos(lodge)+Forestry.Doors.entry(sim.s,lodge)
	var tree := G.pos(b.harvest.tree)
	var leave := Forestry.job(sim,lodge,tree,0)
	assert(leave.phase == sim.Woodland.Phase.LEAVE and leave.pos.distance_to(doorway)<12 and doorway!=origin)
	assert(origin.distance_to(G.pos(sim.front(lodge)))<27)
	var stages:=sim.Woodland.times(b.harvest)
	b.progress=stages[sim.Woodland.Phase.FALL]+.5
	var trim := Forestry.job(sim,lodge,tree,0)
	assert(trim.phase == sim.Woodland.Phase.TRIM and trim.pose == 3)
	b.progress=stages[sim.Woodland.Phase.TRIM]+.6
	var carry := Forestry.job(sim,lodge,tree,0)
	assert(carry.phase==sim.Woodland.Phase.HAUL and carry.pose==Forestry.Pen.Pose.LADEN)
	# Settlers II: the way home ends at the flag, where the log goes down.
	b.progress = sim.work_seconds(b)-.001
	var arrival:=Forestry.job(sim,lodge,tree,0)
	assert(arrival.pos.distance_to(Forestry.Lens.pos(sim.front(lodge)))<34.)
	while b.has("harvest"):sim.advance()
	assert(b.has("errand") and Doorstep.job(sim,lodge,0.).pos.distance_to(arrival.pos)<.5,str([b.errand,Doorstep.job(sim,lodge,0.).pos,arrival.pos]))
	while b.has("errand"):sim.advance()
	assert(b.stock.get("log",0)==0)
	var shore := G.at(4,2)
	sim.s.last_sailing = 100
	var docked := Activity.sailing(sim,shore,10)
	var away := Activity.sailing(sim,shore,15)
	var next := Activity.sailing(sim,shore,20)
	assert(docked[3] == 1 and away[3] == 0 and next[3] == 1)
	assert(docked[2].distance_to(away[2]) > 120)
	sim.put(shore,"yard",true)
	assert(Activity.skylark(sim,shore,10).is_empty())
	sim.s.ribbon = true
	sim.s.sites[shore].stage = 1
	var hull := Activity.skylark(sim,shore,10)
	assert(hull[3] == 1 and hull[5] == 1.0)
	sim.s.sites[shore].stage = 3
	sim.s.launch_tick = 100
	var sailing := Activity.skylark(sim,shore,25)
	assert(sailing[2].distance_to(hull[2]) > 120 and sailing[5] < 1)
	assert(Activity.skylark(sim,shore,33).is_empty())
	for seed_value in [0,9,118,144,431,10833]:
		sim.begin(seed_value,"village")
		for cell in sim.s.land:
			if sim.s.land[cell] != "" or not G.coast(sim.s.land,cell):
				continue
			var lane := Activity.channel(sim,cell)
			for j in 17:
				for offset in [-48,0,48]:
					var p := lane[0] + lane[1]*j/16.0 + Vector2(offset,0)
					assert(G.elevation(G.unproject(p),seed_value) < -0.1)
	print("PASS workshop activity, gathering cycle, hull clearance and ship departures")
	quit()
