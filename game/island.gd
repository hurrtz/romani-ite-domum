extends Node2D

const Lens=preload("view/lens.gd")

const Invitations = preload("interface/invitations.gd")
const Selling = preload("interface/selling.gd")
const Storage = preload("interface/storage.gd")
const Inquiries = preload("interface/inquiries.gd")
const Census = preload("interface/census.gd")
const Workforce = preload("interface/workforce.gd")
const Priorities = preload("interface/priorities.gd")
const Statistics = preload("interface/statistics.gd")
const Shipment = preload("interface/shipment.gd")
const Skipper = preload("interface/skipper.gd")
const Quay = preload("interface/quay.gd")
const Logbook = preload("interface/logbook.gd")
const Campaign = preload("interface/campaign.gd")
const Welcome = preload("interface/welcome.gd")
const Frames = preload("view/frames.gd")
const Daybreak = preload("view/daybreak.gd")
const FreePlay = preload("interface/free_play.gd")
const Chart = preload("interface/chart.gd")
const Handbook = preload("interface/handbook.gd")
const Recipes = preload("interface/recipes.gd")
const Orders = preload("interface/orders.gd")
const Crossing = preload("core/crossing.gd")
const Sound = preload("audio/sound.gd")
const Sim = preload("core/voyage.gd")
const G = preload("core/grid.gd")
const Book = preload("core/catalog.gd")
const Landscape = preload("view/landscape.gd")
const Saves = preload("storage/saves.gd")
const Journal = preload("storage/journal.gd")
const Plans = preload("view/plans.gd")
const Hud = preload("interface/hud.gd")
const HOME_CAMERA := Vector2(16, 25)
const DEFAULT_ZOOM := 1.6
const GAME_SECONDS_PER_SECOND := 1./preload("core/calendar.gd").REAL_SECONDS

var selling := Selling.new()
var storage := Storage.new()
var inquiry := Inquiries.new()
var workforce := Workforce.new()
var census:=Census.new()
var shipment := Shipment.new()
var skipper := Skipper.new()
var council := Orders.new()
var chart := Chart.new()
var recipes := Recipes.new()
var sound := Sound.new()
var sim := Sim.new()
var front := false
var campaign := Campaign.new()
var welcome := Welcome.new()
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
var slot_info := {}
var shelf := "Village"
var hall_relics:=false
var reports:=preload("interface/reports.gd").new()
var commodity := ""
var allocation := {}
var demand_page := 0
var chosen_slot := ""
var write_protected := false
var next_seed := 144
var next_culture := 0
var next_mode := "village"
var free_play := FreePlay.new()
var next_options := G.Options.STANDARD.duplicate()
var watching := false
var own_center := HOME_CAMERA
var own_zoom := DEFAULT_ZOOM
var auto_elapsed := 0.0
var save_issue := ""
var site_actions:=preload("interface/site_actions.gd").new()
var palette := false
var chosen_plot := -1
var group := "Craft"
var tool := ""
# The building sites stay on show until Space hides them.
var sites := false
var kind := ""
var auto_road := false
var building_info := false
var facing := Sim.Entrances.AUTO
var preview_side := G.SIDE
var traffic := false
var fold_goal := false
var hidden_ui := false
var boat_road:=false
var road_draft: Array = []
var road_start: int:
	get:return -1 if not road_draft else road_draft.front()
var nursery := -1
var selected := -1
var close_up := false
var prior_center := Vector2.ZERO
var prior_zoom := DEFAULT_ZOOM
var suggested := -1
var survey := {}
var hover := -1
var topic := 0
var modal := ""
var message := ""
var message_left := 0.0
var down_at := Vector2.ZERO
var down_action := ""
var dragging := false
var pressed := false
var moving_map := false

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
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	isolated = isolated or not capture.is_empty() or "--sandbox" in OS.get_cmdline_user_args()
	if not isolated:
		journal = Journal.new(disk.folder)
	size_window()
	add_child(sound)
	var silent := not capture.is_empty() or DisplayServer.get_name() == "headless"
	sound.setup(isolated or silent, silent)
	building_info=is_same(sound.prefs.get_value("view","building_info",false),true)
	if not isolated or "--title" in OS.get_cmdline_user_args():
		welcome.open(self)
	elif not silent:
		sound.narrator.speak("welcome")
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
		modal = "exit_error"
	elif not journal.retry():
		hidden_ui = false
		modal = "exit_story"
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
	moving_map = false
	down_action = ""
	hidden_ui = false
	hud.hits.clear()

func replace_game(town, camera: Vector2, factor: float, bearing:=0) -> void:
	Lens.turn=bearing
	Frames.release()
	front = false
	world.show()
	daybreak.hide()
	press_reset()
	sound.narrator.clear()
	sound.select_song(town.s.culture)
	sim = town
	watching = false
	center = camera
	magnification = clampf(factor,0.52,3.2)
	reset_tools()
	modal = ""
	winter=false
	reveal=false
	sequence=0
	set_speed(1)
	accumulator = 0.0
	auto_elapsed = 0.0
	message_left = 0.0
	traffic = false
	fold_goal = false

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
		tell("Recovered the last valid backup")
	else:
		tell("Welcome back to " + sim.town_name())
	if sim.s.has("campaign") and sim.s.campaign.done>0:
		if journal.finish(sim.s)!=OK:
			tell(journal.notice())
	sound.narrator.speak("resume")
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
	if modal=="new":
		hud.accept_preview(town.s.seed)
	replace_game(town,HOME_CAMERA,DEFAULT_ZOOM)
	save_issue = ""
	tell("Welcome to " + sim.town_name() if not write_protected else "Autosave is off. Use a manual slot.")
	return true

