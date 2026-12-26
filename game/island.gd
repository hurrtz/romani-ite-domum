extends Node2D

# The running game: its clock, camera, saves and input. What is on the
# screen besides the island belongs to interface/hud.gd.

const Lens=preload("view/lens.gd")
const Frames = preload("view/frames.gd")
const Daybreak = preload("view/daybreak.gd")
const Orders = preload("interface/orders.gd")
const Sound = preload("audio/sound.gd")
const Sim = preload("core/voyage.gd")
const G = preload("core/grid.gd")
const Book = preload("core/catalog.gd")
const Landscape = preload("view/landscape.gd")
const Shipping = preload("view/shipping.gd")
const Gateway = preload("view/gateway.gd")
const Saves = preload("storage/saves.gd")
const Journal = preload("storage/journal.gd")
const Treasury = preload("storage/treasury.gd")
const Artifacts = preload("core/artifacts.gd")
const Cairn = preload("core/cairn.gd")
const Plans = preload("view/plans.gd")
const Hud = preload("interface/hud.gd")
const HOME_CAMERA := Vector2(16, 25)
const DEFAULT_ZOOM := 1.6
# Godot 4.8 sends Mac trackpad pixels directly. Keep the old 22 × 0.03 travel.
const TRACKPAD_PAN := 0.66
const GAME_SECONDS_PER_SECOND := 1./preload("core/calendar.gd").REAL_SECONDS
# Events that end with a fanfare. The others ring the bell.
const FANFARES := ["discovery","united","victory","recovered","light","launch","milestone","won"]

var sound := Sound.new()
var sim := Sim.new()
var front := false
var daybreak := Daybreak.new()
var world := Landscape.new()
var plans := Plans.new()
var hud := Hud.new()
var center := HOME_CAMERA
var magnification := DEFAULT_ZOOM
var speed := 1
var last_speed := 1
# Optional controls belong to the current play session, never the save.
var winter := false
var reveal := false
var sequence := 0
var expires := 0
const PASSPHRASE := [KEY_W,KEY_I,KEY_N,KEY_T,KEY_E,KEY_R]
var accumulator := 0.0
var capture := ""
var isolated := false
var disk := Saves.new()
var journal := Journal.new()
var treasury := Treasury.new("",journal)
var write_protected := false
var next_seed := 144
var next_culture := 0
var next_mode := "village"
var next_opponents:=Sim.Frontier.DEFAULT.duplicate(true)
var next_options := G.Options.STANDARD.duplicate()
var watching := false
var own_center := HOME_CAMERA
var own_zoom := DEFAULT_ZOOM
var auto_elapsed := 0.0
var save_issue := ""
# The building sites stay on show until Space hides them.
var sites := false
# Over the roofs: nothing, names, or names and how busy each house is.
var names := 0
var hidden_ui := false
var boat_road:=false
var road_draft: Array = []
var road_start: int:
	get:return -1 if not road_draft else road_draft.front()
# The building looked at from close by, or -1.
var watched := -1
var close_up: bool:
	get:return watched>=0
var prior_center := Vector2.ZERO
var prior_zoom := DEFAULT_ZOOM
# The camera goes along with the party on its way to a village.
var following := false
# The building under the pointer in the window of a site: {cell,kind,side}.
var ghost := {}
var hover := -1
var ship_hint := ""
# Messages that were on the screen already.
var seen := {}
var message := ""
var message_left := 0.0
var down_at := Vector2.ZERO
var down_action := ""
var down_key := ""
var down_right := false
var dragging := false
var pressed := false
# Where the pointer rests while a recording or test has the input off.
var staged_pointer := Vector2(-1,-1)
# The pointer moves the camera over the map in its window.
var charting := ""

# Window dimensions are backing pixels on Retina displays. Leave space for
# the title bar and Dock and use an exact multiple of the 16:10 aspect.
static func fit_window(area: Rect2i, density: float) -> Rect2i:
	var unit := floori(minf(90*density,minf(area.size.x*0.94/16.0,area.size.y*0.91/10.0)))
	var dimensions := Vector2i(16,10)*maxi(1,unit)
	return Rect2i(area.get_center()-dimensions/2,dimensions)

func size_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if isolated and not "--fit-window" in OS.get_cmdline_user_args():
		return
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED or "--resolution" in OS.get_cmdline_args():
		return
	var screen := window.current_screen
	var bounds := fit_window(DisplayServer.screen_get_usable_rect(screen),DisplayServer.screen_get_scale(screen))
	window.size = bounds.size
	window.position = bounds.position

