extends "../tests/play_scene.gd"

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func founding(s: Dictionary) -> void:
	assert(s.sites.keys()==[G.HOME] and s.sites[G.HOME].kind=="hall")
	var flag:=G.HOME+G.SIDE
	assert(s.roads.keys()==[flag] and s.markers.keys()==[flag] and s.links.is_empty())
	# The founding Hall is a Settlers II headquarters.
	var opening:Dictionary=G.Options.HEADQUARTERS[s.options.supplies]
	var folk:int=preload("../core/residents.gd").START_HELPERS+preload("../core/garrison.gd").START_GUARDS
	for number in opening.people.values():folk+=number
	assert(s.people.size()==folk and s.people.values().all(func(p):return p.home==G.HOME))
	assert(s.freight.is_empty() and s.made.is_empty())

func run() -> void:
	start()
	var stored: Dictionary = game.sim.s.duplicate(true)
	var panel = game.free_play
	game.act("new")
	await frame("entry")
	hit("seed/first")
	await frame("home")
	founding(panel.preview.s)
	assert(game.sim.s==stored and panel.preview!=game.sim)
	hit("seed/edit")
	press(KEY_BACKSPACE)
	press(KEY_KP_0)
	assert(game.next_seed==0)
	press(KEY_1)
	press(KEY_3)
	press(KEY_8)
	await frame("entry138")
	assert(game.next_seed==138)
	press(KEY_ESCAPE)
	assert(game.modal=="new" and not panel.editing and game.next_seed==144)
	hit("seed/edit")
	for code in [KEY_9,KEY_1,KEY_3,KEY_9,KEY_9,KEY_8,KEY_1]:
		press(code)
	assert(game.next_seed==913998)
	press(KEY_BACKSPACE)
	press(KEY_6)
	press(KEY_ENTER)
	assert(not panel.editing and game.next_seed==913996)
	hit("mode/shore")
	for key in G.Options.STANDARD:
		hit("option/"+key+"/0")
	await frame("small")
	var empty = panel.preview.s
	founding(empty)
	assert(empty.sites[G.HOME].stock==G.Options.HEADQUARTERS[0].goods and not empty.has("shells"))
	var trees: int = panel.trees
	var rocks: int = panel.rocks
	var initial: Image = game.hud.sample.terrain
	hit("option/resources/2")
	await frame("small_rich")
	assert(panel.trees>trees and panel.rocks>=rocks and panel.preview.s.wildlife.size()>empty.wildlife.size())
	assert(game.hud.sample.terrain==initial)
	hit("option/size/2")
	hit("option/supplies/2")
	hit("mode/race")
	hit("culture/1")
	await frame("race")
	var coast: Dictionary = panel.preview.s.land
	for n in [1,2,3,4,0,3]:
		var before: Image = game.hud.sample.terrain
		hit("option/landscape/%d"%n)
		await frame("region%d"%n)
		assert(game.hud.sample.current_region==n and game.hud.sample.terrain!=before)
		assert(panel.preview.s.options.get("landscape",0)==n and G.Options.valid(panel.preview.s.options))
		assert((panel.preview.s.land==coast)==(n==0))
	var preview = panel.preview.s.duplicate(true)
	founding(preview)
	founding(preview.opponent)
	assert(game.hud.sample.terrain!=initial and game.sim.s==stored)
	assert(preview.land.size()>empty.land.size() and preview.seed==913996)
	for good in G.Options.HEADQUARTERS[2].goods:assert(preview.sites[G.HOME].stock[good]==G.Options.HEADQUARTERS[2].goods[good])
	assert(not preview.has("shells"))
	var picture: ImageTexture = game.hud.sample.texture
	var terrain: Image = game.hud.sample.terrain
	hit("begin")
	game.set_speed(0)
	await frame("harbour")
	assert(game.sim.s==preview and not game.sim.revealed and not game.sim.rival.revealed)
	founding(game.sim.s)
	founding(game.sim.rival.s)
	assert(game.hud.coast.terrain==terrain and game.hud.coast.texture!=picture)
	if DisplayServer.get_name()!="headless":
		var setup:=picture.get_image()
		var live:Image=game.hud.coast.texture.get_image()
		var hidden:=live.get_pixel(0,0)
		var sampled:=0
		var box:=Rect2(Vector2.ZERO,panel.Map.PIXELS)
		var extent:=G.Options.scale_of(preview)
		for cell in preview.land:
			if preview.sight.has(cell) or G.offset(cell).length()<20.:continue
			var dot:=Vector2i(panel.Map.pos(box,cell,extent).round())
			assert(setup.get_pixelv(dot)!=hidden and live.get_pixelv(dot)==hidden)
			sampled+=1
		assert(sampled>300)
	assert(game.sim.rival.s.land==preview.land and game.sim.rival.s.options==preview.options)
	hit("menu")
	await frame("menu")
	hit("new")
	assert(game.next_options==preview.options and game.next_culture==1 and game.next_mode=="race")
	await frame("again")
	hit("option/size/0")
	press(KEY_ESCAPE)
	assert(game.sim.s==preview and game.modal=="menu")
	print("PASS open previews, fog on departure, five landscapes, six-digit islands, resource counts, both starting stocks, matching rival and cancellation")
	await finish()
