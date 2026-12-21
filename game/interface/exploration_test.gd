extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Flag:=G.HOME+G.SIDE
# A striped mine plot in the western mountains of seed 144.
const Pit:=G.HOME-5-3*G.SIDE

func press(key:Key) -> void:
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	game._input(event)

func run() -> void:
	start()
	var sim=game.sim
	var s:Dictionary=sim.s
	game.center=G.pos(G.at(-2,-2))
	game.magnification=1.12
	game.act("inspect/"+str(Flag))
	await frame("flag")
	hit("trail/survey")
	assert(game.tool=="survey")
	await frame("ridges")
	click(game.screen(G.pos(Pit)))
	assert(s.has("patrols") and game.selected==Flag)
	var trip:Dictionary=s.patrols[Flag]
	await frame("departure")
	assert(game.selected==Flag and not game.hud.hits.any(func(row):return row[1].begins_with("resident/")))
	assert(Shift.until(sim,func():return trip.phase=="work"))
	game.magnification=2.65
	game.center=G.pos(Pit)
	await frame("soil")
	assert(game.world.life.Errands.locate(s,s.people[trip.person],0.)==G.pos(Pit))
	game.reset_tools()
	assert(Shift.until(sim,func():return s.has("assays")))
	await frame("sample")
	assert(s.assays[Pit]=="mine" and not game.plans.plots(sim,"mine",true).has(Pit))
	assert(Shift.until(sim,func():return sim.can_build(Pit,"mine")==""))
	game.act("choose/mine")
	await frame("proven")
	assert(game.plans.plots(sim,"mine",true).has(Pit) and not game.plans.plots(sim,"copperpit",true).has(Pit))
	game.act("inspect/"+str(Flag))
	await frame("route")
	hit("trail/scout")
	# Scout a landmark beyond the sight of the larger lattice territory.
	var goal:int=s.landmarks.keys().filter(func(c):return not sim.sees(c)).front()
	game.center=G.pos(goal)
	game.magnification=.92
	await frame("mist")
	click(game.screen(G.pos(goal)))
	assert(s.patrols[Flag].job=="scout")
	assert(Shift.until(sim,func():return s.patrols[Flag].phase=="work"))
	await frame("contact")
	assert(s.landmarks[goal].found>=0 and not sim.territory.has(goal))
	hit("recallfield")
	assert(s.patrols[Flag].phase=="back")
	assert(Shift.until(sim,func():return not s.has("patrols")))
	for i in 145:sim.advance()
	game.reset_tools()
	await frame("memory")
	assert(sim.charted(goal) and not sim.sees(goal))
	var known:=hash(s.sight)
	for key in game.PASSPHRASE:press(key)
	press(KEY_F7)
	await frame("revealed")
	assert(not game.world.mist.visible and sim.sees(goal))
	press(KEY_F7)
	await frame("returned")
	assert(game.world.mist.visible and not sim.sees(goal) and hash(s.sight)==known)
	print("PASS flag orders, geologist at work, assay marker, matching mines, scout contact, recall, fog memory and F7")
	await finish()
