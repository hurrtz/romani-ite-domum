extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Errands=preload("errands.gd")
const Craft=Errands.Workshop.Craft
const Drill=preload("drill.gd")
const Settlement=preload("../storage/settlement.gd")
var exits:=0
var restarts:=0

# Read the working feet independently of the return path. On a pause
# the next resident inherits the same work, even after the first is home.
func place(sim,cell:int,person:Dictionary,ratio:float) -> Vector2:
	var site:Dictionary=sim.s.sites[cell]
	var role:=Errands.role(site.kind,person.seat,Errands.Workers.SHOP)
	# The point of the drawing that belongs to this share of the work.
	ratio=Craft.Batches.sheet(site.kind,ratio)
	if Craft.hidden(site.kind,sim.s.culture):return G.pos(cell)+Errands.Doors.entry(sim.s,cell)
	var index:=maxi(1,Craft.source(site.kind,0,ratio))
	if site.kind=="barracks" and role==Drill.ROLE and index>=Drill.Sheet.LEAVING:
		var span:float=sim.work_seconds(site)
		return Drill.route(sim.s,cell,ratio*span,span).point
	# Six facings share the four drawn walls of the yard.
	return G.pos(cell)+Craft.station(site.kind,sim.s.culture,G.side(site.facing,0),role,index)

func at_departure(sim,cell:int,team:Array,ratio:float) -> void:
	for id in team:
		var p:Dictionary=sim.s.people[id]
		if p.phase=="watch":
			assert(ratio==1. and not p.has("work_at"))
			continue
		assert(p.phase=="back" and p.position==0. and p.path.front()==cell)
		var old:=place(sim,cell,p,ratio)
		assert(Errands.locate(sim.s,p,0.)==old,str([p.kind,p.seat,old,Errands.locate(sim.s,p,0.)]))
		exits+=1

func validate(sim,id:int) -> void:
	var worker:Dictionary=sim.s.people[id]
	var phase:float=worker.work_at
	assert(Settlement.valid(sim.s))
	for bad in [-.5,0.,1.5,1,NAN,INF,false]:
		worker.work_at=bad
		assert(not Settlement.valid(sim.s))
	worker.erase("work_at")
	assert(Settlement.valid(sim.s))
	worker.work_at=phase

