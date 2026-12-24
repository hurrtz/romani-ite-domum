extends "../tests/play_scene.gd"

# Opens every window over a real town and presses every button in it.
# Whatever a page offers must be drawn inside its window, be known to the
# game and leave the town in a state that can be saved.
const Book:=preload("../core/catalog.gd")
const Orders:=preload("orders.gd")
const Saves:=preload("../storage/saves.gd")
const VIEW:=["open","close","toggle","title","leave_now","continue","begin","setsail","quit","shutdown","retry","full","sound",
	"sites","names","pause","turn","zoom","visit","home","go","seek","journey","watch","endroad","undoroad","dropway","challenge","recover","nextchapter","block","frame"]
var presses:=0

# Only the windows are drawn, not the island behind them.
func flash() -> void:
	game.hud.queue_redraw()
	await process_frame
	await process_frame

func buttons(key:String) -> Array:
	return game.hud.hits.filter(func(item):return item[3]==key)

func sound_window(key:String) -> void:
	var pane=game.hud.find(key)
	assert(pane,"No window "+key)
	assert(pane.page.title()!="",key)
	var screen:=Rect2(Vector2(-1,-1),game.hud.size+Vector2(2,2))
	assert(screen.encloses(pane.box),"%s leaves the screen: %s"%[key,pane.box])
	for item in buttons(key):
		var command:String=item[1]
		var word:=command.get_slice("/",0)
		assert(word in VIEW or word in Orders.ALL or word.begins_with(".") and pane.page.has_method("act"),"%s: %s"%[key,command])
		assert(pane.box.grow_individual(0,16,0,0).encloses(item[0]),"%s: %s lies outside its window"%[key,command])

# Press each of the page's own buttons once, also those that a press shows.
func press_all(key:String,skip:=[]) -> void:
	var done:={}
	var steps:={}
	for turn in 160:
		var next:=""
		for item in buttons(key):
			var command:String=item[1]
			if not command.begins_with(".") or done.has(command) or command.get_slice("/",0) in skip:continue
			# Of a scale with many steps three are enough.
			var scale:=command.get_base_dir()
			if command.get_file().is_valid_int() and steps.get(scale,0)>2:continue
			steps[scale]=steps.get(scale,0)+1
			next=command
			break
		if not next:return
		done[next]=true
		presses+=1
		game.act(next,key)
		await flash()
		if not game.hud.has(key):return
		sound_window(key)

func tour(key:String,skip:=[]) -> void:
	game.hud.close_all()
	assert(game.hud.open(key),key)
	await flash()
	sound_window(key)
	await press_all(key,skip)
	game.hud.close_all()

func valid() -> void:
	# A shipyard before its time makes no island that could be saved.
	if game.sim.s.sites.values().any(func(b):return b.kind=="yard"):return
	assert(Saves.new().valid({"version":Saves.VERSION,"state":game.sim.s,"center":Vector2.ZERO,"zoom":1.}))

func general() -> void:
	var sim=game.sim
	for key in ["menu","stock","houses","output","figures","made","charter","options","mail","fleet","army","shares","haulage","tools","saves/save","saves/load","map"]:
		await tour(key,[".look"])
	valid()
	# A setting moves by one step with plus and minus and back by "Default".
	game.hud.open("shares")
	await flash()
	var Shares=preload("../core/shares.gd")
	assert(not sim.s.has("portions"))
	var row:String=Shares.WEIGHTS.keys()[1]
	var kind:String=Shares.trades(row)[0]
	hit(".row/"+row)
	await flash()
	var usual:int=Shares.setting(sim.s,row,kind)
	hit(".set/%s/%d"%[kind,usual-1])
	assert(Shares.setting(sim.s,row,kind)==usual-1)
	await flash()
	hit(".reset")
	assert(Shares.setting(sim.s,row,kind)==usual)
	game.hud.close_all()
	# Every entry of the main menu leads to a page of its own.
	if not sim.Research.on(sim.s):sim.Research.bring(sim)
	for entry in preload("menu.gd").ENTRIES:
		game.hud.open("menu")
		await flash()
		hit(".open/"+entry[1])
		assert(game.hud.has(entry[1]) and not game.hud.has("menu"))
		game.hud.close_all()

func houses() -> void:
	var seen:={}
	var absent:=[]
	for culture in 5:
		for group in Book.GROUPS.values():
			for kind in group:
				if seen.has(kind) or kind in Book.CIVIC and Book.CIVIC[kind].shore!=culture:continue
				if culture==0 or kind in Book.CIVIC:
					if await building(kind,culture):seen[kind]=true
	for group in Book.GROUPS.values():
		for kind in group:
			if not seen.has(kind):absent.append(kind)
	# Harbours and the light have a test of their own (affairs_test.gd).
	assert(absent==["harbour","light"],str(absent))

func plot(kind:String) -> int:
	for n in game.sim.open_land:
		if game.sim.can_build(n,kind)=="":return n
	return -1

func building(kind:String,culture:int) -> bool:
	var sim=game.sim
	var cell:=-1
	# Go on in the same town while it has room.
	if sim.s.culture==culture and kind!="yard" and not sim.s.ribbon:cell=plot(kind)
	if cell<0:
		sim.begin(144,"village",culture,{"size":2,"resources":2,"supplies":2,"seasons":true})
		sim.Research.bring(sim)
		sim.s.ribbon=kind=="yard"
		cell=plot(kind)
	if cell<0:return false
	assert(sim.build(cell,kind)=="")
	var b:Dictionary=sim.s.sites[cell]
	await tour("house/%d"%cell)
	b.ready=true
	b.progress=0.
	sim.reindex()
	for i in 30:sim.advance()
	await tour("house/%d"%cell)
	await tour("help/"+kind)
	# Every order this window gives is accepted by the town.
	game.hud.open("house/%d"%cell)
	await flash()
	for item in buttons("house/%d"%cell):
		var command:String=item[1]
		if command.get_slice("/",0) not in Orders.ALL:continue
		game.message_left=0.
		game.act(command)
		presses+=1
		assert(game.message_left<=0.,"%s: %s says %s"%[kind,command,game.message])
	valid()
	game.hud.open("raze/%d"%cell)
	await flash()
	sound_window("raze/%d"%cell)
	hit("raze_now/%d"%cell)
	assert(sim.s.sites[cell].closing if sim.s.sites.has(cell) else true)
	assert(not game.hud.panes)
	for i in 3:sim.advance()
	game.hud.open("house/%d"%G.HOME)
	await flash()
	valid()
	return true

func run() -> void:
	start()
	await process_frame
	await process_frame
	game.set_process(false)
	await general()
	await houses()
	print("PASS %d buttons pressed in the windows of the town"%presses)
	await finish()
