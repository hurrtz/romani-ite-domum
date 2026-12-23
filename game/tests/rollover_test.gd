extends "play_scene.gd"

# At the first rollover, the earliest validators can still belong to GPU
# resources created at launch. Exercise the real frame boundary, including
# the paused island. No player data or engine state persists across runs.
func run() -> void:
	start()
	await frame("town")
	var state := hash(game.sim.s)
	var period := 0x7ffffffe
	var start_id := rid_allocate_id()
	assert(start_id < 65536)
	for i in period - start_id - 100:
		rid_allocate_id()
	await frame("rolled")
	var after := rid_allocate_id()
	if after < period + 65536 or after > period + 131072:
		push_error("Redraw entered the startup resource range at %d" % after)
		quit(1)
		return
	await frame("steady")
	assert(rid_allocate_id() - after < 65536)
	assert(hash(game.sim.s) == state)
	print("PASS redraw skips the startup resource range once, even while paused")
	await finish()