func exercise(kind:String,n:int) -> void:
	var sim=game.Sim.new()
	var options:Dictionary=sim.Options.STANDARD.duplicate()
	if kind in sim.Book.COASTAL:
		options.size=0
		options.landscape=1
	sim.begin(144,"village",n,options)
	var cell:=Shift.fit(sim,kind,G.STEPS[n])
	var b:Dictionary=sim.s.sites[cell]
	if kind=="factor":
		assert(sim.commission(cell,0,true)=="")
		b.stock=sim.needs(b).duplicate()
	if kind=="stall":
		assert(sim.Surplus.list_goods(sim,cell,"hide",16)=="")
		b.sale.pair=true
		b.stock=sim.needs(b).duplicate()
	var crew:Array=b.crew.duplicate()
	var span:float=sim.work_seconds(b)
	var phase:float=[.17,.54,.87,.96][n]
	b.progress=span*phase
	b.paused=true
	var label:="%s-%d"%[kind,n]
	var before:Vector2
	if kind in Craft.HELD and DisplayServer.get_name()!="headless":
		game.replace_game(sim,G.pos(cell)+Vector2(0,-12),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		await frame(label+"-working")
		var role:=Errands.role(kind,0,Errands.Workers.SHOP)
		before=game.world.life.staff.feet[Vector3i(cell,role,Errands.Workers.SHOP)]
		assert(before==place(sim,cell,sim.s.people[crew.front()],phase))
	sim.advance()
	if kind=="barracks":
		assert(b.crew==[crew.front()] and sim.s.people[crew.front()].phase=="ready")
		crew.pop_front()
	else:
		# Settlers II: a pause keeps the crew inside. Only a release, as
		# when the building is given up, sends them home.
		assert(b.crew==crew)
		sim.Assignments.release(sim,b)
		assert(not b.has("crew"))
	assert(b.progress==span*phase)
	at_departure(sim,cell,crew,phase)
	if kind in Craft.HELD or kind=="barracks":
		validate(sim,crew.front())
		game.replace_game(sim,G.pos(cell)+Vector2(0,-12),3.2)
		game.set_speed(0)
		game.hidden_ui=true
		await frame(label)
		if kind in Craft.HELD and DisplayServer.get_name()!="headless":
			assert(game.world.life.walkers[crew.front()]==before)
		await restore_shot(label,label+"-restored")
		sim=game.sim
		b=sim.s.sites[cell]
		at_departure(sim,cell,crew,phase)
	# Let the original team reach home. The receipt is for this return only.
	for k in 300:
		if crew.all(func(id):return sim.s.people[id].phase=="idle"):break
		Shift.step(sim)
	for id in crew:
		var person:Dictionary=sim.s.people[id]
		assert(person.phase=="idle" and not person.has("work_at"))
	if kind in Craft.HELD:
		var goods:Dictionary=b.stock.duplicate()
		await frame(label+"-empty")
		assert(b.progress==span*phase and b.output==0 and b.stock==goods)
		if DisplayServer.get_name()!="headless":
			for id in crew:assert(not game.world.life.walkers.has(id))
			for role in Craft.YARDS[kind].CAST:
				assert(not game.world.life.staff.feet.has(Vector3i(cell,role,Errands.Workers.SHOP)))
		await restore_shot(label+"-empty",label+"-preserved")
		sim=game.sim
		b=sim.s.sites[cell]
		assert(b.progress==span*phase and b.stock==goods)
	b.paused=false
	Shift.staff(sim,cell)
	crew=b.crew.duplicate()
	for id in crew:
		var p:Dictionary=sim.s.people[id]
		assert(Errands.locate(sim.s,p,0.)==place(sim,cell,p,phase))
		restarts+=1
	# The last piece of the batch.
	if Craft.Batches.pieces(kind)>1:b.turned=Craft.Batches.pieces(kind)-1
	b.progress=span-.001
	sim.advance()
	assert(b.output>0 and b.progress==0.,kind)
	if kind=="barracks":
		assert(b.crew==[crew.front()] and sim.s.people[crew.front()].phase=="ready")
		crew.pop_front()
	elif b.has("crew"):
		assert(sim.Assignments.needed(sim,cell,b) and sim.Assignments.ready(b) and crew==b.crew)
		for id in crew:
			var p:Dictionary=sim.s.people[id]
			assert(p.phase=="ready" and (p.role==sim.Trades.WATER or p.tool and p.trade==p.role))
			assert(Errands.locate(sim.s,p,0.)==place(sim,cell,p,1.),kind+" changed station")
		# One of them carries the goods to the flag, the others walk back
		# to where the next batch begins.
		for i in 300:
			if not b.has("errand") and crew.all(func(id):return not sim.s.people[id].has("return_step")):break
			sim.advance()
		assert(not b.has("errand"),kind)
		for id in crew:
			var p:Dictionary=sim.s.people[id]
			assert(Errands.locate(sim.s,p,0.)==place(sim,cell,p,0.))
		return
	at_departure(sim,cell,crew,1.)
	if kind=="tanner":
		# Starting a different batch cannot drag the old crew back.
		b.progress=.37*span
		at_departure(sim,cell,crew,1.)

func change_order(kind:String) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",1)
	var cell:=Shift.fit(sim,kind,G.STEPS[1])
	var b:Dictionary=sim.s.sites[cell]
	var team:Array=b.crew.duplicate()
	if kind=="factor":
		assert(sim.commission(cell,0,true)=="")
	if kind=="stall":
		assert(sim.Surplus.list_goods(sim,cell,"hide",16)=="")
		b.sale.pair=true
	b.stock=sim.needs(b).duplicate()
	var goods:Dictionary=b.stock.duplicate()
	var totals:Dictionary=sim.total_stock()
	for k in 27:sim.work(cell)
	var fraction:float=b.progress/sim.work_seconds(b)
	assert(fraction>0. and fraction<1.)
	# Reconfirming an order or toggling repeat keeps the people here.
	match kind:
		"inn":assert(sim.order_menu(cell,false)=="")
		"factor":assert(sim.commission(cell,0,false)=="")
		"stall":assert(sim.Surplus.list_goods(sim,cell,"hide",16)=="")
	assert(b.crew==team and b.progress==fraction*sim.work_seconds(b))
	match kind:
		"inn":assert(sim.order_menu(cell,true)=="")
		"factor":assert(sim.commission(cell,2,false)=="")
		"stall":assert(sim.Surplus.list_goods(sim,cell,"log",16)=="")
	assert(b.stock==goods and sim.total_stock()==totals and not b.output and not b.progress)
	assert(not b.has("crew") and Settlement.valid(sim.s),kind)
	for id in team:
		var resident:Dictionary=sim.s.people[id]
		assert(resident.phase=="back" and resident.work_at==fraction)
	if Craft.YARDS.has(kind):at_departure(sim,cell,team,fraction)

func fair_exit(n:int) -> void:
	var sim=game.Sim.new()
	sim.begin(144,"village",n)
	var cell:=Shift.fit(sim,"pavilion",G.STEPS[n])
	var b:Dictionary=sim.s.sites[cell]
	var team:Array=b.crew.duplicate()
	assert(sim.Fair.request(sim,cell,n)=="")
	b.stock=sim.needs(b).duplicate()
	sim.work(cell)
	assert(sim.s.fair.stage=="open")
	b.progress=sim.Fair.SECONDS-sim.STEP
	sim.advance()
	assert(b.output==1 and not b.has("crew"))
	at_departure(sim,cell,team,1.)

func run() -> void:
	start()
	for n in 4:fair_exit(n)
	for kind in ["inn","factor","stall"]:change_order(kind)
	for kind in Craft.YARDS:
		if kind=="pavilion":continue
		for n in 4:await exercise(kind,n)
	print("PASS %d end and pause positions, %d returns to work, separate batches, old saves and reloads"%[exits,restarts])
	await finish()
