extends "../tests/play_scene.gd"

const Sim = preload("../core/voyage.gd")
const Story = Sim.Lanterns

func run() -> void:
	start()
	for r in Story.PORTS.size():
		var c: Dictionary = Story.PORTS[r]
		var town := Sim.new()
		town.begin(c.seed,"village",Story.culture(r,0),c.settings)
		game.replace_game(town,Vector2(315,120),1.85)
		game.set_speed(0)
		game.hidden_ui = true
		var visit: int = [106,9621,3848,1020,12411][r]
		for tick in visit:town.advance()
		var before := "tide%d"%r
		await frame(before)
		var water = game.world.surface
		assert(water.get_shader_parameter("landscape")==r)
		assert(is_equal_approx(water.get_shader_parameter("elapsed"),visit*town.STEP))
		assert(game.world.life.season==town.season())
		if r==1:assert(game.world.life.frost==1)
		await restore_shot(before,"resume%d"%r)
		game.sim.advance()
		await frame("moving%d"%r)
		assert(water.get_shader_parameter("elapsed")>visit*town.STEP)
	print("PASS moving water and seasonal shores with an exact mid-tide resume in each region")
	await finish()
