extends SceneTree

const Treasury=preload("treasury.gd")
const Journal=preload("journal.gd")
const Artifacts=preload("../core/artifacts.gd")

class Log extends RefCounted:
	var done:={}
	func best(port:int,culture:=-1) -> int:return done.get(port,0) if culture<=0 else 0

func island(port:int,done:int,dug:int) -> Dictionary:
	return {"campaign":{"port":port,"done":done,"gate":0,"found":done,"cairn":{"cell":1,"id":8,"found":dug,"resolved":dug,"choice":"search" if dug>=0 else "","attempts":0}}}

func damage(path:String) -> void:
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("incomplete")
	file.close()

# What the chapters opened for study, by subject, and the own branch of each
# people that finished one.
func studies(dir:String) -> void:
	var log:=Log.new()
	var room:=Treasury.new(dir,log)
	assert(room.options(0)==[0,0,0,0,0,0] and not room.behind({}))
	var s:=island(0,-1,-1)
	s.research={"made":[],"told":2}
	assert(room.behind(s) and room.collect(s)==OK and not room.behind(s) and room.opened==[2,0,0,0,0])
	s.research.told=1
	assert(room.collect(s)==OK and Treasury.new(dir,log).options(0)==[2,0,0,0,0,0])
	log.done[0]=1200
	assert(room.options(0)==[5,0,0,0,0,5] and room.options(3)==[5,0,0,0,0,0])
	# Older files say nothing about it, and wrong ones are not believed.
	for case in [[null,true],[[1,0,0,0,0],true],[[1,0,0,0],false],[[6,0,0,0,0],false],[[1.,0,0,0,0],false],["all",false]]:
		var record:={"version":1,"known":[5],"chosen":[]}
		if case[0]!=null:record.opened=case[0]
		var body:=var_to_bytes(record)
		var file:=FileAccess.open(room.file,FileAccess.WRITE)
		file.store_buffer(room.digest(body))
		file.store_buffer(body)
		file.close()
		assert(room.read_file(room.file).is_empty()!=case[1],str(case))

func _init() -> void:
	var dir:=OS.get_cache_dir().path_join("romani-treasury-%d"%Time.get_ticks_usec())
	var log:=Log.new()
	var room:=Treasury.new(dir,log)
	assert(room.owned()==[] and room.taken()==[] and room.notice()=="" and not DirAccess.dir_exists_absolute(dir))
	# An island that has brought nothing in, or is no chapter, writes nothing.
	assert(room.collect({})==OK and room.collect(island(0,-1,-1))==OK and not DirAccess.dir_exists_absolute(dir))
	# A find counts once the carrier is home, the keepsake once the journal has it.
	assert(room.collect(island(0,-1,900))==OK and room.owned()==[5] and room.taken()==[5])
	assert(room.collect(island(0,1200,900))==OK and room.owned()==[5])
	log.done[0]=1200
	assert(room.collect(island(0,1200,900))==OK and room.owned()==[0,5] and room.taken()==[5,0])
	var bytes:=FileAccess.get_file_as_bytes(room.file)
	assert(room.collect(island(0,1200,900))==OK and FileAccess.get_file_as_bytes(room.file)==bytes)
	# New pieces go along while there is room. A fourth waits at home.
	log.done[1]=2000
	assert(room.collect(island(1,2000,1500))==OK and room.owned()==[0,1,5,6] and room.taken()==[5,0,1])
	assert(room.choose(9)==ERR_DOES_NOT_EXIST and room.choose(3)==ERR_DOES_NOT_EXIST)
	assert(room.choose(6)==OK and room.taken()==[0,1,6])
	assert(room.choose(1)==OK and room.taken()==[0,6])
	var copy:=Treasury.new(dir,log)
	assert(copy.owned()==[0,1,5,6] and copy.taken()==[0,6] and copy.notice()=="")
	assert(copy.collect(island(1,2000,1500))==OK and copy.taken()==[0,6])
	# Without the journal's word a keepsake stays at home.
	var lost:=Treasury.new(dir,Log.new())
	assert(lost.owned()==[5,6] and lost.taken()==[6])
	# Chapters finished before there was a treasury.
	var early:=Treasury.new(dir+"-old",log)
	assert(early.owned()==[0,1] and early.taken()==[0,1])
	# A damaged file falls back on the copy, and is never overwritten unseen.
	damage(room.file)
	var spare:=Treasury.new(dir,log)
	assert(spare.recovered and spare.owned()==[0,1,5,6] and spare.taken()==[0,1,6] and spare.notice())
	damage(room.file+".bak")
	var bare:=Treasury.new(dir,log)
	assert(bare.damaged and bare.owned()==[0,1] and "damaged" in bare.notice())
	assert(bare.collect(island(0,1200,900))==OK and bare.owned()==[0,1,5] and bare.notice()=="")
	var kept:=false
	for name in DirAccess.get_files_at(dir):
		if ".unreadable-" in name:kept=FileAccess.get_file_as_string(dir.path_join(name))=="incomplete"
	assert(kept)
	# Records that this game cannot have written.
	for wrong in [{},{"version":2,"known":[],"chosen":[]},{"version":1,"known":[10],"chosen":[]},{"version":1,"known":[5,5],"chosen":[]},
		{"version":1,"known":[5],"chosen":[6]},{"version":1,"known":[0,1,5,6],"chosen":[0,1,5,6]},{"version":1,"known":["5"],"chosen":[]}]:
		var body:=var_to_bytes(wrong)
		var file:=FileAccess.open(room.file,FileAccess.WRITE)
		file.store_buffer(room.digest(body))
		file.store_buffer(body)
		file.close()
		assert(room.read_file(room.file).is_empty(),str(wrong))
	# A folder that cannot be written keeps the piece in memory and says so.
	var wall:=dir.path_join("wall")
	damage(wall)
	var stuck:=Treasury.new(wall,log)
	assert(stuck.collect(island(2,-1,700))!=OK and stuck.pending and stuck.owned()==[0,1,7] and stuck.notice())
	DirAccess.remove_absolute(wall)
	assert(stuck.save()==OK and not stuck.pending and Treasury.new(wall,log).owned()==[0,1,7])
	studies(dir+"-studies")
	# In memory only.
	var dream:=Treasury.new("",Journal.new())
	assert(dream.collect(island(4,-1,700))==OK and dream.taken()==[9] and not dream.pending)
	print("PASS finds and keepsakes, three at a time, what is open for study, backups, damage and a full disk")
	quit()
