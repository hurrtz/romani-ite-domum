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
	var post:=place(sim,camp,"citadel",1)
	var b:Dictionary=s.sites[post]
	for i in 420:sim.advance()
	assert(not s.has("raid") and sim.on_watch(post)==1)
	# Settlers II claims count from the first soldier, and the claim near
	# the camp falls with the citadel. Stand an empty fort within reach of
	# the camp while the citadel still holds the land; it is manned later.
	var other:=place(sim,camp,"fort",0)
	var land:int=sim.territory.size()
	var id:int=Watch.roster(s,post)[0].id
	s.landmarks[camp].defence=14
	assert(Party.begin(sim,camp,post,"battle",1,[id])=="")
	b.stock.ration=1
	for i in 100:
		sim.advance()
		if s.has("raid"):break
	assert(s.has("raid") and s.raid.post==post)
	var archive:=envelope(s)
	assert(Disk.new().valid(archive))
	archive.state.raid.camp=G.HOME
	assert(not Disk.new().valid(archive))
	assert(Sentries.raider(s,.5)[2].distance_to(March.Lens.pos(camp))<14.)
	# Arriving before the hostile soldier protects even an exposed gate.
	var safe=game.Sim.new()
	safe.restore(s.duplicate(true))
	safe.s.sites[post].beds=2
	var reinforcement:Dictionary=Watch.roster(safe.s,G.HOME).front()
	reinforcement.station=post
	for i in 600:
		safe.advance()
		if not safe.s.has("raid"):break
	assert(not safe.s.sites[post].has("captor") and safe.on_watch(post)>0)
	# On the original branch an undefended gate and its last coin fall.
	for i in 600:
		if s.raid.elapsed==Party.travel(s.raid,true)-1:b.stock.coin=1
		sim.advance()
		if b.has("captor"):break
	assert(b.get("captor")==camp and b.seized.get("coin")==1 and sim.amount(post,"coin")==0)
	assert(sim.on_watch(post)==0 and sim.territory.size()<land)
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
	# Man the fort; an allied volunteer fills the fourth bed.
	Watch.recruit(s,G.HOME,[],1)
	s.sites[other].beds=4
	for i in 500:sim.advance()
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
