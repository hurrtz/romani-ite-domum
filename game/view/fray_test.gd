extends "../tests/play_scene.gd"

const Partner=preload("../tests/partner.gd")
const Party=preload("../core/expedition.gd")
const Fray=preload("fray.gd")
const Duel=Party.Duel
var places:={}

func run() -> void:
	start()
	await village()
	await gate()
	print("PASS duels before a village and at a gate, nobody jumps, bodies where they fell, waiting attackers, the way in, runaways and a reload")
	await finish()

# How far everybody outdoors went since the last look. Nobody may jump.
func walk(ticks:=1) -> void:
	var fray=game.world.life.fray
	fray.collect(game.world.life,[])
	var next:={}
	for key in fray.last:
		var at:Vector2=fray.last[key].at
		next[key]=at
		if places.has(key):
			var way:Vector2=at-places[key]
			assert(Vector2(way.x,way.y/G.SQUASH).length()<=Fray.PACE*ticks*G.EDGE*1.02,"%s jumped %s"%[key,way])
	places=next

func pictures(kind:String) -> int:
	var objects:=[]
	Fray.new().call(kind,game.world.life,objects,float(game.sim.s.tick))
	return objects.size()

func village() -> void:
	var pair:=Partner.meet(game.sim,0,1)
	var s:Dictionary=game.sim.s
	pair.place.battery={"ready":0,"stone":0}
	s.lull=s.tick+game.sim.Counterattack.LULL
	assert(Party.begin(game.sim,pair.cell,pair.post,"battle",3)=="")
	Partner.add(game.sim,Party.supplies(s))
	for i in 2000:
		game.sim.advance()
		if s.mission.has("fight"):break
	assert(s.mission.fight.duels.size()==2,str(s.mission))
	game.center=G.pos(s.mission.yard)
	game.magnification=3.2
	game.hidden_ui=true
	var last:Vector2=Fray.stand(s.mission.yard,s.mission.fight.duels[0].at,-1)
	for i in 4*Duel.TICKS:
		if not s.mission.has("fight"):break
		if i in [0,4,9,20,44,67,70,76]:await frame("village%d"%i)
		if i==44:
			await restore_shot("village44","village-restored")
			s=game.sim.s
			places.clear()
		await process_frame
		walk()
		game.sim.advance()
	assert(s.graves.size()==2+s.guards.filter(func(g):return g.has("dead")).size() or not s.mission)
	assert(s.graves.any(func(body):return Fray.stand(body.cell,body.at,-1).distance_to(last)<.1 or body.side>0))
	await frame("village-after")
	# The bones lie there until the grass has grown over them.
	for body in s.graves:
		assert(body.since>s.tick-5*Duel.TICKS)
		body.bones=s.tick-100
	await frame("bones")

func gate() -> void:
	places.clear()
	var town=game.Sim.new()
	town.begin_free(77,"battle",0,game.Sim.Options.STANDARD,[{"level":2,"culture":2},{"level":2,"culture":3}])
	game.replace_game(town,Vector2.ZERO,3.2,0)
	game.set_speed(0)
	game.hidden_ui=true
	town.revealed=true
	game.reveal=true
	var met:={}
	var most:=0
	var crowd:=0
	# Until the first town falls, which takes about 5,200 steps here.
	for i in 7000:
		town.advance()
		var fights:=Fray.fights(town)
		if fights:
			var f:Dictionary=fights[0]
			most=maxi(most,f.fight.duels.size())
			game.center=G.pos(f.flag)
			for one in fights:
				if one.march.stage=="enter":met.enter=true
			if i%3==0:
				game.world.life.refresh(town,Rect2(-9000,-9000,18000,18000),0.)
				walk(3)
			if met.size()<6 and i%41==0:
				met[i]=true
				await frame("gate%d"%i)
		else:places.clear()
		if town.s.has("strays") and not met.has("strays"):
			met.strays=true
			crowd=pictures("strays")
			game.center=G.pos(town.s.strays[0].path[0])
			await frame("strays")
			break
	assert(met.has("enter") and met.has("strays") and crowd>3 and most>1)
	# Most of them fell where the longest fight was, not at the Hall that burns.
	var fallen:={}
	for body in town.s.graves:fallen[body.cell]=fallen.get(body.cell,0)+1
	var field:int=fallen.keys().reduce(func(a,b):return a if fallen[a]>=fallen[b] else b)
	game.center=G.pos(field)
	await frame("field")
	assert(pictures("graves")>=fallen[field] and fallen[field]>3,"%d drawn of %d"%[pictures("graves"),fallen[field]])
