extends "../tests/play_scene.gd"

const Paper=preload("cartography.gd")
const Settings=G.Options

func toggle() -> void:
	var event:=InputEventKey.new()
	event.keycode=KEY_Z
	event.pressed=true
	game._input(event)

func run() -> void:
	start()
	var options:=Settings.STANDARD.duplicate()
	options["size"]=2
	var links:=Paper.visible(Rect2(10,8,90,120),PackedVector2Array([Vector2(7,28),Vector2(130,28),Vector2(130,80),Vector2(6,80)]))
	assert(links.size()==2)
	var picked:=0
	var town=game.sim
	for region in 5:
		Settings.choose_coast(options,region)
		town.begin(144,"race",region%4,options)
		game.center=Vector2.ZERO
		game.selected=-1
		game.magnification=1.1
		game.act("chart")
		var map=game.chart
		map.layer=0
		await frame("island%d"%region)
		var wide:float=map.extent
		var far:=-1
		var best:=0.
		assert(not map.focus.is_finite() and wide>2.)
		assert(is_equal_approx(game.world.surface.get_shader_parameter("extent"),wide))
		for cell in town.s.land:
			var p:=Paper.pos(map.box,cell,wide)
			assert(map.box.grow(-5).has_point(p))
			assert(G.pick(Paper.world_at(map.box,p,wide))==cell)
			var small:=Paper.pos(game.hud.map_rect,cell,wide)
			assert(game.hud.map_rect.has_point(small))
			assert(G.pick(game.hud.map_position(small))==cell)
			picked+=1
			var distance:=G.pos(cell).length()
			if distance>best:
				far=cell
				best=distance
		hit("district")
		await frame("town%d"%region)
		assert(map.focus==Vector2.ZERO and map.extent==Paper.DETAIL)
		for tile in town.s.sites:
			click(Paper.pos(map.box,tile,Paper.DETAIL,map.focus))
			assert(map.pin==tile)
		game.act("layer/2")
		await frame("roads%d"%region)
		toggle()
		await frame("overview%d"%region)
		assert(not map.focus.is_finite() and map.extent==wide)
		click(Paper.pos(map.box,far,wide))
		assert(map.pin==far)
		toggle()
		await frame("cape%d"%region)
		assert(map.focus==G.pos(far))
		hit("travel")
		await frame("coast%d"%region)
		assert(game.modal=="" and game.center.is_equal_approx(G.pos(far)))
		assert(town.s.tick==0)
		game.act("visit")
		game.act("chart")
		await frame("other%d"%region)
		hit("district")
		await frame("detail%d"%region)
		assert(game.watching and map.extent==Paper.DETAIL)
		hit("nextpin/1")
		await frame("next%d"%region)
		assert(map.box.has_point(Paper.pos(map.box,map.pin,map.extent,map.focus)))
		game.act("close")
		game.act("visit")
	print("PASS %d plot centres on both maps, five distant coasts, folded streets, nearby buildings, chart shortcuts and the rival"%picked)
	await finish()
