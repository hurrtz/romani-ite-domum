extends "companies_test.gd"

const Response=preload("../core/counterattack.gd")
const Sentries=preload("../view/watch.gd")

func envelope(s:Dictionary) -> Dictionary:
	return {"version":Disk.VERSION,"state":s.duplicate(true),"center":Vector2.ZERO,"zoom":1.0}

func run() -> void:
	start()
	game.set_speed(0)
	var sim=game.sim
	sim.begin(144,"village")
	var s:Dictionary=sim.s
	var camp:int=s.landmarks.keys()[1]
	s.command={"strong":3,"attack":5,"inner":8,"middle":8,"border":8}
	# Each garrison opens the ground for the next one, nearer to the camp.
	# Settlers II claims count from the first soldier: the land near the camp
	# falls with the fort, while the citadel keeps its own.
	var other:=place(sim,camp,"citadel",3)
	for i in 420:
		sim.advance()
		if sim.on_watch(other)==3:break
	assert(sim.on_watch(other)==3)
	var post:=place(sim,camp,"fort",2)
	var b:Dictionary=s.sites[post]
	for i in 420:
		sim.advance()
		if sim.on_watch(post)==2:break
	assert(not s.has("raid") and sim.on_watch(post)==2)
	var land:int=sim.territory.size()
	var id:int=Watch.roster(s,post)[0].id
	s.landmarks[camp].defence=14
	assert(Party.begin(sim,camp,post,"battle",1,[id])=="")
	b.stock.ration=1
	for i in 100:
		sim.advance()
		if s.has("raid"):break
	# The village strikes at the nearest garrison.
	assert(s.has("raid") and s.raid.post==post and Watch.present(s,post).size()==1)
	assert(s.raid.health==Response.HEALTH[0] and Response.distance(camp,post)<=Response.distance(camp,other))
	var archive:=envelope(s)
	assert(Disk.new().valid(archive))
	archive.state.raid.camp=G.HOME
	assert(not Disk.new().valid(archive))
	assert(Sentries.raider(s,.5)[2].distance_to(March.Lens.pos(camp))<14.)
	for i in 600:
		sim.advance()
		if s.raid.stage=="fight":break
	assert(s.raid.stage=="fight" and s.raid.elapsed==0)
	var guard:Dictionary=s.guards[s.raid.guard]
	assert(guard.station==post and Watch.fighting(s,post))
	assert(Watch.staffing_problem(sim,post,3)!="" and Party.begin(sim,camp,post,"offer")!="")
	assert(Disk.new().valid(envelope(s)))
	game.center=March.Lens.pos(post)
	game.magnification=3.
	for tick in [3,20,40,72]:
		while s.raid.elapsed<tick:sim.advance()
		await frame("gate-%d"%tick)
	# Every other blow is even odds, so either may win. Look for a day on
	# which the guard holds the gate and one on which the raider takes it.
	var days:={}
	for day in s.tick:
		guard.arrived=day
		days[Response.outcome(s,s.raid)>0]=day
		if days.size()==2:break
	assert(days.size()==2)
	var safe=game.Sim.new()
	safe.restore(s.duplicate(true))
	safe.s.guards[guard.id].arrived=days[false]
	for i in 100:
		safe.advance()
		if not safe.s.has("raid"):break
	assert(not safe.s.sites[post].has("captor") and safe.on_watch(post)>0)
	assert(safe.s.lull==safe.s.tick+Response.LULL and Disk.new().valid(envelope(safe.s)))
	for i in 50:safe.advance()
	assert(not safe.s.has("raid"))
	# On the other day the beaten guard walks home and the post falls with
	# its last coin.
	guard.arrived=days[true]
	b.stock.coin=1
	for i in 100:
		sim.advance()
		if b.has("captor"):break
	assert(guard.station==G.HOME and guard.path.front()==post)
	assert(b.get("captor")==camp and b.seized.get("coin")==1 and sim.amount(post,"coin")==0)
	assert(sim.on_watch(post)==0 and sim.territory.size()<land and sim.on_watch(other)==3)
	for cell in s.sites:assert(s.sites[cell].closing or cell==post or sim.territory.has(cell))
	assert(sim.retire(post)!="" and Watch.set_staff(sim,post,2)!="" and sim.needs(b)=={})
	game.selected=post
	game.act("garrison")
	assert(game.modal=="council" and game.council.cell==camp)
	game.cancel()
	archive=envelope(s)
	assert(Disk.new().valid(archive))
	archive.state.sites[post].seized.coin=-1
	assert(not Disk.new().valid(archive))
	var copy=game.Sim.new()
	copy.restore(bytes_to_var(var_to_bytes(s)))
	for i in 1200:
		sim.advance()
		copy.advance()
		if not s.mission:break
	var veteran:Dictionary=s.guards[id]
	assert(s.report.result=="defeat" and veteran.station==G.HOME and veteran.path.front()==post)
	assert(s==copy.s and b.captor==camp and Disk.new().valid(envelope(s)))
	for i in 500:
		sim.advance()
		if not veteran.path:break
	assert(veteran.path.is_empty() and veteran in Watch.roster(s,G.HOME))
	var why:String=Party.begin(sim,camp,other,"offer")
	assert(why=="",why)
	sim.receive(s.sites[other],Party.supplies(s,other))
	for i in 1200:
		sim.advance()
		if not s.mission:break
	assert(s.landmarks[camp].choice=="offer" and not b.has("captor") and sim.amount(post,"coin")==1)
	assert(Disk.new().valid(envelope(s)))
	print("PASS visible raid, reinforcement, loss of control, stock, territory, save and replay, retreat and negotiated release")
	await finish()