func _ready() -> void:
	Lens.turn=0
	get_tree().auto_accept_quit = false
	sim.begin(144, "village")
	add_child(world)
	daybreak.hide()
	add_child(daybreak)
	plans.game = self
	world.add_child(plans)
	world.move_child(plans,world.life.get_index())
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	isolated = isolated or not capture.is_empty() or "--sandbox" in OS.get_cmdline_user_args()
	if not isolated:
		journal = Journal.new(disk.folder)
		treasury = Treasury.new(disk.folder,journal)
	size_window()
	add_child(sound)
	var silent := not capture.is_empty() or DisplayServer.get_name() == "headless"
	sound.setup(isolated or silent, silent)
	if not isolated or "--title" in OS.get_cmdline_user_args():
		hud.front.open(self)
	if isolated and ("--verify-build" in OS.get_cmdline_user_args() or "--verify-session" in OS.get_cmdline_user_args()):
		load("res://launch_check.gd").run(self)
		return
	if not capture.is_empty():
		set_process_input(false)
		var ticks := 63
		var opening := "village"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--culture="):
				next_culture = clampi(arg.trim_prefix("--culture=").to_int(),0,Sim.Communities.NAMES.size()-1)
			if arg.begins_with("--scenario="):
				opening = arg.trim_prefix("--scenario=")
			if arg.begins_with("--island="):
				next_seed = clampi(arg.trim_prefix("--island=").to_int(),0,999999)
			if arg.begins_with("--landscape="):
				G.Options.choose_coast(next_options,arg.trim_prefix("--landscape=").to_int())
			for key in G.Options.STANDARD:
				var option := "--%s="%key
				if arg.begins_with(option):
					next_options[key] = clampi(arg.trim_prefix(option).to_int(),0,2)
		sim.begin(next_seed,opening,next_culture,next_options)
		if not front:
			sound.select_song(next_culture)
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--ticks="):
				ticks = clampi(arg.trim_prefix("--ticks=").to_int(), 0, 36000)
		for i in ticks:
			sim.advance()
		save_frame()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_safely()

func quit_safely() -> void:
	if not front and not isolated and not write_protected and not store_game("auto"):
		hidden_ui = false
		hud.open("ask/exit_error")
	elif not journal.retry():
		hidden_ui = false
		hud.open("ask/exit_story")
	elif treasury.save()!=OK:
		hidden_ui = false
		hud.open("ask/exit_treasury")
	else:
		shutdown()

func shutdown() -> void:
	set_process(false)
	set_process_input(false)
	sound.shutdown()
	await sound.drain()
	get_tree().quit()

func _exit_tree() -> void:
	# An already queued draw can request another tree while audio drains.
	# This also covers a scene removed without a window close.
	Frames.release()

func store_game(slot: String) -> bool:
	if front:
		return false
	if isolated:
		return true
	if write_protected and slot == "auto":
		save_issue = "Autosave is protected. Save this island in a manual slot."
		return false
	var result := disk.write(slot,sim,own_center if watching else center,own_zoom if watching else magnification,Lens.turn)
	if result != OK:
		save_issue = "Could not save your island. " + error_string(result)
		return false
	save_issue = ""
	if slot == "auto":
		auto_elapsed = 0.0
	return true

func press_reset() -> void:
	pressed = false
	dragging = false
	charting = ""
	down_action = ""
	down_key = ""
	down_right = false
	hidden_ui = false
	hud.drop()
	hud.hits.clear()

func replace_game(town, camera: Vector2, factor: float, bearing:=0) -> void:
	Lens.turn=bearing
	Frames.release()
	front = false
	world.show()
	daybreak.hide()
	press_reset()
	sound.select_song(town.s.culture)
	sim = town
	watching = false
	center = camera
	magnification = clampf(factor,0.52,3.2)
	drop_tools()
	hud.close_all()
	winter=false
	reveal=false
	sequence=0
	set_speed(1)
	accumulator = 0.0
	auto_elapsed = 0.0
	message_left = 0.0
	seen.clear()
	for entry in sim.s.get("reports",[]):read(entry)

# The last automatic save cannot be read. It moves to another name as soon
# as another island is in play, so that this one is saved as usual.
func release_autosave() -> void:
	if write_protected and disk.set_aside("auto")==OK:write_protected=false

