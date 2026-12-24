extends SceneTree

# Sheets that nobody draws any more go once they take too much room, and
# nothing that is on the screen ever does.
const Pen=preload("brush.gd")
const Frames=Pen.Frames
const LITTLE:=1

class Ground extends Node2D:
	var soil_offset:=Vector2.ZERO

var now:=5000

func pass_time(ms:int,limit:int,each:=Callable()) -> void:
	for i in ms/50:
		now+=50
		if each:each.call()
		Frames.tidy(now,limit)

func has(sheet) -> bool:
	return Frames.path(sheet,0) in Frames._ready_art

func sum() -> int:
	var all:=0
	for art in Frames._ready_art.values():all+=Frames.weight(art)
	return all

# With a window a sheet that had to go comes back from a thread.
func fetch(sheet,on:CanvasItem) -> void:
	while not Frames.texture(sheet,0,on):await process_frame
	assert(has(sheet))

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var ground:=Ground.new()
	var panel:=Control.new()
	root.add_child(ground)
	root.add_child(panel)
	Frames.tidy(now,LITTLE)
	var people:Array=Pen.PEOPLE
	for sheet in people:Frames.texture(sheet,0,ground)
	assert(Frames._ready_art.size()==people.size() and Frames.total==sum())
	# Below the limit everything stays, however long it is not used.
	pass_time(Frames.KEEP*2,Frames.total)
	assert(Frames._ready_art.size()==people.size())
	for sheet in people:Frames.texture(sheet,0,ground)
	# Whatever is drawn in every picture stays, though it is over the limit.
	var draw:=func():Frames.texture(people[0],0,ground)
	pass_time(Frames.KEEP-100,LITTLE,draw)
	assert(Frames._ready_art.size()==people.size())
	pass_time(150,LITTLE,draw)
	assert(has(people[0]) and Frames._ready_art.size()>=people.size()-2*Frames.AT_ONCE)
	pass_time(500,LITTLE,draw)
	assert(Frames._ready_art.size()==1 and has(people[0]) and Frames.total==sum())
	# It comes back when it is needed.
	await fetch(people[1],ground)
	assert(Frames.path(people[1],0) not in Frames._gone and Frames.total==sum())
	# The longest unused goes first, and no more than necessary.
	pass_time(1000,LITTLE,draw)
	await fetch(people[2],ground)
	pass_time(Frames.KEEP+2000,Frames.total-1,draw)
	assert(has(people[2]) and not has(people[1]))
	# A long stall is not a long time without use.
	await fetch(people[3],ground)
	now+=3600000
	Frames.tidy(now,LITTLE)
	assert(has(people[0]) and has(people[3]))
	# A panel is drawn once and stays as it is.
	Frames.texture(people[4],0,panel)
	pass_time(Frames.KEEP+1000,LITTLE)
	assert(Frames._ready_art.keys()==[Frames.path(people[4],0)])
	Frames.texture(people[1],0,panel)
	Frames.texture(people[2],0,panel)
	pass_time(Frames.KEEP+1000,LITTLE)
	assert(not has(people[4]) and has(people[1]) and has(people[2]))
	panel.free()
	pass_time(1000,LITTLE)
	assert(Frames._ready_art.is_empty() and Frames.total==0)
	Frames.release()
	assert(Frames._gone.is_empty() and Frames._used.is_empty() and Frames._holders.is_empty())
	# What only just comes into view is read in the background.
	Frames.patient=true
	var picture:=Frames.texture(people[0],0,ground)
	if DisplayServer.get_name()!="headless":
		assert(picture==null and Frames._loading.size()==1)
		while not Frames.texture(people[0],0,ground):await process_frame
	assert(has(people[0]) and Frames._loading.is_empty())
	Frames.patient=false
	Frames.release()
	ground.free()
	print("PASS unused sheets go above the limit, the oldest first; pictures in use, panels and long stalls keep theirs; they come back")
	quit()