func begin_island() -> void:
	var town := Sim.new()
	town.begin_free(next_seed,next_mode,next_culture,next_options)
	if embark(town):
		sound.narrator.speak("race" if next_mode=="race" else "shore")

func begin_chapter(port: int, people: int) -> bool:
	if not front or port>journal.unlocked or port not in range(Sim.Lanterns.PORTS.size()):
		return false
	var town := Sim.new()
	Sim.Lanterns.start(town,port,people)
	if not embark(town):
		return false
	sound.narrator.speak("story%d"%port)
	return true

# Stop the game clock on the exact step of completion, even at 4×. The
# saved time is permanent. Resuming the island never repeats this scene.
func step() -> bool:
	var fighting:bool=sim.s.get("siege",{}).get("stage")=="duel"
	sim.advance()
	if fighting and sim.s.siege.stage=="ruins":
		reset_tools()
		modal="siege"
		accumulator=0.0
		return true
	if not sim.s.has("campaign") or sim.s.campaign.done!=sim.s.tick:
		return false
	journal.finish(sim.s)
	if not write_protected:
		store_game("auto")
	press_reset()
	modal = "arrival"
	accumulator = 0.0
	sound.narrator.clear()
	sound.narrator.speak("landfall%d"%sim.s.campaign.port)
	sound.cue("discovery")
	return true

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

func _process(delta: float) -> void:
	# A still capture has already advanced the requested number of ticks.
	# Loading time must not affect its carriers, weather or animation phase.
	if not capture.is_empty():
		delta = 0.0
	var size := get_viewport_rect().size
	if modal=="new":
		free_play.clock += delta
	elif modal=="campaign":
		campaign.clock += delta
	if front:
		daybreak.render(size)
		sound.dance.stop()
		sound.mix_frame(delta,false,modal!="title",0.0)
		hud.queue_redraw()
		return
	if modal.is_empty():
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
		var move := Vector2.ZERO
		if is_processing_input():
			move = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			if Input.is_key_pressed(KEY_W): move.y -= 1
			if Input.is_key_pressed(KEY_S) and not Input.is_key_pressed(KEY_META): move.y += 1
			if Input.is_key_pressed(KEY_A): move.x -= 1
			if Input.is_key_pressed(KEY_D): move.x += 1
		if not move.is_zero_approx():
			release_camera()
			pan(move.limit_length() * (600.0 * delta / magnification))
	if shipment.key>=0:
		shipment.refresh(self,delta)
	if skipper.id>=0:
		skipper.refresh(self,delta)
	if council.following and (sim.s.mission.is_empty() or watching):
		council.following = false
	if council.following:
		var target := Landscape.Life.Visits.point(sim.s.mission,accumulator/Sim.STEP,sim.s)
		center = center.lerp(target+Vector2(0,-8),1.0-exp(-14.0*delta))
	if workforce.site>=0:
		workforce.refresh(self)
	if close_up and selected>=0:
		var job := Landscape.Life.field(shown(),selected,accumulator/Sim.STEP)
		if shown().s.sites.get(selected,{}).get("kind")=="pavilion":
			var s: Dictionary=shown().s
			if s.get("fair",{}).get("site")==selected and Landscape.Life.Guests.travelling(s):
				job={"pos":Landscape.Life.Guests.centre(s,accumulator/Sim.STEP)}
			else:
				job={"pos":Lens.pos(selected)+Vector2(0,13)}
		if not job.is_empty():
			var aim: Vector2 = job.pos+Vector2(39,-24)
			center = aim if speed==0 or capture else center.lerp(aim,1.0-exp(-9*delta))
	world.life.tracking = council.following
	var bounds := Vector2(1211,713)*G.Options.scale_of(shown().s) if shown().s.options["size"]==2 else Vector2(1103,651)
	if Lens.turn%2:bounds=Vector2(2*bounds.y,.5*bounds.x)
	center = center.clamp(-bounds,bounds)
	message_left -= delta
	if message_left <= 0 and not sim.notices.is_empty():
		var note: Dictionary = sim.notices.pop_front()
		tell(note.text)
		var speaking := sound.narrator.speak(note.event)
		if note.event in ["discovery","united","victory","recovered","light","launch"]:
			sound.cue("discovery")
		elif not speaking:
			sound.cue("bell")
	plans.z_index = 1 if palette or traffic or not tool.is_empty() or modal=="cut" or shown().closing else 0
	world.life.parcel=shipment.key
	world.life.subject = shipment.runner if shipment.key>=0 else -1
	world.life.show_marker = not hidden_ui
	world.life.focus = selected if close_up else -1
	world.life.yard = selected if not close_up and not hidden_ui and idle() and modal.is_empty() else -1
	shown().revealed=reveal
	world.render(shown(), center, magnification, size, accumulator / Sim.STEP)
	if not sound.silent and sound.music and modal.is_empty() and speed>0:
		sound.dance.listen(shown(),speed,GAME_SECONDS_PER_SECOND,accumulator,center,magnification,size)
	else:
		sound.dance.stop()
	sound.mix_frame(delta,shown().raining(),not modal.is_empty(),world.weather.night)
	if not sound.silent and modal=="" and speed>0:
		var listen: int = sim.s.mission.cell if council.following else world.life.focus
		sound.work.update(shown(),listen,center,magnification,size,sound,delta)
	var pointer := pointer_position()
	hover = -1
	if modal.is_empty() and not hidden_ui and not dragging and hud.hit(pointer) == "" and Rect2(Vector2.ZERO, size).has_point(pointer):
		hover = pick(pointer)
		if tool=="build" and facing==Sim.Entrances.AUTO and sim.open_land.has(hover):
			var link:=Sim.Entrances.plan(sim,hover,auto_road,Sim.Entrances.AUTO,kind)
			if link:preview_side=link[1]-hover
	plans.queue_redraw()
	hud.queue_redraw()

