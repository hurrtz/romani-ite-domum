extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Life=preload("life.gd")
const Errands=preload("errands.gd")
const Settlement=preload("../storage/settlement.gd")
const TASK:=Errands.Residents.Field.TASK
# The step bound was set for a 7.1 px a tick yard walk; everyone now
# walks at the one Settlers II pace.
const PACE:=preload("../core/approach.gd").DISTANCE_PER_TICK/7.1

func assign(sim,kind:String,n:int) -> int:
	sim.begin(144,"village",n)
	var cell:=Shift.fit(sim,kind,G.STEPS[n])
	var b:Dictionary=sim.s.sites[cell]
	for i in 200:
		sim.work(cell)
		Shift.step(sim)
		if b.has(TASK[kind]):return cell
	assert(false,kind+str(n))
	return -1

var samples:=0
var checks:=0
var reversals:=0
var doors:=0
var peak:=0.

func walk(sim,p:Dictionary,turn:=false) -> void:
	var cell:int=p.site
	var gate:=G.pos(cell)+Errands.Doors.entry(sim.s,cell)
	var crossed:=false
	var reversed:=false
	# A worker released on his way in may already stand at the gate.
	if Errands.locate(sim.s,p,0.).distance_to(gate)<.5:crossed=true
	for tick in 460:
		if p.phase in ["ready","idle"]:break
		if turn and not reversed and p.phase=="out" and p.position>p.path.size()-1.36:
			var spot:=Errands.locate(sim.s,p,0.)
			sim.Assignments.release(sim,sim.s.sites[cell])
			assert(p.phase=="back" and Errands.locate(sim.s,p,0.).distance_to(spot)<.002)
			reversed=true
			reversals+=1
		var prev:=Errands.locate(sim.s,p,0.)
		var away:bool=p.phase=="back" and p.path.front()==cell and p.position<1.
		var toward:bool=p.phase=="out" and p.position>=p.path.size()-2
		if away or toward:
			assert(p.has("outing"))
			for k in range(1,7):
				var point:=Errands.locate(sim.s,p,k/6.)
				peak=maxf(peak,prev.distance_to(point))
				assert(point.distance_to(prev)<1.21*PACE,str([tick,p,point,prev]))
				if point==gate:crossed=true
				prev=point
				samples+=1
		Shift.step(sim)
		if away or toward:
			var after:=Errands.locate(sim.s,p,0.)
			assert(prev.distance_to(after)<.002,str([prev,after,p]))
	assert(p.phase in ["ready","idle"] and not p.has("outing"))
	assert(crossed and turn==reversed)
	doors+=1

func validate(sim,p:Dictionary) -> void:
	assert(Settlement.valid(sim.s))
	var record:Dictionary=p.outing
	for bad in [3,{},{"trail":false},{"trail":[p.site]}, {"trail":[p.site,p.site]},
		{"trail":[p.site,p.site+2]},{"trail":[p.site,G.HOME]},
		{"trail":[p.site,"near"]},{"trail":record.trail,"turns":99},
		{"trail":record.trail,"animal":-1}]:
		p.outing=bad
		assert(not Settlement.valid(sim.s),str([p.kind,bad]))
	p.erase("outing")
	assert(Settlement.valid(sim.s))
	p.outing=record

func pause(kind:String,n:int,stage:int,mode:String) -> void:
	var sim=game.Sim.new()
	var cell:=assign(sim,kind,n)
	var b:Dictionary=sim.s.sites[cell]
	var task:Dictionary=b[TASK[kind]]
	var trail:Array=task.trail
	var times:Array=Errands.Residents.Field.CLOCK[kind].times(task)
	var first:float=times[stage-1] if stage else 0.
	var take:=lerpf(first,times[stage],.56)
	while b.progress<take:
		Shift.step(sim)
		sim.work(cell)
	var id:int=b.crew[0]
	var worker:Dictionary=sim.s.people[id]
	var before:Vector2=Life.field(sim,cell,0.).pos
	var progress:float=b.progress
	var last:int=Errands.Residents.Field.CLOCK[kind].LABELS.size()-1
	var shot:bool=mode=="pause" and stage==mini(n+1,last)
	var label:="%s-%d"%[kind,n]
	assert(Errands.Doors.entry(sim.s,cell)==Errands.Way.entry(sim.s,cell))
	if shot:
		game.replace_game(sim,before+Vector2(12,-23),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		await frame(label+"-working")
	match mode:
		"pause":
			# Settlers II: a pause keeps the worker at his task. Only a
			# release, as when the building is given up, sends him back.
			b.paused=true
			sim.Assignments.hire(sim,sim.Hiring.new(sim.s))
			assert(b.crew==[id] and worker.phase not in ["back","idle"] and b.progress==progress)
			b.paused=false
			sim.Assignments.release(sim,b)
		"retire":assert(sim.retire(cell)=="")
	assert(worker.phase=="back")
	var after:=Errands.locate(sim.s,worker,0.)
	assert(before.distance_to(after)<.002,str([kind,n,stage,before,after,before.distance_to(after)]))
	assert(sim.field_trips().values().has(trail))
	checks+=1
	if shot:
		validate(sim,worker)
		for tick in 3:Shift.step(sim)
		await frame(label)
		await restore_shot(label,label+"-restored")
		sim=game.sim
		b=sim.s.sites[cell]
		worker=sim.s.people[id]
	walk(sim,worker)
	assert(worker.phase=="idle" and not worker.has("work_at"))
	if mode!="pause":
		assert(not sim.field_trips().values().has(trail))
		return
	if shot:await frame(label+"-vacant")
	assert(b.progress==progress)
	if stage==1:
		assert(sim.Assignments.offer(sim,sim.Hiring.new(sim.s),cell,b))
		walk(sim,sim.s.people[b.crew[0]],true)
	assert(sim.Assignments.offer(sim,sim.Hiring.new(sim.s),cell,b))
	var next:Dictionary=sim.s.people[b.crew[0]]
	walk(sim,next)
	assert(sim.Assignments.ready(b) and next.site==cell and next.phase=="ready" and next.tool and next.trade==next.role)
	assert(Life.field(sim,cell,0.).pos.distance_to(before)<.002)
	if shot:await frame(label+"-working-again")
	for tick in 700:
		if b.output and not b.has("errand") and not b.has(TASK[kind]):break
		if b.has("errand"):sim.carry_out(cell)
		else:sim.work(cell)
	assert(b.progress==0. and b.output>0 and not b.has("errand"),str([kind,n,stage,b]))

func run() -> void:
	start()
	for kind in ["quarry","hunter","lodge","forester"]:
		for n in 4:
			for stage in Errands.Residents.Field.CLOCK[kind].LABELS.size():await pause(kind,n,stage,"pause")
			await pause(kind,n,1,"retire")
	print("PASS %d field interruptions, %d reversals, %d door walks, %d foot positions, %.2f maximum step and exact reloads"%[checks,reversals,doors,samples,peak])
	await finish()