func resume_game(slot: String) -> bool:
	if isolated:
		return false
	var record := disk.read(slot)
	if record.is_empty():
		save_issue = "This island comes from another version of the game and cannot be opened." if disk.outdated(slot) else "This save could not be read. The current island is unchanged."
		return false
	var restored := Sim.new()
	restored.restore(record.state)
	replace_game(restored, record.center, record.zoom,record.get("bearing",0))
	release_autosave()
	save_issue = ""
	if record.get("recovered",false):
		tell("The save was damaged. This is the backup before it.")
	if sim.s.has("campaign") and sim.s.campaign.done>0:
		if journal.finish(sim.s)!=OK:
			tell(journal.notice())
	if treasury.collect(sim.s)!=OK:
		tell(treasury.notice())
	return true

func embark(town) -> bool:
	if not isolated:
		release_autosave()
		if front and not write_protected:
			var checkpoint := disk.checkpoint()
			if checkpoint!=OK:
				save_issue = "Could not preserve your last island. " + error_string(checkpoint)
				return false
		elif not front and not store_game("previous"):
			return false
		if not write_protected:
			var saved := disk.write("auto",town,HOME_CAMERA,DEFAULT_ZOOM)
			if saved!=OK:
				save_issue = "Could not save your new island. " + error_string(saved)
				return false
	replace_game(town,HOME_CAMERA,DEFAULT_ZOOM)
	save_issue = ""
	if write_protected:tell("This island is not saved automatically. Use a slot of your own.")
	return true

func begin_island() -> void:
	var town := Sim.new()
	town.begin_free(next_seed,next_mode,next_culture,next_options,next_opponents)
	Artifacts.bring(town,treasury.taken())
	Sim.Research.bring(town,treasury.options(town.s.culture))
	embark(town)

func begin_chapter(port: int, people: int) -> bool:
	if not front or port>journal.unlocked or port not in range(Sim.Lanterns.PORTS.size()):
		return false
	var town := Sim.new()
	Sim.Lanterns.start(town,port,people,treasury.owns(Artifacts.find(port)))
	Artifacts.bring(town,treasury.taken())
	Sim.Research.bring(town,treasury.options(town.s.culture))
	if not embark(town):
		return false
	treasury.collect(town.s)
	hud.open("letter")
	return true

# Stop the game clock on the exact step of completion, even at 4×. The
# saved time is permanent. Resuming the island never repeats this scene.
func step() -> bool:
	var fighting:bool=sim.s.get("siege",{}).get("stage")=="duel"
	var war:bool=sim.rivals.size()>0 and not sim.s.has("lost")
	sim.advance()
	if war and sim.winner():
		drop_tools()
		hud.open("ask/fallen" if sim.s.has("lost") else "ask/alone")
		accumulator=0.0
		return true
	if fighting and sim.s.siege.stage=="ruins":
		drop_tools()
		hud.open("rival")
		accumulator=0.0
		return true
	# What a chapter opens for study stays open, on every island.
	if treasury.behind(sim.s):
		treasury.collect(sim.s)
	if Cairn.record(sim.s).get("resolved",-1)==sim.s.tick:
		unearth()
	if not sim.s.has("campaign") or sim.s.campaign.done!=sim.s.tick:
		return false
	journal.finish(sim.s)
	treasury.collect(sim.s)
	if not write_protected:
		store_game("auto")
	press_reset()
	drop_tools()
	hud.open("arrival")
	accumulator = 0.0
	sound.cue("discovery")
	return true

# The carrier has brought the buried find home. It is the player's for good.
func unearth() -> void:
	treasury.collect(sim.s)
	if not write_protected:
		store_game("auto")
	hud.open("artifact/%d"%Artifacts.find(sim.s.campaign.port))

func save_frame() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--show="):
			for cmd in arg.trim_prefix("--show=").split(","):
				act(cmd)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var result := img.save_png(capture)
	print("Captured ", img.get_size(), " ", capture, " result ", result)
	get_tree().quit(result)

# Godot 4.8 cycles RID validators after 0x7ffffffe allocations. Some Metal
# objects live for the whole session. Keep redraws out of their initial range
# on later cycles by consuming only bare IDs, never allocating GPU buffers.
const RID_PERIOD := 0x7ffffffe
const RID_MARGIN := 65536

static func reserve_startup_ids() -> void:
	var current := rid_allocate_id()
	var phase := current % RID_PERIOD
	if phase >= RID_PERIOD - RID_MARGIN:
		for i in RID_PERIOD - phase + RID_MARGIN:
			rid_allocate_id()
	elif current >= RID_PERIOD and phase < RID_MARGIN:
		for i in RID_MARGIN - phase:
			rid_allocate_id()

