extends "../tests/play_scene.gd"

const Peoples:=preload("../core/communities.gd")

func check_planned() -> void:
	var disabled:Array=game.hud.hits.filter(func(hit):return hit[2]=="Planned for a future release")
	assert(disabled.size()==6)
	for hitbox in disabled:
		assert(hitbox[1]=="block")
		assert(game.hud.hit(hitbox[0].get_center())=="block")

func run() -> void:
	start()
	game.hud.front.open(game)
	await frame("title")
	hit("open/new")
	await frame("civilizations")
	check_planned()
	hit(".people/4")
	game.act(".people/5","new")
	assert(game.next_culture==4 and Peoples.NAMES.size()==5)
	game.hud.close_all()
	game.hud.open("route/4")
	await frame("campaign-civilizations")
	check_planned()
	hit(".pilot/1")
	game.act(".pilot/6","route/4")
	assert(game.hud.find("route/4").page.pilot==1)
	print("PASS planned civilizations are disabled in both founding lists")
	await finish()
