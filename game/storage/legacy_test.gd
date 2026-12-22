extends SceneTree

const Sim = preload("../core/voyage.gd")
const Saves = preload("saves.gd")
var disk: Saves

func save_fixture(data: Dictionary) -> void:
	var buffer := var_to_bytes(data)
	var f := FileAccess.open(disk.path("one"),FileAccess.WRITE)
	f.store_buffer(disk.digest(buffer))
	f.store_buffer(buffer)
	f.close()

func _init() -> void:
	var folder := OS.get_cache_dir().path_join("alderwake-migration-%d-%d" % [OS.get_process_id(),Time.get_ticks_usec()])
	assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
	disk = Saves.new(folder)
	for mode in ["village","race"]:
		var game := Sim.new()
		game.begin(144,mode)
		for i in 32:game.advance()
		var data := {"version":Saves.VERSION,"state":game.s,"center":Vector2(12,9),"zoom":1.85}
		assert(disk.valid(data))
		for version in range(1,Saves.VERSION):
			data.version=version
			save_fixture(data)
			var original:=FileAccess.get_file_as_bytes(disk.path("one"))
			assert(disk.read("one").is_empty())
			assert(original==FileAccess.get_file_as_bytes(disk.path("one")))
			assert(DirAccess.rename_absolute(disk.path("one"),disk.path("one")+".bak")==OK)
			assert(disk.read("one").is_empty())
			assert(disk.write_record("one",data)==ERR_INVALID_DATA)
		assert(disk.write("one",game,Vector2.ZERO,1.6)==OK)
		var after:=disk.read("one")
		assert(after.state==game.s and not after.has("recovered"))
		var copy:=Sim.new()
		copy.restore(after.state)
		for i in 450:
			copy.advance()
			game.advance()
		assert(game.s==copy.s)
	for file in DirAccess.get_files_at(folder):
		assert(DirAccess.remove_absolute(folder.path_join(file))==OK)
	assert(DirAccess.remove_absolute(folder)==OK)
	print("PASS every earlier version excluded from primary and backup, village and race resume on the new grid")
	quit()