func _process(delta: float) -> void:
	reserve_startup_ids()
	# A still capture has already advanced the requested number of ticks.
	# Loading time must not affect its carriers, weather or animation phase.
	if not capture.is_empty():
		delta = 0.0
	var size := get_viewport_rect().size
	hud.fit(size,get_viewport().get_final_transform().get_scale().x)
	if front:
		daybreak.render(size)
		sound.mix_frame(delta,false,false,0.0)
		hud.queue_redraw()
		return
	var halted := hud.halted()
	if not halted:
		run(delta)
	aim(delta,size)
	message_left -= delta
	while not sim.notices.is_empty():
		var note: Dictionary = sim.notices.pop_front()
		sound.cue("discovery" if note.event in FANFARES else "bell")
	plans.z_index = 1 if road_draft or ghost or shown().closing else 0
	world.life.focus = watched
	world.life.yard = -1 if close_up or hidden_ui else hud.building()
	world.life.tracking = following
	shown().uncover(reveal or sim.s.has("lost"))
	world.render(shown(), center, magnification, size, accumulator / Sim.STEP)
	sound.mix_frame(delta,world.weather.pouring(shown()),halted,world.weather.night)
	if not sound.silent and not halted and speed>0:
		sound.work.update(shown(),sim.s.mission.cell if following else watched,center,magnification,size,sound,delta)
	look(size)
	plans.queue_redraw()
	hud.queue_redraw()

func run(delta:float) -> void:
	if not isolated and not write_protected:
		auto_elapsed += delta
		if auto_elapsed >= 60:
			auto_elapsed = 0.0
			if not store_game("auto"):
				tell(save_issue)
	accumulator += minf(delta, 0.2) * speed * GAME_SECONDS_PER_SECOND
	while accumulator + 1e-10 >= Sim.STEP:
		accumulator = maxf(0.0,accumulator - Sim.STEP)
		if step():
			break
	if not is_processing_input() or Input.is_key_pressed(KEY_META) or Input.is_key_pressed(KEY_CTRL):return
	var move := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_S): move.y += 1
	if Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_D): move.x += 1
	if not move.is_zero_approx():
		release_camera()
		pan(move.limit_length() * (600.0 * delta / magnification))

# Keep the camera on what it follows and over the island.
func aim(delta:float,_size:Vector2) -> void:
	if following and (sim.s.mission.is_empty() or watching):following=false
	if following:
		var target := Landscape.Life.Visits.point(sim.s.mission,accumulator/Sim.STEP,sim.s)
		center = center.lerp(target+Vector2(0,-8),1.0-exp(-14.0*delta))
	if close_up and not shown().s.sites.has(watched):release_camera()
	if close_up:
		var job := Landscape.Life.field(shown(),watched,accumulator/Sim.STEP)
		if not job.is_empty():
			var goal: Vector2 = job.pos+Vector2(39,-24)
			center = goal if speed==0 or capture else center.lerp(goal,1.0-exp(-9*delta))
	var bounds := Vector2(1211,713)*G.Options.scale_of(shown().s) if shown().s.options["size"]==2 else Vector2(1103,651)
	if Lens.turn%2:bounds=Vector2(2*bounds.y,.5*bounds.x)
	center = center.clamp(-bounds,bounds)

# What lies under the pointer.
func look(size:Vector2) -> void:
	var pointer := pointer_position()
	hover = -1
	ship_hint = ""
	ghost = {}
	if hidden_ui or dragging or hud.held or hud.halted() or not Rect2(Vector2.ZERO,size).has_point(pointer):return
	if hud.hit(hud.here(pointer)):
		for pane in hud.panes:
			if pane.page.has_method("ghost"):ghost=pane.page.ghost()
		return
	hover = pick(pointer)
	if not road_draft:
		var ship:=ship_at(pointer)
		if ship>=0:
			hover = -1
			ship_hint = Sim.Ships.title(shown().s,Sim.Ships.find(shown().s,ship))

func ship_at(point:Vector2) -> int:
	return Shipping.at(shown(),world.to_local(point),accumulator/Sim.STEP)

func pointer_position() -> Vector2:
	return get_viewport().get_mouse_position() if is_processing_input() else staged_pointer

# One quiet line for an order that cannot be carried out.
func tell(text: String) -> void:
	message = text
	message_left = 3.5

static func trace(entry:Dictionary) -> Array:
	return [entry.tick,entry.cell,entry.message]

func read(entry:Dictionary) -> void:
	seen[trace(entry)]=true

func unread() -> int:
	return sim.s.get("reports",[]).filter(func(entry):return not seen.has(trace(entry))).size()

