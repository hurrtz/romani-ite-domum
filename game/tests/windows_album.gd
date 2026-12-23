extends "play_scene.gd"

# A picture of every window over a young village, for scripts/menus.
func page(key:String,near:=Vector2.INF) -> void:
	game.hud.close_all()
	assert(game.hud.open(key,near),key)
	await frame(key.replace("/","-"))

func run() -> void:
	start()
	var sim=game.sim
	for i in 900:sim.advance()
	await frame("village")
	game.act("sites")
	await frame("sites")
	game.act("sites")
	for key in ["map","menu","mail","stock","shares","haulage","tools","army","figures","made","output","houses","fleet","charter","options","saves/save","ask/exit_error"]:
		await page(key)
	for cell in [G.HOME,sim.of_kind("lodge"),sim.of_kind("forester")]:await page("house/%d"%cell,game.hud.spot(cell))
	await page("help/lodge")
	await page("ground/%d"%sim.front(G.HOME),game.hud.spot(sim.front(G.HOME)))
	for n in sim.open_land:
		if sim.capacity(n)<3:continue
		game.world_click(n)
		await frame("ground-large")
		break
	for people in 5:
		sim.begin(144,"village",people)
		game.hud.close_all()
		game.hud.open("houses")
		await frame("houses-%d"%people)
	game.hud.front.open(game)
	await frame("title")
	for key in ["new","route","saves/load"]:await page(key)
	print("PASS a picture of every window")
	await finish()
