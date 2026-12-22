extends "../tests/play_scene.gd"

# One shift of the stonemason, seen: out of the door, along the points,
# four blows at the seam, home with the block and down with it beside the
# flag. No crane and no rack. The same even pace on every way, and the
# door rests while the stonemason rests.
const Shift=preload("../tests/shift.gd")
const Activity=preload("activity.gd")
const Life=preload("life.gd")
const Quarry=Activity.Quarry
const Doorstep=Activity.Field.Way
const Pen=Quarry.Pen
const Sounds=preload("../audio/work.gd")
const FRAMES:=6

var aim:=0
var peak:=0.
var shifts:=0

# Follow one shift from door to door in six frames a tick.
func inspect_shift(sim,cell:int,label:="") -> void:
	var site:Dictionary=sim.s.sites[cell]
	site.rest_until=sim.s.tick
	assert(sim.Granite.begin(sim,cell))
	var face:int=site.cutting.trail[-1]
	assert(Sounds.source_point(sim,cell,"granite")==G.pos(face))
	var door:=G.pos(cell)+Life.Doors.entry(sim.s,cell)
	var last:=door
	var hits:=0
	var laid:=false
	var seen:={}
	var made:int=site.output
	for tick in 900:
		var before:float=site.progress
		if site.has("errand"):sim.carry_out(cell)
		else:sim.work(cell)
		if site.output>made and not site.has("errand"):break
		var fx:String=Sounds.work(sim,cell,before)
		assert(fx=="" or fx=="granite",fx)
		if fx:hits+=1
		for i in FRAMES:
			var alpha:=i/float(FRAMES)
			var act:=Life.field(sim,cell,alpha)
			if act.is_empty() or not act.visible:continue
			var step:=last.distance_to(act.pos)
			if tick:peak=maxf(peak,step)
			# The first tick is walked behind the door leaf. A people known
			# for its stone does the whole shift faster, the walk included.
			var allowed:float=Doorstep.DISTANCE_PER_TICK/(FRAMES if tick else 1)*1.08*sim.rate("quarry")
			assert(step<=allowed,str([label,tick,i,step,last,act.pos]))
			last=act.pos
			if site.has("errand"):
				if site.errand.lay and not laid:
					laid=true
					var q:Dictionary=sim.s.freight[site.errand.order]
					assert(q.good=="stone" and q.has("slot") and q.path[q.cursor]==sim.front(cell))
					assert(act.pos.distance_to(G.pos(sim.front(cell)))<34.)
				continue
			if not label:continue
			var key:="%d-%d"%[act.stage,mini(1,int(act.fraction*2))]
			if seen.has(key):continue
			seen[key]=true
			game.center=act.pos-Vector2(0,18)
			await frame(label+key)
		if site.has("errand"):continue
		var act:=Activity.worker(sim,cell,0.)
		if act.stage==Activity.Stage.HOME:assert(act.good=="stone" and act.pose==Pen.Pose.LADEN)
		elif act.pose==Pen.Pose.STRIKE:
			var delta:Vector2=G.pos(face)-act.pos
			assert(delta.x*act.facing.x>0)
			# The point of the pick lands on the rock, and only with the blow.
			var side:=int(act.facing.x)
			var hit:=roundi(Quarry.Granite.IMPACT*Quarry.STEPS)
			assert(Quarry.point(act.pos,hit,side,Pen.Frames.SMALL).distance_to(G.pos(face))<2.)
			assert(Quarry.point(act.pos,hit-4,side,Pen.Frames.SMALL).distance_to(G.pos(face))>12.)
			aim+=1
	assert(hits==sim.Granite.STROKES and laid and site.output==made+1,str([hits,laid,site.output]))
	assert(site.stock.get("stone",0)==0 and last.distance_to(door)<Doorstep.DISTANCE_PER_TICK/FRAMES*1.02,str([last,door]))
	shifts+=1

# While the stonemason rests indoors, nobody is seen and the door is shut.
func resting(sim,cell:int) -> void:
	var site:Dictionary=sim.s.sites[cell]
	assert(not site.has("errand") and not site.has("cutting") and site.rest_until>sim.s.tick)
	var open:=1.
	# It swings to behind them once and then stays shut.
	for tick in 8:
		for i in FRAMES:
			assert(Life.field(sim,cell,i/float(FRAMES)).is_empty())
			var level:=Life.Doors.visit(sim,cell,i/float(FRAMES),Vector3i.ZERO)
			assert(level<=open and (level==0. or not tick),str([tick,i,level,open]))
			open=level
		Shift.step(sim)

# A quarry with its door on this side and granite within reach.
func open_quarry(nation:int,side:int) -> Array:
	var sim=game.Sim.new()
	sim.begin(144,"village",nation)
	for cell in G.near(G.HOME,9.):
		if sim.can_build(cell,"quarry",true,side)!="" or sim.gathering_routes(cell,"quarry").is_empty():continue
		assert(sim.build(cell,"quarry",true,side)=="")
		var site:Dictionary=sim.s.sites[cell]
		if site.facing!=side:continue
		site.ready=true
		sim.reindex()
		Shift.staff(sim,cell)
		return [sim,cell]
	return []

func run() -> void:
	start()
	var sides:={}
	for nation in game.Sim.Communities.NAMES.size():
		for side in G.STEPS:
			var found:=open_quarry(nation,side)
			if found.is_empty():continue
			sides[side]=true
			await inspect_shift(found[0],found[1])
			resting(found[0],found[1])
		var sim=game.Sim.new()
		sim.begin(144,"village",nation)
		var cell:int=sim.of_kind("quarry")
		var site:Dictionary=sim.s.sites[cell]
		Shift.staff(sim,cell)
		assert(Shift.until(sim,func():return sim.amount(cell,"stone")==0 and not site.has("errand") and not site.has("cutting"),900))
		game.replace_game(sim,G.pos(cell)+Vector2(12,-20),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		await inspect_shift(sim,cell,"stone%d-"%nation)
		site.rest_until=sim.s.tick
		assert(Shift.until(sim,func():return site.has("cutting") and sim.Granite.phase(site.cutting,site.progress)==1,900))
		site.paused=true
		assert(Activity.worker(sim,cell,0.)==Activity.worker(sim,cell,.91))
		game.center=Activity.worker(sim,cell,0.).pos-Vector2(0,18)
		await frame("held"+str(nation))
		await restore_shot("held"+str(nation),"held-again"+str(nation))
	print("Aim %d, shifts %d, doors %d, feet %.2f a frame"%[aim,shifts,sides.size(),peak])
	assert(aim>200 and shifts>=20 and sides.size()==G.STEPS.size())
	print("PASS stonemasons face the seam, four blows, one even pace out and home, the block set down at the flag, the door shut while they rest")
	await finish()