func pointer_position() -> Vector2:
	return get_viewport().get_mouse_position() if is_processing_input() else Vector2(-1,-1)

func tell(text: String) -> void:
	message = text
	message_left = 2.8

func release_camera() -> void:
	shipment.clear()
	skipper.following=false
	council.following = false
	close_up = false

func reset_tools() -> void:
	release_camera()
	skipper.clear()
	workforce.clear()
	palette = false
	chosen_plot = -1
	selected = -1
	suggested = -1
	tool = "plots" if sites and not watching else ""
	kind = ""
	facing=Sim.Entrances.AUTO
	preview_side=G.SIDE
	road_draft = []
	boat_road=false
	nursery = -1

# No planning tool in hand. The building sites may stay on show then.
func idle() -> bool:
	return tool in ["","plots"]

func cancel(menu_if_idle := false) -> void:
	if hidden_ui:
		hidden_ui = false
	elif modal=="new" and free_play.editing:
		free_play.enter(self,KEY_ESCAPE)
	elif front:
		modal = "saves" if modal=="restore" else "title"
		save_issue = ""
	elif modal=="new":
		modal = "menu"
		save_issue = ""
	elif modal=="roadtip":
		modal=""
		road_draft=[]
		boat_road=false
	elif modal in ["site","catalogue"]:
		reset_tools()
		modal=""
	elif not modal.is_empty():
		modal = ""
		save_issue = ""
	elif road_start >= 0:
		road_draft = []
		boat_road=false
	elif council.following:
		council.following = false
	elif workforce.site>=0:
		workforce.toggle(self)
	elif palette or not idle() or selected >= 0 or shipment.key>=0 or skipper.id>=0:
		reset_tools()
	elif watching:
		visit()
	elif menu_if_idle:
		modal = "menu"

func turn_view(amount:int) -> void:
	center=G.reorient(center,amount)
	own_center=G.reorient(own_center,amount)
	prior_center=G.reorient(prior_center,amount)
	Lens.turn=(Lens.turn+amount)&3
	plans.freight_lines.clear()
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
	reset_tools()
	modal = ""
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
	if palette or tool in ["plots","build"]:
		var marked:=plans.mark_at(shown(),pos)
		if marked>=0:return marked
	if palette:
		var lot:=Lens.nearest(shown().s,pos)
		# A click on a building's picture selects the building, not the ground hidden behind it.
		if sim.open_land.has(lot) and sim.capacity(lot) and not plans.covered(sim,lot,pos):return lot
	var flag:=flag_at(pos)
	if flag>=0 and tool in ["","plots","remove","road","marker"]: return flag
	if tool in ["","plots","remove"]:
		var best := -1
		var depth := -INF
		if tool!="remove" and not watching:
			if Logbook.Gateway.covers(sim.s,pos):
				best = Logbook.Gate.at(sim.s)
				depth = Lens.pos(best).y
			for n in sim.s.landmarks:
				if sim.s.landmarks[n].found < 0 or not sim.Landmarks.blocks(sim.s,n):
					continue
				var diff := pos - Lens.ground(sim.s,n)
				if absf(diff.x)<40 and diff.y <= 18 and diff.y >= -52:
					best = n
					depth = Lens.pos(n).y
		for cell in shown().s.sites:
			var base := Lens.pos(cell)
			var p := pos - Lens.ground(shown().s,cell)
			if base.y<=depth:continue
			var covers:=absf(p.x)<34. and p.y<=12. and p.y>=-52.
			if cell==G.HOME and tool!="remove":
				var s: Dictionary=shown().s
				covers=world.life.Pen.hall_at(s.culture,Lens.side(s.sites[cell].facing),p)
			if covers:
				best = cell
				depth = base.y
		if best >= 0:
			return best
	var ground:=Lens.nearest(shown().s,pos)
	# A building in the road tool is shorthand for its entrance. Keep
	# the pointer, forecast and eventual link at that same vertex.
	return road_stop(ground) if tool=="road" else ground

# A click on a ship opens its card.
func hail(point:Vector2) -> bool:
	if not idle() or palette:return false
	var ship:=Skipper.Shipping.at(shown(),world.to_local(point),accumulator/Sim.STEP)
	if ship<0:return false
	sound.cue("touch")
	act("ship/"+str(ship))
	return true

func read_only() -> bool:
	return watching or (sim.s.has("siege") and (sim.s.siege.stage=="duel" or Sim.Siege.fallen(sim.s)))

