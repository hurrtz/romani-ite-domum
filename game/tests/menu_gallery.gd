extends "play_scene.gd"

# These illustrations supplement the normal click-through scenarios.
# The save prompts use an invented slot and never read a player's island.
func show(menu:String,label:String="") -> void:
	game.modal=menu
	game.hud.queue_redraw()
	await frame(label if label else menu)

func run() -> void:
	start()
	await frame("ready")
	game.chosen_slot="one"
	game.slot_info={"one":game.sim.town_name()+"  ·  Day 1  ·  Island 144"}
	for m in ["menu","saves","restore","overwrite","unsaved","exit_error","exit_story","ledger","charter","help"]:
		await show(m)
	game.modal=""
	game.act("inspect/"+str(game.sim.of_kind("lodge")))
	await show("","lodge")
	await show("confirm")
	game.modal=""
	game.reset_tools()
	for group in game.sim.Book.GROUPS:
		game.act("palette/"+group)
		assert(game.palette and game.group==group)
		await show("","build-"+group)
		game.reset_tools()
	game.welcome.open(game)
	await show("title")
	await show("saves","load")
	await show("recovery")
	print("PASS additional menu samples")
	await finish()
