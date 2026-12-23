extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
# The nearest legal tower plot, a second legal plot three edges away and
# uncharted land south of both, within either tower's reach only.
const SITE=G.HOME+1+2*G.SIDE
const OTHER=G.HOME+4+2*G.SIDE
const HILL=G.HOME+3+15*G.SIDE

func run() -> void:
	start()
	for culture in 4:
		var sim=game.Sim.new()
		sim.begin(144,"race",culture)
		var s:Dictionary=sim.s
		game.replace_game(sim,G.pos(SITE)-Vector2(0,40),2.75)
		game.set_speed(0)
		assert(sim.build(SITE,"lookout")=="")
		var site:Dictionary=s.sites[SITE]
		assert(Shift.until(sim,func():return site.ready,3600))
		assert(not sim.charted(HILL))
		assert(Shift.until(sim,func():return sim.sees(HILL)))
		var scout:Dictionary=s.people[site.crew.front()]
		assert(scout.trade=="Scout" and scout.tool=="bow" and scout.phase=="ready")
		assert(not sim.territory.has(HILL) and not sim.rival.charted(HILL))
		game.world_click(SITE)
		await frame("tower"+str(culture))
		hit("stop/%d"%SITE)
		assert(not sim.sees(HILL) and sim.charted(HILL))
		sim.advance()
		# Settlers II: a pause keeps the scout inside his tower.
		assert(scout.phase=="ready" and site.crew==[scout.id])
		hit("stop/%d"%SITE)
		assert(Shift.until(sim,func():return sim.sees(HILL)))
		scout=s.people[site.crew.front()]
		assert(scout.tool=="bow" and scout.phase=="ready")
		game.hud.close_all()
		sim.put(OTHER,"lookout",true)
		sim.reindex()
		Shift.staff(sim,OTHER)
		assert(sim.retire(SITE)=="" and sim.sees(HILL))
		assert(sim.retire(OTHER)=="" and not sim.sees(HILL))
		assert(scout.phase=="back" and scout.path.back()==G.HOME and scout.tool=="bow")
		var full:float=sim.Vision.light(s,HILL)
		for i in sim.Vision.RETURN_TICKS:sim.advance()
		assert(full==1. and is_equal_approx(sim.Vision.light(s,HILL),.38))
		assert(sim.charted(HILL) and Shift.until(sim,func():return scout.phase!="back",550))
		# Released, he keeps his trade and bow and lives in the Hall.
		assert(scout.trade=="Scout" and scout.tool=="bow" and scout.home==G.HOME and scout.phase=="idle")
		if not culture:
			game.magnification=1.05
			game.center=G.pos(HILL)
			await frame("retired")
	await finish()
	print("PASS staffed scouting towers, overlapping fields, independent borders, fog and the scout's return to the Hall")