func act(command: String) -> void:
	var parts := command.split("/")
	var arg := parts[1] if parts.size() > 1 else ""
	if front and not parts[0] in Welcome.ALLOWED:
		return
	if not front and not read_only() and sim.s.sites.get(selected,{}).has("captor") and parts[0] in ["coins","staff","garrison","change","hold","priority","retire","demolish"]:
		council.view(self,sim.s.sites[selected].captor)
		return
	if read_only() and parts[0] in ["course","colony","homeward","prepare","standdown","slipmode","rowboat","sitesize","siterow","siteroad","siteback","fairs","host","withdraw","orderkit","choose","palette","plots","atplot","plotflag","trail","recallfield","road","marker","extend","ferry","endroad","undoroad","flag","mulelimit","cut","cutnow","remove","buy","hold","priority","selling","sellgood","sellkeep","sellstart","sellstop","merchants","fulfil","stores","storepage","storerule","storeall","storekey","storenext","service","retire","demolish","track","crossing","survey","garrison","staff","unfix","priorities","setting","portion","toolrate","goodsrow","haulpick","haul","defaults","coins","weapon","recruit"]:
		tell("Return to your island to make changes" if watching else "Orders are closed on this island")
		return
	match parts[0]:
		"chart","layer","district","maptag","point","nextpin","travel","staffing":
			chart.handle(self,parts[0],arg)
		"change","depart","reserve","page","relieve":
			if not read_only():
				council.change_watch(self,parts[0],arg)
		"council","treasury","exhibit","landmark","journey","showland","frontier","switchpost","approach","squad","party","company","crew","review","strongest","recruits","send","recall":
			if not read_only():
				council.handle(self,parts[0],arg)
		"priorities","setting","portion","toolrate","goodsrow","haulpick","haul","defaults":
			Priorities.handle(self,parts[0],arg,parts[2].to_int() if parts.size()>2 else 0)
		"statistics","figure","span": Statistics.handle(self,parts[0],arg)
		"inquiry": inquiry.open(self)
		"input":
			if modal=="inquiry" and int(arg) in range(inquiry.rows.size()):
				inquiry.select(int(arg))
		"moresteps":
			if modal=="inquiry":
				inquiry.first=0 if inquiry.first else maxi(0,inquiry.rows[inquiry.index].steps.size()-inquiry.MAX_STEPS)
		"visit": visit()
		"siege":
			if sim.rival and (not sim.winner() or sim.s.has("siege")):modal="siege"
		"challenge":
			if modal=="siege" and not read_only() and not Sim.Siege.challenge(sim):
				reset_tools()
				modal=""
				if not speed:set_speed(last_speed)
		"recover":
			if modal=="siege" and sim.s.get("siege",{}).get("stage")=="ruins" and Sim.Siege.won(sim.s):
				Sim.Siege.send(sim)
				reset_tools()
				modal=""
				if not speed:set_speed(last_speed)
		"parcel": shipment.open(self,int(arg))
		"ship","followship","course","colony","homeward":skipper.handle(self,parts[0],arg)
		"prepare","standdown","slipmode":Quay.handle(self,parts[0],arg)
		"census","equipment": census.open(self,parts[0],arg)
		"roll","people","drawer","kit","orderkit": census.act(self,parts[0],arg)
		"logbook","arrival","gate","gateview","task","nextchapter": Logbook.handle(self,parts[0],arg)
		"campaign": campaign.open(self)
		"port","pilot","reply","setsail": campaign.handle(self,parts[0],arg)
		"mode","seed","culture","option":
			free_play.change(self,parts[0],arg,parts[2].to_int() if parts.size()>2 else 0)
		"close", "dismiss": cancel()
		"trail":
			if arg not in Sim.Patrol.ROLES or not sim.s.markers.has(selected):return
			if not sim.linked.has(selected):
				tell("Choose a flag connected to the Hall")
				return
			# As in Settlers II both go to the flag itself.
			var why:String=sim.Patrol.order(sim,selected,arg)
			if why:
				tell(why)
				return
			var trip:Dictionary=sim.s.patrols[selected]
			tell(trip.problem if trip.problem else Sim.Patrol.ROLES[arg]+" called to the flag")
			sound.cue("place")
		"recallfield":
			sim.Patrol.recall(sim,selected)
		"foundhall":
			if read_only() or not winter or modal!="landing":return
			var why:=str(sim.found_hall(selected))
			modal=""
			if why:tell(why)
			else:tell("Harbour Hall founded  ·  %d Halls" % sim.count("hall"))
		"plots":
			# As in Settlers II the sites stay on show through building and
			# road work until Space hides them again.
			sites=palette or not sites
			if palette:reset_tools()
			elif idle():tool="plots" if sites else ""
		"sitesize","siterow","siteroad","siteback":
			site_actions.action(self,parts[0],arg)
		"plotflag":
			if chosen_plot<0 or modal not in ["site","catalogue"]:return
			var plot:=chosen_plot
			var problem:=sim.Streets.flag_issue(sim,plot)
			if problem:
				tell(problem)
				return
			modal=""
			reset_tools()
			selected=plot
			act("flag")
		"atplot":
			if chosen_plot<0 or modal!="catalogue":return
			var why:=sim.can_build(chosen_plot,arg,auto_road)
			if why:
				tell(why)
				return
			var place:=chosen_plot
			var approach:=Sim.Entrances.plan(sim,place,auto_road,Sim.Entrances.AUTO,arg)
			act("choose/"+arg)
			chosen_plot=place
			suggested=place
			preview_side=approach[1]-place
		"palette":
			if arg in Book.GROUPS: group=arg
			var open := not palette or arg in Book.GROUPS
			reset_tools()
			palette = open
		"group": group = arg
		"auto":
			auto_road = not auto_road
			if modal=="catalogue":site_actions.inspect(self)
		"orient":
			if tool=="build" and arg.is_valid_int() and (int(arg)==Sim.Entrances.AUTO or int(arg) in G.STEPS):
				facing=int(arg)
		"turnview":turn_view(-1 if arg=="left" else 1)
		"rotate":
			if tool=="build":
				facing=Sim.Entrances.turn(facing if facing else preview_side,-1 if arg=="back" else 1)
		"choose":
			modal = ""
			reset_tools()
			kind = arg
			tool = "build"
			for tab in Book.GROUPS:
				if kind in Book.GROUPS[tab]:
					group = tab
		"workforce": workforce.toggle(self)
		"watch":
			if not shown().s.sites.has(selected):
				return
			if close_up:
				center = prior_center
				magnification = prior_zoom
				close_up = false
			else:
				prior_center = center
				prior_zoom = magnification
				close_up = true
				Workforce.welcome(shown(),selected,sound.narrator)
				center = Lens.pos(selected)+Vector2(15,-13)
				magnification = 3.2
				if shown().s.sites[selected].kind in ["pier","wharf","yard"]:
					var lane: PackedVector2Array = Landscape.Life.Activity.harbour(shown())[selected]
					var distance := 0.55 if shown().s.sites[selected].kind == "pier" else 0.12
					center = Lens.pos(selected).lerp(lane[0]+lane[1]*distance,0.5)+Vector2(48,-23)
		"inspect":
			modal = ""
			reset_tools()
			selected = int(arg)
			center = Lens.pos(selected)
		"extend","ferry":
			var start := selected
			if not sim.s.markers.has(start):return
			if command=="ferry" and not Sim.Sea.can_launch(sim,start):return
			reset_tools()
			tool="road"
			boat_road=command=="ferry"
			road_draft=[start]
		"continuepath":
			if modal=="roadtip" and not sim.s.roads.has(road_draft.back()) and not (boat_road and sim.s.land.has(road_draft.back())):modal=""
		"undoroad":
			if modal=="roadtip":modal=""
			if road_draft.size()>1:road_draft=road_draft.slice(0,-1)
		"endroad":
			if tool!="road" or road_draft.size()<2:return
			var problem:=finish_road(road_draft)
			if problem:tell(problem)
		"garrison","coins","staff","unfix":
			var b: Dictionary = sim.s.sites.get(selected,{})
			if b.get("kind") not in Book.GARRISONS or b.closing or not b.ready:
				return
			if parts[0] == "garrison":
				message_left = 0.0
				modal = "garrison"
			elif parts[0] == "coins":
				sim.Garrison.accept(sim,selected,not b.coins)
				sound.cue("place")
			elif parts[0] == "unfix":
				sim.Garrison.release(sim,selected)
				message_left = 0.0
				sound.cue("place")
			else:
				var reason := sim.Garrison.set_staff(sim,selected,b.beds+int(arg))
				if reason != "":
					tell(reason)
				else:
					message_left = 0.0
					sound.cue("place")
		"recruit":
			var camp := sim.of_kind("barracks")
			act("inspect/%d"%camp if camp >= 0 else "choose/barracks")
		"flag":
			var result := sim.add_flag(selected)
			if not result:
				sound.cue("place")
				tell("Flag planted")
			else:
				tell(result)
		"mulelimit":
			var road: int=parts[2].to_int() if parts.size()>2 else sim.Posts.at(sim,selected)
			var result:=sim.PackTrains.limit(sim,road,int(arg))
			if result:
				tell(result)
			else:
				sound.cue("place")
		"cut":
			if sim.s.roads.has(selected):
				modal="cut"
		"cutnow":
			if modal=="cut":
				modal=""
				var why:=sim.remove_road(selected)
				if why:
					tell(why)
				else:
					reset_tools()
					tell("Road cleared  ·  Crews returning home")
		"traffic": traffic = not traffic
		"fold": fold_goal = not fold_goal
		"road","marker","remove":
			var requested := "" if tool == command else command
			reset_tools()
			if requested:tool = requested
		"home":
			release_camera()
			center = HOME_CAMERA
			magnification = DEFAULT_ZOOM
		"zoomout": zoom_at(0.82, get_viewport_rect().size/2)
		"zoomin": zoom_at(1.0/0.82, get_viewport_rect().size/2)
		"pause": set_speed(last_speed if not speed else 0)
		"fairs","host","withdraw":
			Invitations.handle(self,parts[0],arg)
		"selling","sellgood","sellkeep","sellstart","sellstop":
			selling.handle(self,parts[0],arg)
		"merchants":
			if sim.s.sites.get(selected,{}).get("kind")=="factor":
				modal = "merchants"
		"fulfil":
			var reason := sim.commission(selected,int(arg),parts.size()>2 and parts[2]=="1")
			modal = ""
			if reason:
				tell(reason)
		"stores","storepage","storerule","storeall","storekey","storenext":
			storage.handle(self,parts[0],command.trim_prefix(parts[0]+"/"))
		"weapon":
			var reason:=sim.train_as(selected,arg)
			if reason:tell(reason)
			elif sim.s.sites[selected].has("next_weapon"):tell("The next class will train a "+Book.WEAPONS[arg].to_lower())
		"service":
			var reason := sim.order_menu(selected,arg=="1")
			if reason:
				tell(reason)
		"rowboat":
			var yard:int=sim.of_kind("yard")
			if selected==yard and yard>=0 and sim.s.sites[yard].has("skiff_for"):
				sim.Rowboats.cancel(sim.s.sites[yard])
				tell("Rowing boat cancelled")
			else:
				var reason:=sim.Rowboats.order(sim,selected)
				tell(reason if reason else "Rowing boat ordered at the shipyard")
		"priority": sim.s.sites[selected].priority = not sim.s.sites[selected].priority
		"hold":
			if sim.Fair.locked(sim.s,selected):tell("Wait for the fair to finish")
			else:
				var worksite:Dictionary=sim.s.sites[selected]
				worksite.paused=not worksite.paused
				if worksite.kind=="lookout":sim.update_sight()
		"retire": modal = "confirm"
		"demolish":
			var bare:bool=sim.Blueprint.grading(sim.s.sites[selected])
			var reason := sim.retire(selected)
			modal = ""
			if reason == "":
				reset_tools()
				tell("Site cancelled" if bare else "Building destroyed · ground clears in 5:00")
			else:
				tell(reason)
		"title":
			if front:
				modal = "title"
			elif write_protected:
				modal = "unsaved"
			elif store_game("auto"):
				welcome.open(self)
		"return_now": welcome.open(self)
		"continue":
			if front and not welcome.current.is_empty():
				resume_game("auto")
		"menu":
			save_issue = ""
			modal = "title" if front else "menu"
		"ledger","charter","help": modal = command
		"topic":
			topic = posmod(int(arg),Handbook.TOPICS.size())
			modal = "help"
		"hallrelics":
			hall_relics=true
		"relic":
			if not read_only() and sim.s.landmarks.has(int(arg)):
				council.cell=int(arg)
				modal="treasury"
		"shelf":
			hall_relics=false
			if Book.SHELVES.has(arg):
				shelf = arg
		"trace":
			if modal=="recipes":
				recipes.trace(shown(),arg)
		"chain":
			# Boats have no recipe and so no production map.
			if Book.GOODS.has(arg) and Book.producers(arg):
				var producer := parts[2] if parts.size()>2 else ""
				if not producer and modal=="stock" and commodity==arg:
					producer = allocation.producer
				elif not producer and modal=="recipes" and arg in recipes.related:
					producer = recipes.sources[arg]
				elif not producer and modal=="" and selected>=0:
					producer = shown().s.sites.get(selected,{}).get("kind","")
				recipes.open(shown(),arg,producer,modal=="recipes")
				modal = "recipes"
		"reports","reportpage","locate":reports.handle(self,parts[0],arg)
		"freight":
			if not read_only() and modal=="stock" and arg==commodity:sim.prioritize(arg)
		"stock":
			if Book.GOODS.has(arg):
				for group_name in Book.SHELVES:
					if arg in Book.SHELVES[group_name]:
						shelf = group_name
				commodity = arg
				var producer := parts[2] if parts.size()>2 else ""
				if not producer and modal=="recipes":
					producer = recipes.sources.get(arg,"")
				elif not producer and modal=="" and selected>=0:
					producer = shown().s.sites.get(selected,{}).get("kind","")
				allocation = shown().stock_report(commodity,producer)
				demand_page = 0
				modal = "stock"
		"demand": demand_page = int(arg)
		"crossing":
			if sim.s.ribbon:
				survey = Crossing.suggest(sim)
				modal = "crossing"
		"survey":
			modal = ""
			if survey.is_empty():
				if sim.s.has("launch_tick"):
					if sim.of_kind("yard") >= 0:
						act("inspect/"+str(sim.of_kind("yard")))
				else:
					act("choose/post")
			elif survey.has("flag"):
				reset_tools()
				tool="marker"
				suggested=survey.flag
				center=Lens.pos(suggested)
				magnification=DEFAULT_ZOOM
				tell("Place a flag on the gold mark to open the coast")
			elif survey.placed:
				act("inspect/"+str(survey.cell))
			else:
				act("choose/"+survey.kind)
				suggested = survey.cell
				center = Lens.pos(suggested)
				magnification = DEFAULT_ZOOM
				tell("Gold marks a suggested plot")
		"track":
			var target := sim.next_kind()
			modal = ""
			if target != "house" and sim.of_kind(target) >= 0:
				act("inspect/" + str(sim.of_kind(target)))
			elif not target.is_empty():
				act("choose/" + target)
		"buy":
			var reason := sim.barter(arg)
			if not reason.is_empty():
				tell(reason)
			else:
				tell(Book.GOODS[arg] + " delivered to the hall")
		"full":
			var window := get_window()
			window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"building_info":
			building_info=not building_info
			if not sound.isolated:
				sound.prefs.set_value("view","building_info",building_info)
				if sound.prefs.save(sound.file)!=OK:tell("Building info will only change for this session")
		"audio": modal = "audio"
		"music","effects","captions": sound.toggle(command)
		"listen": sound.narrator.speak("preview")
		"volume":
			if parts.size()==3:
				sound.level(arg,parts[2].to_int())
		"retry": journal.retry()
		"quit": quit_safely()
		"leave": shutdown()
		"saves":
			slot_info = {} if isolated else disk.summaries()
			modal = "saves"
		"save":
			chosen_slot = arg
			if not isolated and disk.exists(chosen_slot):
				modal = "overwrite"
			else:
				act("overwrite")
		"overwrite":
			if store_game(chosen_slot):
				modal = ""
				tell("Island saved")
		"load":
			chosen_slot = arg
			modal = "restore"
		"restore": resume_game(chosen_slot)
		"new": free_play.open(self)
		"begin": begin_island()

