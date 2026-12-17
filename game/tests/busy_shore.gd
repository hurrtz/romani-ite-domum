extends SceneTree

# Produce two measurements from one ordinary, complete playthrough.
# This script only runs before a recording or a desktop benchmark.
const FullTown = preload("full_town.gd")
const Town = FullTown.Town
const Disk = FullTown.Disk
const G = Town.G

static func samples() -> RefCounted:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--sample="):
			continue
		var folder := arg.trim_prefix("--sample=").simplify_path()
		var build := ProjectSettings.globalize_path("res://").path_join("../build").simplify_path()
		assert(folder.get_base_dir()==build and folder.get_file().begins_with("stage."))
		assert(DirAccess.dir_exists_absolute(folder))
		return Disk.new(folder)
	assert(false,"Run scripts/stage-town first")
	return null

static func load_town(slot: String) -> RefCounted:
	var sim := Town.new()
	var record: Dictionary = samples().read(slot)
	assert(not record.is_empty())
	sim.restore(record.state)
	sim.notices.clear()
	return sim

func _init() -> void:
	var disk = samples()
	assert(not disk.exists("one") and not disk.exists("two"))
	var sim = FullTown.play(0)
	var site: int = sim.of_kind("pavilion")
	var center := G.pos(site)+Vector2(0,-14)
	assert(disk.write("one",sim,center,1.9)==OK)
	assert(load_town("one").s==sim.s)
	# Start the second take with the delegation on its last approach.
	assert(sim.Fair.request(sim,site,3)=="")
	for i in 15000:
		sim.advance()
		var fair: Dictionary = sim.s.fair
		if fair.stage=="arriving" and sim.Fair.duration(fair)-sim.s.tick+fair.since<=55:
			break
	assert(sim.s.fair.stage=="arriving")
	assert(disk.write("two",sim,center,1.9)==OK)
	assert(load_town("two").s==sim.s)
	print("PASS playable island, %d ticks, %d people, %d buildings, %d consignments" % [
		sim.s.tick,sim.s.people.size(),sim.s.sites.size(),sim.s.deliveries
	])
	quit()