func release_camera() -> void:
	following = false
	watched = -1

# Give up whatever was being laid out.
func drop_tools() -> void:
	release_camera()
	drop_road()
	ghost = {}

func drop_road() -> void:
	road_draft = []
	boat_road = false
	hud.close_sort("way")

func start_road(cell:int,water:=false) -> void:
	drop_tools()
	road_draft = [cell]
	boat_road = water

# Escape: first what lies on top, then the options.
func cancel() -> void:
	if hidden_ui:hidden_ui = false
	elif road_draft:drop_road()
	elif hud.top():
		if not hud.top().page.halts():hud.close(hud.top().key)
	elif front:pass
	elif close_up:act("watch")
	elif watching:visit()
	else:hud.open("options")

func turn_view(amount:int) -> void:
	center=G.reorient(center,amount)
	own_center=G.reorient(own_center,amount)
	prior_center=G.reorient(prior_center,amount)
	Lens.turn=(Lens.turn+amount)&3
	plans.queue_redraw()
	world.render(shown(),center,magnification,get_viewport_rect().size,accumulator/Sim.STEP)

func set_speed(rate: int) -> void:
	speed = rate
	if rate > 0:
		last_speed = rate

func zoom_at(factor: float, point: Vector2) -> void:
	var delta := point - get_viewport_rect().size / 2
	var old := magnification
	magnification = clampf(old * factor, 0.52, 3.2)
	pan(delta * (1.0/old - 1.0/magnification))

# Store the ground point under the camera, so saves and charts stay
# in plot coordinates even while a crew is remodelling the hillside.
func pan(distance:Vector2) -> void:
	var s:Dictionary=shown().s
	center=Lens.flatten(s,Lens.lift(s,center)+distance)

func screen(foot:Vector2,offset:=Vector2.ZERO) -> Vector2:
	return world.to_global(Lens.lift(shown().s,foot)+offset)

func shown():
	return sim.rival if watching else sim

func visit() -> void:
	if not sim.rival:
		return
	drop_tools()
	hud.close_all()
	watching = not watching
	if watching:
		own_center = center
		own_zoom = magnification
		center = HOME_CAMERA
		magnification = DEFAULT_ZOOM
	else:
		center = own_center
		magnification = own_zoom

# At a quarter turn the rows stand only 32 pixels apart, closer than the
# flag picture is tall. Test the pole of the nearest point and of its
# neighbours, front first; flags never stand side by side.
func flag_at(pos: Vector2) -> int:
	var s:Dictionary=shown().s
	var near:=Lens.nearest(s,pos+Vector2(-6,16))
	if near<0:return -1
	var best:=-1
	for cell in [near]+G.FAN.map(func(d):return near+d):
		if shown().sections.flags.has(cell) and Rect2(Lens.ground(s,cell)-Vector2(5,35),Vector2(27,39)).has_point(pos):
			if best<0 or Lens.ground(s,cell).y>Lens.ground(s,best).y:best=cell
	return best

func pick(point: Vector2) -> int:
	var pos := world.to_local(point)
	var town=shown()
	if sites and not road_draft:
		var marked:=plans.mark_at(town,pos)
		if marked>=0:return marked
	var flag:=flag_at(pos)
	if flag>=0:return flag
	var ground:=Lens.nearest(town.s,pos)
	# A building stands for its entrance while a road is laid. Keep the
	# pointer, forecast and eventual link at that same vertex.
	if road_draft:return road_stop(ground)
	var best := -1
	var depth := -INF
	if not watching:
		if Gateway.covers(town.s,pos):
			best = Gateway.Gate.at(town.s)
			depth = Lens.pos(best).y
		var places:Array=town.s.landmarks.keys().filter(func(n):return town.s.landmarks[n].found>=0 and town.Landmarks.blocks(town.s,n))
		if Cairn.covers(town.s,Cairn.at(town.s)):places.append(Cairn.at(town.s))
		for n in places:
			var diff := pos - Lens.ground(town.s,n)
			if absf(diff.x)<40 and diff.y <= 18 and diff.y >= -52:
				best = n
				depth = Lens.pos(n).y
	for rival in town.rivals:
		for cell in rival.s.sites:
			var p := pos - Lens.ground(town.s,cell)
			var on:bool=world.life.Pen.hall_covers(rival.s,cell,p) if G.hall(rival.s,cell) else absf(p.x)<34. and p.y<=12. and p.y>=-52.
			var near:float=Lens.pos(cell).y+world.life.Pen.nearness(rival.s,cell)
			if near>depth and on and town.charted(cell):
				best = cell
				depth = near
	for cell in town.s.sites:
		var near:float=Lens.pos(cell).y+world.life.Pen.nearness(town.s,cell)
		var p := pos - Lens.ground(town.s,cell)
		if near<=depth:continue
		var covers:=absf(p.x)<34. and p.y<=12. and p.y>=-52.
		if G.hall(town.s,cell):
			covers=world.life.Pen.hall_covers(town.s,cell,p)
		if covers:
			best = cell
			depth = near
	return best if best>=0 else ground

