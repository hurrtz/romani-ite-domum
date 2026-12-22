extends SceneTree

const Book = preload("journal.gd")
const Sim = preload("../core/voyage.gd")
const Story = Sim.Lanterns

# Isolate persistence from economy pacing. The campaign walkthrough uses
# the real route for every chapter and all four ending communities.
func completion(ticks: int, finale := -1) -> Dictionary:
	var town := Sim.new()
	Story.start(town,4 if finale>=0 else 0,maxi(finale,0))
	var s := town.s
	s.tick=ticks
	s.chapter=7
	s.ribbon=true
	s.finished_tick=ticks
	if finale>=0:
		s.launch_tick=ticks
		for e in s.landmarks.values():
			e.resolved=ticks
	town.update_sight()
	for n in Story.Gate.ground(s.campaign.gate):town.territory[n]=true
	Story.Gate.watch(town)
	assert(s.campaign.done==ticks and s.campaign.found==ticks)
	return s

func damage(path: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string("incomplete")
	file.close()

func _init() -> void:
	var dir := OS.get_cache_dir().path_join("alderwake-log-%d"%Time.get_ticks_usec())
	var book := Book.new(dir)
	var town := Sim.new()
	town.begin(144,"village")
	assert(book.finish(town.s)==ERR_INVALID_DATA)
	Story.start(town,0,0)
	assert(book.finish(town.s)==ERR_INVALID_DATA and book.unlocked==0)
	assert(not DirAccess.dir_exists_absolute(dir))
	assert(book.finish(completion(8120))==OK and book.unlocked==1)
	assert(book.finish(completion(7400))==OK)
	var file := book.path(0)
	var bytes := FileAccess.get_file_as_bytes(file)
	assert(book.finish(completion(9200))==OK)
	assert(book.best(0)==7400 and FileAccess.get_file_as_bytes(file)==bytes)
	assert(book.best(0,1)==0 and book.best(1)==0)
	assert(book.read_file(file,3).is_empty())
	damage(file)
	var fallback := Book.new(dir)
	assert(fallback.recovered.has(0) and fallback.best(0)==8120)
	assert(FileAccess.get_file_as_string(file)=="incomplete")
	damage(file+".bak")
	var repair := Book.new(dir)
	assert(repair.damaged.has(0) and not repair.best(0))
	assert(repair.finish(completion(7300))==OK and repair.notice()=="")
	var preserved := false
	for name in DirAccess.get_files_at(dir):
		if ".unreadable-" in name:
			preserved = FileAccess.get_file_as_string(dir.path_join(name))=="incomplete"
	assert(preserved)
	for nation in 4:
		assert(repair.finish(completion(6500-nation,nation))==OK)
	var next := Book.new(dir)
	assert(next.unlocked==5 and next.best(0)==7300 and next.best(4)==6497)
	for nation in 4:
		assert(next.best(4,nation)==6500-nation)
	var invalid := {"version":1,"port":0,"times":{3:235}}
	assert(next.write_checked(file,invalid,next.read_file.bind(0))==ERR_FILE_CORRUPT)
	assert(Book.new(dir).best(0)==7300)
	var scratch := Book.new()
	assert(scratch.finish(completion(5900))==OK and scratch.best(0)==5900 and not scratch.pending)
	assert(next.best(0)==7300)
	var retry := Book.new(file)
	assert(retry.finish(completion(6100))!=OK and retry.best(0)==6100 and retry.pending.has(0))
	retry.folder=dir
	assert(retry.retry() and not retry.notice() and Book.new(dir).best(0)==6100)
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)
	print("PASS chapter record, fastest replays, four end results, recovery, isolated book, bad data and retry")
	quit()