func end_issue() -> String:
	return Sim.Sea.warning(sim,road_draft) if boat_road else Sim.Streets.end_issue(sim,road_draft)

func extend_road(target:int) -> Array:
	return Sim.Sea.extend(sim,road_draft,target) if boat_road else Sim.Streets.extend(sim,road_draft,target)

func finish_road(path:Array) -> String:
	var problem:=Sim.Sea.lay(sim,path) if boat_road else sim.lay_road(path)
	if problem:return problem
	modal=""
	reset_tools()
	selected=path.back()
	sound.cue("place")
	sound.narrator.speak("road")
	return ""

func road_stop(cell:int) -> int:
	return sim.front(cell) if sim.s.sites.has(cell) else cell

func road_issue(cell:int) -> String:
	if not boat_road and not sim.road_point(cell):return "Choose a clear plot in your territory"
	if not road_draft and not sim.s.markers.has(road_stop(cell)):
		return "Start at your own flag · F places a flag"
	return ""

func road_click(cell:int) -> String:
	var why:=road_issue(cell)
	if why:return why
	var stop:=road_stop(cell)
	if not road_draft:
		road_draft=[stop]
		return ""
	if stop==road_draft.back():return finish_road(road_draft)
	if road_draft.size()>1 and stop==road_draft[-2]:
		act("undoroad")
		return ""
	var route:=extend_road(stop)
	if not route and boat_road:return "Choose open water or a shore flag inside your border"
	if not route:return "No clear route here. Undo a section or choose a different turn."
	if sim.s.markers.has(stop):
		return finish_road(route)
	road_draft=route
	modal="roadtip"
	message_left=0.
	return ""