func read_only() -> bool:
	return watching or sim.s.has("lost") or (sim.s.has("siege") and (sim.s.siege.stage=="duel" or Sim.Siege.fallen(sim.s)))

# Every button is a command. One that begins with a full stop is meant for
# the window it stands in; one about a place goes to interface/orders.gd.
func act(command: String, key:="") -> void:
	var words := Array(command.split("/"))
	if command.begins_with("."):
		var page=hud.page_of(key)
		if page:page.act(words)
		return
	var rest := command.trim_prefix(words[0]+"/")
	var arg:String = words[1] if words.size() > 1 else ""
	match words[0]:
		"open": hud.open(rest,hud.spot(int(words[2])) if words[1]=="raze" else Vector2.INF)
		"close": hud.close(rest)
		"toggle": hud.toggle(rest)
		"title":
			if write_protected and not front:hud.open("ask/unsaved")
			elif front or store_game("auto"):hud.front.open(self)
			else:tell(save_issue)
		"leave_now":hud.front.open(self)
		"continue":
			if front:resume_game("auto")
		"begin":
			if front:begin_island()
		"setsail":begin_chapter(int(words[1]),int(words[2]))
		"quit":quit_safely()
		"shutdown":shutdown()
		"retry":
			journal.retry()
			if not front:treasury.collect(sim.s)
			treasury.save()
		"full":
			var window := get_window()
			window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"sound":sound.toggle(arg)
		_:
			if not front and not Orders.handle(self,words):travel(words[0],arg)

# Commands about the view and the clock.
func travel(word:String,arg:String) -> void:
	match word:
		"sites":sites = not sites
		"names":names = (names+1)%3
		"pause":set_speed(last_speed if not speed else 0)
		"turn":turn_view(int(arg))
		"zoom":zoom_at(1.22 if arg=="in" else .82,get_viewport_rect().size/2)
		"visit":visit()
		"home":
			release_camera()
			center = HOME_CAMERA
			magnification = DEFAULT_ZOOM
		"go":
			release_camera()
			center = Lens.pos(int(arg))
		"seek":
			var ship:=Sim.Ships.find(shown().s,int(arg))
			if not ship:return
			release_camera()
			center = Shipping.pose(shown(),ship,accumulator/Sim.STEP).pos
			hud.open("ship/"+arg)
		"journey":
			if sim.s.mission.is_empty():return
			hud.close_sort("place")
			release_camera()
			following = true
		"watch":
			if close_up:
				center = prior_center
				magnification = prior_zoom
				watched = -1
			elif shown().s.sites.has(int(arg)):observe(int(arg))
		"endroad":
			if road_draft.size()<2:return
			var why:=finish_road(road_draft)
			if why:tell(why)
		"undoroad":
			if road_draft.size()>1:road_draft = road_draft.slice(0,-1)
			hud.close_sort("way")
		"dropway":drop_road()
		"challenge":
			if read_only() or not sim.rival:return
			var why:String=Sim.Siege.challenge(sim)
			if why:tell(why)
			else:set_speed(last_speed)
		"recover":
			if sim.s.get("siege",{}).get("stage")=="ruins" and Sim.Siege.won(sim.s):Sim.Siege.send(sim)
		"giveup":
			hud.close_sort("ask")
			hud.close_sort("options")
			drop_tools()
			var why:=sim.surrender()
			if why:tell(why)
		"nextchapter":
			if sim.s.get("campaign",{}).get("done",0)<=0:return
			var port:int=sim.s.campaign.port
			act("title")
			if front:hud.open("route/%d"%mini(port+1,Sim.Lanterns.PORTS.size()-1))

# Look at a building from close by, at its water if it works there.
func observe(cell:int) -> void:
	drop_road()
	following = false
	prior_center = center
	prior_zoom = magnification
	watched = cell
	center = Lens.pos(cell)+Vector2(15,-13)
	magnification = 3.2
	var kind:String=shown().s.sites[cell].kind
	if shown().s.sites[cell].ready and kind in ["pier","wharf","yard"]:
		var lane: PackedVector2Array = Landscape.Life.Activity.harbour(shown())[cell]
		center = Lens.pos(cell).lerp(lane[0]+lane[1]*(.55 if kind=="pier" else .12),0.5)+Vector2(48,-23)

