extends SceneTree

const Disk = preload("saves.gd")
const Sim = preload("../core/voyage.gd")

func _init() -> void:
	var dir := OS.get_cache_dir().path_join("alderwake-snapshot-%d"%Time.get_ticks_usec())
	var disk := Disk.new(dir)
	assert(disk.checkpoint()==OK and not DirAccess.dir_exists_absolute(dir))
	var sim := Sim.new()
	sim.begin(17,"race",1,{"size":0,"resources":2,"supplies":0})
	for i in 530:
		sim.advance()
	assert(disk.write("auto",sim,Vector2(-320,670),2.52)==OK)
	var initial := disk.read("auto")
	var bytes := FileAccess.get_file_as_bytes(disk.path("auto"))
	assert(disk.checkpoint()==OK and disk.read("previous")==initial)
	assert(FileAccess.get_file_as_bytes(disk.path("auto"))==bytes)
	assert(not FileAccess.file_exists(disk.path("auto")+".bak"))
	sim.advance()
	assert(disk.write("auto",sim,Vector2.ZERO,1.0)==OK)
	assert(disk.checkpoint()==OK and disk.read("previous")==disk.read("auto"))
	for suffix in ["",".bak"]:
		var corrupt := FileAccess.open(disk.path("auto")+suffix,FileAccess.WRITE)
		corrupt.store_string("damaged")
		corrupt.close()
		if suffix=="":
			assert(disk.read("auto").recovered)
			assert(disk.checkpoint()==OK and disk.read("previous")==initial)
		else:
			assert(disk.checkpoint()==ERR_FILE_CORRUPT)
			assert(disk.read("previous")==initial)
		assert(FileAccess.get_file_as_string(disk.path("auto")+suffix)=="damaged")
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)
	print("PASS first voyage, record checkpoint, rival, camera, recovered source and damaged saves")
	quit()