func world_click(cell: int, repeat: bool) -> void:
	if shown().s.get("burns",{}).has(cell):
		tell(Sim.Fire.status(shown().s,cell))
		return
	if read_only():
		reset_tools()
		selected = cell if shown().s.sites.has(cell) or shown().s.roads.has(cell) else -1
		return
	var reason := ""
	match tool:
		"build":
			reason = sim.build(cell, kind, auto_road, facing)
			if reason.is_empty():
				sound.cue("place")
				sound.narrator.speak("build")
				tell(Book.NAMES[kind] + (" planned" if sim.connected(cell) else " planned  ·  Connect its flag with R"))
				suggested = -1
				chosen_plot = -1
				if not repeat:
					reset_tools()
		"marker":
			reason=sim.add_flag(cell)
			if not reason:
				sound.cue("place")
				if cell==suggested and survey.get("flag")==cell and not repeat and sim.can_build(survey.cell,"yard")=="":
					act("choose/yard")
					suggested=survey.cell
					center=Lens.pos(suggested)
					tell("Choose the shipyard plot marked in gold")
				elif not repeat:
					reset_tools()
					selected=cell
		"road":
			reason=road_click(cell)
		"remove":
			if sim.s.sites.has(cell):
				if G.hall(sim.s,cell):
					reason = "The harbour hall must stay"
				else:
					selected = cell
					modal = "confirm"
			else:
				if sim.s.roads.has(cell):
					selected=cell
					modal="cut"
				else:
					reason="Choose a road, flag or building"
		_:
			reset_tools()
			if sim.s.sites.has(cell) or sim.sections.flags.has(cell) or Sim.Sea.channel(sim.s,cell):
				selected = cell
			elif sim.s.roads.has(cell):
				site_actions.open(self,cell)
			elif Logbook.Gate.covers(sim.s,cell):
				act("gate")
			elif sim.s.landmarks.get(cell,{}).get("found",-1) >= 0 and sim.Landmarks.blocks(sim.s,cell):
				act("landmark/%d" % cell)
			elif winter and sim.landing(cell):
				selected=cell
				modal="landing"
			elif sim.s.stumps.has(cell) and not sim.open_land.has(cell):
				selected = sim.Forester.coverage(sim,[cell]).hut
				if selected<0:
					act("choose/forester")
			elif sim.open_land.has(cell):
				site_actions.open(self,cell)
	if not reason.is_empty():
		tell(reason)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if modal!="" or front:
			sequence=0
		elif playtest_key(event):
			return
		if event.keycode == KEY_ESCAPE:
			cancel(true)
		elif event.keycode == KEY_F11:
			act("full")
		elif modal=="title":
			welcome.press(self,event.keycode)
		elif modal=="new":
			free_play.enter(self,event.keycode)
		elif modal=="roadtip":
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_F]:act("endroad")
			elif event.keycode==KEY_BACKSPACE or (event.keycode==KEY_Z and event.is_command_or_control_pressed()):act("undoroad")
			elif event.keycode==KEY_R:act("continuepath")
		elif modal=="catalogue":
			match event.keycode:
				KEY_UP,KEY_DOWN:site_actions.move(-1 if event.keycode==KEY_UP else 1)
				KEY_PAGEUP,KEY_PAGEDOWN:site_actions.move(-4 if event.keycode==KEY_PAGEUP else 4)
				KEY_LEFT,KEY_RIGHT:
					act("sitesize/"+str(1+posmod(site_actions.tab-1+(-1 if event.keycode==KEY_LEFT else 1),site_actions.ceiling)))
				KEY_F:act("plotflag")
		elif modal=="site" and event.keycode==KEY_F:act("plotflag")
		elif modal=="site" and event.keycode==KEY_B:act("sitesize/1")
		elif modal=="reports" and event.keycode==KEY_Y:
			cancel()
		elif modal=="inquiry" and event.keycode==KEY_K:
			cancel()
		elif modal=="logbook" and event.keycode==KEY_V:
			cancel()
		elif modal=="campaign":
			campaign.press(self,event.keycode)
		elif modal=="census":
			match event.keycode:
				KEY_N: cancel()
				KEY_LEFT,KEY_RIGHT: act("roll/"+("-1" if event.keycode==KEY_LEFT else "1"))
				KEY_TAB: act("people/0" if census.kit else "equipment")
		elif modal=="chart":
			match event.keycode:
				KEY_M: cancel()
				KEY_Z: act("district")
				KEY_LEFT,KEY_RIGHT: act("nextpin/"+("-1" if event.keycode==KEY_LEFT else "1"))
				KEY_1,KEY_2,KEY_3,KEY_4: act("layer/%d" % (event.keycode-KEY_1))
				KEY_ENTER,KEY_KP_ENTER: act("travel")
		elif modal == "help" and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			act("topic/%d" % (topic+(-1 if event.keycode==KEY_LEFT else 1)))
		elif modal.is_empty():
			if hidden_ui and event.keycode in [KEY_L,KEY_C,KEY_E,KEY_M,KEY_SLASH,KEY_QUESTION,KEY_F1,KEY_R,KEY_X,KEY_B,KEY_SPACE,KEY_T,KEY_I,KEY_V,KEY_J,KEY_K,KEY_N,KEY_G]:
				hidden_ui = false
			key(event)
		return
	if hidden_ui:
		return
	if event is InputEventMouseButton:
		mouse_button(event)
	elif event is InputEventMouseMotion:
		if moving_map:
			release_camera()
			center = hud.map_position(event.position)
		elif pressed and (dragging or event.position.distance_to(down_at) > 5.0) and modal == "":
			dragging = true
			release_camera()
			pan(-event.relative / magnification)
	elif event is InputEventMagnifyGesture and modal == "":
		zoom_at(event.factor, event.position)
	elif event is InputEventPanGesture and modal=="catalogue":site_actions.pan(event.delta.y)
	elif event is InputEventPanGesture and modal == "":
		release_camera()
		pan(event.delta * 22.0 / magnification)

func mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if modal=="catalogue" and event.pressed:
			site_actions.move(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		elif modal=="census" and event.pressed:
			act("roll/"+("-1" if event.button_index==MOUSE_BUTTON_WHEEL_UP else "1"))
		elif modal == "" and event.pressed:
			zoom_at(1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.12,event.position)
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			if modal in ["","roadtip"] and tool=="road" and road_draft.size()>1:act("undoroad")
			else:cancel()
		return
	if event.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
		return
	var current := hud.hit(event.position)
	if event.pressed:
		down_at = event.position
		down_action = current
		moving_map = current == "map"
		pressed = current.is_empty() or event.button_index == MOUSE_BUTTON_MIDDLE
		dragging = false
		if moving_map:
			release_camera()
			center = hud.map_position(event.position)
	else:
		if not dragging and not moving_map and event.button_index == MOUSE_BUTTON_LEFT and current == down_action:
			if current != "":
				if current != "block":
					sound.cue("touch")
				act(current)
			elif pressed and modal == "" and not hail(event.position):
				world_click(pick(event.position), event.shift_pressed)
		pressed = false
		dragging = false
		moving_map = false

func playtest_key(event:InputEventKey) -> bool:
	var code:=event.keycode
	if event.alt_pressed and not event.is_command_or_control_pressed():
		sequence=0
		# Option produces symbols on some Mac keyboards.
		if event.physical_keycode in range(KEY_1,KEY_6+1):code=event.physical_keycode
		if winter and code in range(KEY_1,KEY_6+1):
			set_speed(1+code-KEY_1)
			tell("Clock  ·  %d×"%speed)
			return true
		return false
	if event.is_command_or_control_pressed():
		sequence=0
		return false
	if winter and code==KEY_F7:
		reveal=not reveal
		shown().revealed=reveal
		tell("Fog lifted" if reveal else "Fog restored")
		return true
	# W begins the playtest sequence. Outside that sequence I toggles labels.
	var now:=Time.get_ticks_msec()
	if now>expires or code!=PASSPHRASE[sequence]:sequence=0
	if code!=PASSPHRASE[sequence]:return false
	expires=now+1700
	sequence+=1
	if sequence==PASSPHRASE.size():
		winter=true
		sequence=0
		tell("Winter  ·  F7 for fog  ·  Option + 1–6 for speed")
	return true

func key(event: InputEventKey) -> void:
	if tool=="road" and road_draft.size()>1:
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_F]:
			act("endroad")
			return
		if event.keycode==KEY_BACKSPACE or (event.keycode==KEY_Z and event.is_command_or_control_pressed()):
			act("undoroad")
			return
	if event.keycode == KEY_F5 or (event.keycode == KEY_S and event.is_command_or_control_pressed()):
		if store_game("auto"):
			tell("Island saved")
		else:
			tell(save_issue)
		return
	match event.keycode:
		KEY_P,KEY_PAUSE: act("pause")
		KEY_SPACE: act("plots")
		KEY_Q:act("turnview/left" if event.shift_pressed else "turnview/right")
		KEY_ENTER,KEY_KP_ENTER:
			if tool=="build" and chosen_plot>=0:world_click(chosen_plot,event.shift_pressed)
		KEY_B: act("palette")
		KEY_R:
			if tool=="build":act("rotate/back" if event.shift_pressed else "rotate")
			elif sim.s.markers.has(selected):act("extend")
			else:act("road")
		KEY_F: act("marker")
		KEY_X: act("remove")
		KEY_T: act("traffic")
		KEY_I: act("building_info")
		KEY_C: act("charter")
		KEY_V: act("logbook")
		KEY_N: act("census")
		KEY_J: act("workforce")
		KEY_O: act("priorities")
		KEY_G: act("statistics")
		KEY_K: act("inquiry")
		KEY_M: act("chart")
		KEY_E: act("council")
		KEY_Y: act("reports")
		KEY_L: act("ledger")
		KEY_H, KEY_HOME: act("home")
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: act("zoomin")
		KEY_MINUS, KEY_KP_SUBTRACT: act("zoomout")
		KEY_SLASH, KEY_QUESTION, KEY_F1: act("help")
		KEY_F10:
			hidden_ui = not hidden_ui
			pressed = false
			dragging = false
			moving_map = false