func end_issue() -> String:
	return Sim.Sea.warning(sim,road_draft) if boat_road else Sim.Streets.end_issue(sim,road_draft)

func extend_road(target:int) -> Array:
	return Sim.Sea.extend(sim,road_draft,target) if boat_road else Sim.Streets.extend(sim,road_draft,target)

func finish_road(path:Array) -> String:
	var why:String=Sim.Sea.lay(sim,path) if boat_road else sim.lay_road(path)
	if why:return why
	drop_road()
	sound.cue("place")
	return ""

func road_stop(cell:int) -> int:
	return sim.front(cell) if sim.s.sites.has(cell) else cell

# As in Settlers II: a click leads the road on, one on a flag finishes it,
# one on its own way shortens it and one on its end asks what to do.
func road_click(cell:int) -> String:
	var stop:=road_stop(cell)
	if stop==road_draft.back():
		if road_draft.size()>1:hud.open("way/%d"%stop,hud.spot(stop))
		return ""
	hud.close_sort("way")
	if stop in road_draft:
		road_draft=road_draft.slice(0,road_draft.find(stop)+1)
		return ""
	if not boat_road and not sim.road_point(stop):return "No road can lead here"
	var route:=extend_road(stop)
	if not route:return "No open water leads here" if boat_road else "No way leads here"
	if sim.s.markers.has(stop):return finish_road(route)
	road_draft=route
	return ""

func world_click(cell: int) -> void:
	if cell<0:return
	var town=shown()
	var s:Dictionary=town.s
	var near:=hud.spot(cell)
	if road_draft:
		var why:=road_click(cell)
		if why:tell(why)
	elif s.sites.has(cell) and not s.sites[cell].has("taken"):
		hud.open("house/%d"%cell,near)
	elif watching:pass
	elif Sim.Invasion.target(town.rivals,cell):
		if town.sees(cell) and Sim.Invasion.valid_target(Sim.Invasion.target(town.rivals,cell),cell):hud.open("attack/%d"%cell,near)
		elif town.sees(cell) and Sim.Invasion.target(town.rivals,cell).s.sites[cell].kind==Sim.Research.KIND:hud.open("research/%d"%cell,near)
		else:tell("Only a Hall or a manned garrison in sight can be attacked")
	elif s.get("burns",{}).has(cell):
		tell(Sim.Fire.status(s,cell))
	elif Gateway.Gate.covers(s,cell) and Gateway.Gate.found(s):
		hud.open("place/%d"%Gateway.Gate.at(s),near)
	elif Cairn.covers(s,cell) or s.landmarks.get(cell,{}).get("found",-1) >= 0 and town.Landmarks.blocks(s,cell):
		hud.open("place/%d"%cell,near)
	elif not hud.open("ground/%d"%cell,near):
		hud.close_sort("ground")
		if town.sees(cell) and not read_only():tell(obstacle(cell))

# Why nothing can be done at a place.
func obstacle(cell:int) -> String:
	if not sim.s.land.has(cell):return ""
	if not sim.territory.has(cell):return "This land is not yours"
	var why:String=sim.can_build(cell,"well",false)
	return why if why else str(sim.flag_issue(cell))

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:key(event)
		return
	if hidden_ui:
		return
	if event is InputEventMouseButton:
		mouse_button(event)
	elif event is InputEventMouseMotion:
		if hud.drag(hud.here(event.position)):return
		if charting:chart(event.position)
		elif pressed and (dragging or event.position.distance_to(down_at) > 5.0) and not front:
			dragging = true
			release_camera()
			pan(-event.relative / magnification)
	elif front:
		return
	elif event is InputEventMagnifyGesture:
		zoom_at(event.factor, event.position)
	elif event is InputEventPanGesture:
		var pane=hud.under(hud.here(event.position))
		if pane:pane.page.wheel(signi(roundi(event.delta.y*4)))
		else:
			release_camera()
			pan(event.delta * TRACKPAD_PAN / magnification)

func chart(point:Vector2) -> void:
	var page=hud.page_of(charting)
	if not page:return
	release_camera()
	center = page.look(hud.here(point))

func mouse_button(event: InputEventMouseButton) -> void:
	var point:=hud.here(event.position)
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if not event.pressed:return
		var up:bool=event.button_index==MOUSE_BUTTON_WHEEL_UP
		var pane=hud.under(point)
		if pane:pane.page.wheel(-1 if up else 1)
		elif not front:zoom_at(1.12 if up else 1.0/1.12,event.position)
		return
	if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
		return
	var current := hud.hit(point)
	if event.pressed:
		down_at = event.position
		down_action = current
		down_right = event.button_index==MOUSE_BUTTON_RIGHT
		var pane=hud.under(point)
		down_key = pane.key if pane else ""
		pressed = current.is_empty() or event.button_index == MOUSE_BUTTON_MIDDLE
		dragging = false
		if event.button_index==MOUSE_BUTTON_LEFT:
			hud.grab(point)
			if current==".look":
				charting = down_key
				chart(event.position)
		return
	if hud.held:hud.drop()
	elif not dragging and not charting and current == down_action:
		if event.button_index==MOUSE_BUTTON_RIGHT:dismiss()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if current:
				if current not in ["block","frame"]:
					sound.cue("touch")
					act(current,down_key)
			elif pressed and not front and not hud.halted():
				var ship:=-1 if road_draft else ship_at(event.position)
				if ship>=0:hud.open("ship/%d"%ship,point)
				else:world_click(pick(event.position))
	pressed = false
	dragging = false
	charting = ""

# A right click closes the window under it, or takes back a step.
func dismiss() -> void:
	if down_key:
		var pane=hud.find(down_key)
		if pane and not pane.page.halts():hud.close(down_key)
	elif road_draft.size()>1:act("undoroad")
	elif road_draft:drop_road()

func playtest_key(event:InputEventKey) -> bool:
	var code:=event.keycode
	if event.alt_pressed and not event.is_command_or_control_pressed():
		sequence=0
		# Option produces symbols on some Mac keyboards.
		if event.physical_keycode in range(KEY_1,KEY_6+1):code=event.physical_keycode
		if winter and code in range(KEY_1,KEY_6+1):
			set_speed(1+code-KEY_1)
			tell("Clock %d×"%speed)
			return true
		return false
	if event.is_command_or_control_pressed():
		sequence=0
		return false
	if winter and code==KEY_F7:
		reveal=not reveal
		shown().uncover(reveal or sim.s.has("lost"))
		tell("Fog lifted" if reveal else "Fog restored")
		return true
	if winter and code==KEY_F8:
		if not Sim.Research.on(sim.s):tell("Nobody studies on this island")
		else:tell("All research is open on this island" if Sim.Research.unlock(sim.s) else "All research is open already")
		return true
	var now:=Time.get_ticks_msec()
	if now>expires or code!=PASSPHRASE[sequence]:sequence=0
	if code!=PASSPHRASE[sequence]:return false
	expires=now+1700
	sequence+=1
	if sequence==PASSPHRASE.size():
		winter=true
		sequence=0
		tell("Winter. F7 for fog, F8 for all research, Option + 1–6 for speed")
	return true

func key(event: InputEventKey) -> void:
	var code:=event.keycode
	var command:=event.is_command_or_control_pressed()
	match code:
		KEY_F11:
			act("full")
			return
		KEY_F12:
			if not hud.halted():act("toggle/options")
			return
	var pane=hud.top()
	if pane and pane.page.has_method("press") and pane.page.press(code):return
	if code==KEY_ESCAPE:
		cancel()
		return
	if front:
		sequence=0
		if not pane:hud.front.press(self,code)
		return
	if hud.halted() or playtest_key(event):return
	if code==KEY_F2 or code==KEY_S and command:
		act("open/saves/save")
		return
	if command:return
	match code:
		KEY_SPACE:act("sites")
		KEY_M:act("toggle/menu")
		KEY_L:act("toggle/map")
		KEY_N:act("toggle/mail")
		KEY_I:act("toggle/stock")
		KEY_C:act("names")
		KEY_H,KEY_HOME:act("home")
		KEY_P,KEY_PAUSE:act("pause")
		KEY_R:
			if hud.has_sort("ground"):act(".turn/%d"%(-1 if event.shift_pressed else 1),hud.key_of("ground"))
		KEY_Q:act("turn/%d"%(-1 if event.shift_pressed else 1))
		KEY_BACKSPACE:
			if road_draft.size()>1:act("undoroad")
		KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:act("zoom/in")
		KEY_MINUS,KEY_KP_SUBTRACT:act("zoom/out")
		KEY_F10:
			hidden_ui = not hidden_ui
			pressed = false
			dragging = false
