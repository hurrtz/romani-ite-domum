extends "pages.gd"

const Inspection = preload("inspection.gd")
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const TOOLS := [
	["Build", "palette", "home", "Choose a building  ·  B"],
	["Road", "road", "road", "Lay a road  ·  R"],
	["Clear", "remove", "remove", "Clear a road or building  ·  X"],
	["Traffic", "traffic", "chart", "Show traffic and routes  ·  T"],
	["Ledger", "ledger", "board", "Stock and trade  ·  L"],
	["Charter", "charter", "book", "Island milestones  ·  C"],
	["Council", "council", "treaty", "Discovery, neighbours and relics  ·  E"]
]
var map_rect := Rect2()

func _draw() -> void:
	hits.clear()
	if not game or game.hidden_ui:
		return
	sim = game.shown()
	totals = sim.total_stock()
	pointer = game.pointer_position()
	if game.front:
		register(Rect2(Vector2.ZERO,size),"block" if game.modal=="title" else "dismiss")
		if game.modal=="title":
			game.welcome.draw(self)
		else:
			draw_rect(Rect2(Vector2.ZERO,size),Color("071518a9"))
			modal_panel()
			if game.modal=="audio" and game.sound.captions and game.sound.narrator.subtitle:
				caption()
		if tip():
			tooltip(tip(),pointer)
		return
	top()
	if sim.s.has("campaign"):
		game.Logbook.card(self)
	else:
		goal()
	if not game.watching:
		report()
	if game.sim.rival:
		regatta()
	minimap()
	tools()
	if game.palette:
		build_panel()
	elif game.resident >= 0 and game.resident < sim.s.carriers.size():
		carrier_panel(sim.s.carriers[game.resident])
	elif game.selected >= 0 and sim.s.sites.has(game.selected):
		Inspection.draw(self,game.selected)
	elif sim.s.roads.has(game.selected):
		road_panel(game.selected)
	if game.modal != "":
		draw_rect(Rect2(Vector2.ZERO, size), Color("071518a9"))
		hits.clear()
		register(Rect2(Vector2.ZERO, size), "dismiss")
		modal_panel()
	if game.message_left > 0.0 and game.modal in ["","ledger","garrison","council","battle","relief"]:
		var w := length_of(game.message, 16, heavy) + 52
		var toast := Rect2(size.x/2 - w/2, 88 if game.modal == "" else size.y-72, w, 42)
		plate(toast, SHADOW)
		plate(toast.grow(-2), DEEP)
		centered(game.message, toast, 16, GOLD)
	if game.sound.captions and game.sound.narrator.subtitle and game.modal in ["","audio","council","battle","garrison","arrival"]:
		caption()
	if tip() != "":
		tooltip(tip(), pointer)
	elif game.hover_person >= 0 and game.hover_person < sim.s.carriers.size() and game.modal == "":
		var p: Dictionary = sim.s.carriers[game.hover_person]
		tooltip(person_name(p.badge) + "  ·  " + journey(p),pointer)
	elif game.hover >= 0 and hit(pointer) == "" and game.modal == "":
		world_tip()

func caption() -> void:
	var speaker: String = game.sound.narrator.speaker
	var words: String = game.sound.narrator.subtitle
	var label := length_of(speaker,16,heavy)+32
	var w := label+length_of(words,17,heavy)+39
	var y := size.y-153 if game.modal=="" else size.y-90
	if game.modal=="" and game.palette:
		y = size.y-422
	elif game.modal=="" and (not game.tool.is_empty() or game.traffic):
		y -= 42
	if game.modal in ["council","battle","garrison"] and game.message_left>0:
		return
	var box := Rect2((size.x-w)*0.5,y,w,43)
	plate(box,INK)
	plate(box.grow(-1),DEEP)
	plate(Rect2(box.position+Vector2(3,3),Vector2(label,37)),JADE)
	centered(speaker,Rect2(box.position+Vector2(3,0),Vector2(label,43)),16,GOLD)
	write(words,box.position.x+label+19,y+28,17,IVORY,heavy)

func top() -> void:
	var intro := Rect2(18, 16, 222, 72)
	register(intro, "home", sim.Communities.NAMES[sim.s.culture] + "  ·  Centre on harbour hall  ·  H")
	border(intro, DEEP, true)
	Pen.miniature(self,"hall",sim.s.culture,Rect2(27,22,60,58))
	var town_size := 23
	while town_size > 13 and length_of(sim.town_name(),town_size,display) > 136:
		town_size -= 1
	write(sim.town_name(), 94, 48, town_size, IVORY, display)
	write("Day %d  ·  %s" % [sim.day(), SEASONS[sim.season()]], 94, 70, 15, GOLD, heavy)
	var items: Array = ["person"] + Book.SHELVES[game.shelf] + ["shell"]
	var mid := Rect2(252, 16, size.x-252-274, 59)
	border(mid)
	var bw := (mid.size.x-58) / items.size()
	var groups := Book.SHELVES.keys()
	var next: String = groups[(groups.find(game.shelf)+1)%groups.size()]
	button(Rect2(mid.end.x-45,26,34,37),"›","shelf/"+next,false,"Show "+next.to_lower()+" stock","",24)
	for i in items.size():
		var icon: String = items[i]
		var x := mid.position.x+10+bw*i
		var number: int = totals.get(icon, 0)
		var title: String = Book.GOODS.get(icon, "")
		if icon == "person":
			number = sim.s.carriers.size()
			title = "%d carriers  ·  %d / %d loads  ·  %d homes fed" % [number,sim.s.freight.size(),sim.manifest_limit(),sim.fed()]
		elif icon == "shell":
			number = sim.s.shells
			title = "Shells for trade"
		else:
			title += "  ·  %d in the hall  ·  View supply" % sim.amount(G.HOME, icon)
		var slot := Rect2(x, 23, bw, 45)
		if register(slot, "stock/"+icon if Book.GOODS.has(icon) else "ledger", title):
			plate(slot, OCEAN)
		if i == 1 or i == items.size()-1:
			draw_line(Vector2(x, 29), Vector2(x, 61), LINE)
		Pen.icon(self, icon, Vector2(x + bw * 0.29, 45), 31)
		write(str(number), x + bw*0.52, 52, 19, GOLD if i in [0,items.size()-1] else IVORY, heavy)
	var time := Rect2(size.x-262, 16, 244, 59)
	border(time)
	for i in 4:
		var n: int = [0,1,2,4][i]
		var label: String = ["Ⅱ", "1×", "2×", "4×"][i]
		button(Rect2(time.position.x+10+i*43, 26, 40, 39), label, "speed/"+str(n), n==game.speed, "Pause  ·  Space" if n==0 else "Game speed  ·  "+label)
	var m := Rect2(time.end.x-55, 26, 44, 39)
	button(m, "", "menu", false, "Island menu  ·  Esc")
	for y in [39,45,51]:
		draw_line(Vector2(m.position.x+12,y), Vector2(m.end.x-12,y), IVORY, 2)

func goal() -> void:
	var folded: bool = game.fold_goal
	var box := Rect2(18, 101, 260, 46 if folded else 153)
	border(box, DEEP)
	register(box, "charter", "See the full charter")
	write("ISLAND CHARTER", 37, 130, 13, GOLD, heavy)
	write("%d / 7" % [mini(sim.s.chapter+1, 7)], 181, 130, 14, FAINT, heavy)
	button(Rect2(229, 110, 38, 27), "+" if folded else "−", "fold", false, "Show or hide goal")
	if folded:
		return
	if sim.s.ribbon:
		var sailed: bool = sim.s.has("launch_tick")
		write("Skylark at sea" if sailed else "The light is lit", 37, 160, 21, IVORY, display)
		if game.watching:
			lines("Gullhaven has completed its charter.",37,186,218,15,MINT)
		else:
			write("Charter complete",37,185,15,MINT)
			button(Rect2(36,199,223,38),"Voyage record" if sailed else "The Long Crossing","crossing",false,"Optional shipbuilding project")
		return
	var current: Dictionary = sim.MILESTONES[sim.s.chapter]
	var done: int = sim.progress(sim.s.chapter)
	write(current.title, 37, 161, 21, IVORY, display)
	lines(sim.current_hint(), 37, 184, 222, 15, IVORY, 19)
	progress_bar(Rect2(37, 222, 146, 8), float(done) / current.goal)
	write("%d / %d" % [done, current.goal], 189, 232, 15, GOLD, heavy, R, 66)
	var next: String = sim.next_kind()
	if next != "" and not game.watching:
		var command := "choose/" + next
		var title: String = "Place " + Book.NAMES[next].to_lower()
		if next != "house" and sim.count(next, false) > 0:
			command = "inspect/" + str(sim.of_kind(next))
			title = "Find " + Book.NAMES[next].to_lower()
		if register(Rect2(27,139,240,100), command, title):
			draw_line(Vector2(38,166),Vector2(38+length_of(current.title,21,display),166),GOLD)

func report() -> void:
	var m: Dictionary = sim.s.mission
	var pending := 0
	for e in sim.s.landmarks.values():
		if e.found >= 0 and e.resolved < 0:
			pending += 1
	var recent: bool = sim.s.has("report") and sim.s.tick - sim.s.report.tick < 250
	if m.is_empty() and not pending and not recent:
		return
	var y := 156 if game.fold_goal else 294 if sim.s.has("campaign") else 263
	if m.is_empty():
		button(Rect2(18,y,260,46),("Council report" if not pending else ("%d discoveries" % pending if pending != 1 else "One discovery")),"council",false,"Open the island council","chest")
		return
	var box := Rect2(18,y,260,142)
	border(box,DEEP)
	register(box,"council","See this journey")
	var e: Dictionary = sim.s.landmarks[m.cell]
	write(Atlas.NAMES[e.id],35,y+32,20,IVORY,display)
	var state: String = Party.STAGES[m.stage]
	if m.choice in Party.MATCHES and m.stage == "meet":
		state = "Rounds   %d  –  %d" % [Party.score(m),m.rounds.count(false)]
	write(state,35,y+62,16,GOLD,heavy)
	button(Rect2(33,y+82,228,41),"Check supplies" if m.stage=="packing" else "Follow the party","council" if m.stage=="packing" else "journey",game.council.following)

func regatta() -> void:
	var box := Rect2(size.x-276,91,258,123)
	register(box, "block")
	border(box)
	var race = game.sim
	var result: String = race.winner()
	write("HARBOUR RACE" if result == "" else result.to_upper(),box.position.x+17,box.position.y+29,14,GOLD,heavy)
	write("You %d    ·    Gullhaven %d" % [race.s.chapter,race.rival.s.chapter],box.position.x+17,box.position.y+56,16,IVORY,heavy)
	button(Rect2(box.position+Vector2(16,69),Vector2(226,38)),"Return to my island" if game.watching else "Visit Gullhaven","visit",game.watching)

func minimap() -> void:
	var outer := Rect2(18, size.y-172, 245, 154)
	border(outer, DEEP, true)
	map_rect = Rect2(outer.position+Vector2(10,11),Vector2(225,132))
	register(outer, "map", "Move camera")
	coast.paper(self,map_rect,sim.s.seed,sim.s.land,sim.s.options,sim.s.stumps)
	coast.boundary(self,map_rect,sim)
	for line in sim.sections.lines:
		draw_line(Cartography.pos(map_rect,line.front()),Cartography.pos(map_rect,line.back()),Color("eac47f"),1.8,true)
	for cell in sim.s.sites:
		var b: Dictionary = sim.s.sites[cell]
		var p := Cartography.pos(map_rect,cell)
		if b.has("beds") or cell==G.HOME:
			draw_circle(p,4.0,INK)
			draw_circle(p,2.7,GOLD if cell==G.HOME else IVORY)
		else:
			draw_rect(Rect2((p-Vector2(2,2)).round(),Vector2(5,4)),INK)
			draw_rect(Rect2((p-Vector2(1,1)).round(),Vector2(3,2)),Color("ff8751") if b.ready else GOLD)
	for cell in sim.s.landmarks:
		var e: Dictionary = sim.s.landmarks[cell]
		if e.found >= 0 and Atlas.blocks(sim.s,cell):
			var p := Cartography.pos(map_rect,cell)
			draw_circle(p,4.0,INK)
			draw_circle(p,3.0,GOLD if e.resolved == -1 else MINT)
	Cartography.camera(self,map_rect)
	Cartography.compass(self,map_rect.position+Vector2(18,34),.48)
	button(Rect2(map_rect.end-Vector2(37,34),Vector2(34,31)),"M","chart",false,"Open island chart  ·  M","",16)

func map_position(point: Vector2) -> Vector2:
	return Cartography.world_at(map_rect,point)

func tools() -> void:
	var w := 857 if not game.watching else 738
	var x := floorf((size.x-w)*0.5)
	var y := size.y - 90
	border(Rect2(x, y, w, 72), DEEP, true)
	register(Rect2(x, y, w, 72), "block")
	if game.watching:
		button(Rect2(x+13,y+13,348,46),"Return to my island","visit",true,"","home")
	for i in TOOLS.size():
		if game.watching and (i<3 or i>5):
			continue
		var item: Array = TOOLS[i]
		var active: bool = (item[1] == "palette" and (game.palette or game.tool == "build")) or game.tool == item[1] or (item[1] == "traffic" and game.traffic)
		button(Rect2(x+13+i*119, y+13, 115, 46), item[0], item[1], active, item[3], item[2])
	var key := Rect2(size.x - 219, y + 13, 201, 59)
	border(key)
	for i in 4:
		button(Rect2(key.position.x + 10 + i*46, y+23,43,39), ["−","+","⌂","?"][i], ["zoomout","zoomin","home","help"][i], false, ["Zoom out","Zoom in","Find hall  ·  H","How to play  ·  ?"][i], "", 22)
	var info := ""
	match game.tool:
		"build":
			info = "Place " + Book.NAMES[game.kind].to_lower() + "   ·   Shift repeats   ·   Right-click cancels"
			if game.kind in Book.GARRISONS:
				info = "Picket   ·   One sentry claims the area marked in mint" if game.kind=="picket" else Book.NAMES[game.kind] + "   ·   Mint marks first arrival   ·   Gold needs more guards"
			elif game.kind=="hunter":
				info = "Hunter’s hut   ·   Tracks mark nearby game   ·   Animals move between plots"
			elif game.kind in ["lodge","quarry"]:
				info = Book.NAMES[game.kind] + "   ·   Mint marks the work trail   ·   Gold marks the road"
		"plant": info = "Click green dots to plant   ·   Click again to unmark   ·   Right-click ends"
		"road": info = "Choose a starting plot" if game.road_start < 0 else "Click the next plot to lay road   ·   Right-click ends"
		"remove": info = "Select a road tile or building to clear   ·   Right-click cancels"
	if info.is_empty() and game.traffic:
		info = "Traffic   ·   Green is quiet, orange is busy   ·   White lines show deliveries"
	if not info.is_empty() and not game.palette:
		var length := length_of(info, 15, heavy) + 38
		var rect := Rect2((size.x-length)*0.5, y-49, length, 38)
		plate(rect, DEEP)
		centered(info, rect, 15)

func world_tip() -> void:
	var cell: int = game.hover
	if game.tool=="plant":
		var hut: int = game.nursery
		if sim.s.plots.get(cell)==hut:
			tooltip("Cancel this planting",pointer,GOLD)
		else:
			var why: String = sim.Forester.can_order(sim,hut,cell,game.plans.walks(sim,hut))
			tooltip(why if why else "Mark this meadow for the forester",pointer,ORANGE if why else MINT)
	elif game.tool == "build":
		var reason: String = sim.can_build(cell, game.kind, game.auto_road)
		var valid := reason.is_empty()
		if reason == "No clear road to the village":
			reason = "No route here. Leave a gap for a road or clear a neighbouring plot."
		if valid:
			reason = Book.NAMES[game.kind] + "  ·  " + Book.label(Book.COST[game.kind])
			if game.kind=="hunter":
				var nearby: int = game.plans.tracks(sim,cell).size()
				reason += "  ·  "+(Book.numbered(nearby,"animal")+" in reach" if nearby else "No game here now")
			if Book.RESOURCE.has(game.kind):
				var survey: Dictionary = game.plans.prospect(sim,cell,game.kind)
				if survey.waiting:
					reason += "  ·  Waiting for trees"
				else:
					var count: int = survey.targets.size()
					var label := "tree" if survey.wood else "outcrop"
					reason += "  ·  %d %s%s" % [count,label,"s" if count>1 else ""]
		tooltip(reason, pointer, MINT if valid else ORANGE)
	elif sim.s.plots.has(cell):
		tooltip("Marked for planting  ·  Select the forester",pointer,MINT)
	elif sim.s.landmarks.get(cell,{}).get("found",-1) >= 0 and Atlas.blocks(sim.s,cell):
		tooltip(Atlas.NAMES[sim.s.landmarks[cell].id] + "  ·  Island council",pointer,GOLD)
	elif sim.s.sites.has(cell):
		tooltip(Book.NAMES[sim.s.sites[cell].kind] + "  ·  " + sim.status(cell), pointer)
	elif game.tool == "road" and not sim.road_point(cell):
		tooltip("Roads need a clear plot in your territory", pointer, ORANGE)
	elif sim.s.roads.has(cell) and game.tool.is_empty():
		var surface := "Stone road" if sim.s.paving.has(cell) else "Dirt road"
		if sim.sections.flags.has(cell):
			surface = sim.sections.flags[cell] + " flag  ·  " + surface
		tooltip(surface + "  ·  " + road_use(cell) + " traffic", pointer)
	elif sim.s.land.get(cell) in ["tree", "rock"]:
		var feature := "Managed woodland" if sim.s.land[cell] == "tree" else "Granite outcrop"
		if sim.s.stumps.has(cell):
			feature = "Stump  ·  A forester can replant this plot"
		elif sim.s.regrowth.has(cell):
			feature = "New growth  ·  %.0f s until mature" % ((sim.Woodland.REGROW + sim.s.regrowth[cell] - sim.s.tick)*sim.STEP)
		tooltip(feature, pointer)
func build_panel() -> void:
	var span := minf(1160,size.x-302)
	var box := Rect2(maxf(284,(size.x-span)*.5),size.y-369,span,268)
	var x := box.position.x
	var y := box.position.y
	register(box, "block")
	border(box, DEEP, true)
	var tabs := Book.GROUPS.keys()
	var width := (span-276) / tabs.size()
	for i in tabs.size():
		button(Rect2(x+20+i*width, y+18, width-6,37), tabs[i], "group/"+tabs[i], game.group==tabs[i])
	button(Rect2(box.end.x-250,y+18,174,37), "Auto road " + ("on" if game.auto_road else "off"), "auto", game.auto_road, "Automatically connect new sites")
	button(Rect2(box.end.x-60,y+18,40,37), "×", "close", false, "Close  ·  Esc", "", 25)
	var selection: Array = Book.GROUPS[game.group]
	var w := (span-36) / selection.size()
	var description := "Choose a building, then click a meadow. Sites can wait for supplies."
	for i in selection.size():
		var kind: String = selection[i]
		var card := Rect2(x+19+i*w,y+69,w-4,151)
		var focused := register(card, "choose/"+kind)
		plate(card, GOLD if focused else LINE)
		plate(card.grow(-1), JADE if focused else OCEAN)
		var mid := card.get_center().x
		Pen.miniature(self,kind,sim.s.culture,Rect2(card.position.x+7,y+75,card.size.x-14,85))
		var pt := 16
		while pt>12 and length_of(Book.NAMES[kind],pt,heavy)>card.size.x-6:
			pt -= 1
		centered(Book.NAMES[kind],Rect2(card.position.x,y+162,card.size.x,23),pt,IVORY)
		var cost: Dictionary = Book.COST[kind]
		if cost.is_empty():
			centered("Free", Rect2(card.position.x,y+184,card.size.x,26),14,MINT)
		else:
			var slot := minf(51.0,(w-5)/cost.size())
			var start := mid - cost.size()*slot/2
			for good in cost:
				Pen.icon(self, good, Vector2(start+10,y+198),22)
				write(str(cost[good]), start+23, y+204, 15, GOLD if totals[good] >= cost[good] else ORANGE, heavy)
				start += slot
		if focused:
			description = Book.DESCRIPTIONS[kind]
			if kind == "yard" and not sim.s.ribbon:
				description = "Complete the charter to unlock the shipyard."
			if kind == "light" and sim.s.orders < 3:
				description = "Fulfil three trade orders to unlock the lighthouse."
			if sim.Crew.JOBS.has(kind):
				description += "     ·     Crew of %d" % sim.Crew.size_of(kind)
			description += "     ·     %d s groundwork + %d s assembly" % [sim.Blueprint.grade(kind),sim.Blueprint.assembly(kind)]
	centered(description,Rect2(x+15,y+225,span-30,28),15,FAINT,normal)

func road_use(cell: int) -> String:
	var pressure: float = sim.s.traffic.get(cell,0.0)
	return "Busy" if pressure > 6.0 else ("Steady" if pressure > 2.0 else "Light")

func road_panel(cell: int) -> void:
	var x := size.x - 356
	var y := 226.0 if game.sim.rival else 100.0
	var stone: bool = sim.s.paving.has(cell)
	var crossing := 0
	var waiting := 0
	var teams := 0
	var sections := []
	for p in sim.s.carriers:
		if cell in p.line:
			sections.append(p)
			if p.mule:
				teams += 1
	for q in sim.s.freight.values():
		if q.path.find(cell,q.cursor) >= 0:
			crossing += 1
		if q.aboard and q.path[q.cursor] == cell and (q.runner < 0 or not sim.s.carriers[q.runner].loaded):
			waiting += 1
	var title := "Stone road" if stone else "Dirt road"
	if sim.sections.flags.has(cell):
		title = sim.sections.flags[cell] + " flag"
	window(Rect2(x,y,338,423),title)
	write(road_use(cell) + " traffic",x+22,y+96,17,IVORY,heavy)
	write("%d active trips" % crossing if crossing != 1 else "1 active trip",x+190,y+96,16,FAINT)
	var pressure := clampf(sim.s.traffic.get(cell,0.0)/8.0,0.0,1.0)
	progress_bar(Rect2(x+22,y+110,294,6),pressure,MINT.lerp(ORANGE,pressure))
	write("%d carriers  ·  %d mules  ·  %d waiting" % [sections.size(),teams,waiting],x+22,y+145,15,IVORY,heavy)
	lines("Busy roads gain paving and mules. They carry two loads. A harness from the Hall adds 15% speed.",x+22,y+172,294,15,FAINT,19)
	for i in sections.size():
		var p: Dictionary = sections[i]
		var who: String = person_name(p.badge).get_slice(" ",0)
		var rect := Rect2(x+22+149*(i%2),y+226+37*floori(i/2.0),144,33)
		button(rect,who+"  ·  "+str(p.runs),"person/"+str(p.id),p.mule,journey(p))
	if game.watching:
		button(Rect2(x+22,y+310,294,44),"Return to my island","visit",true)
		return
	if stone:
		button(Rect2(x+22,y+307,294,41),"Paved  ·  Show routes" if not game.traffic else "Paved  ·  Hide routes","traffic",game.traffic,"","chart")
	else:
		button(Rect2(x+22,y+307,294,41),"Pave road  ·  %d shells" % sim.PAVING_COST,"pave",true,"Upgrade this plot","stone")
	if sim.s.markers.has(cell) or not sim.sections.flags.has(cell):
		button(Rect2(x+22,y+358,143,41),"Lift flag" if sim.s.markers.has(cell) else "Add flag","flag",false,"Change where carriers hand over cargo")
		button(Rect2(x+173,y+358,143,41),"Extend","extend",false,"Start a path here","road")
	else:
		button(Rect2(x+22,y+358,294,41),"Extend road","extend",false,"Start a path here","road")

func person_name(id: int) -> String:
	return sim.Communities.citizen(sim.s.culture,id)

func site_name(cell: int) -> String:
	if not sim.s.sites.has(cell):
		return "On the road"
	return Book.NAMES[sim.s.sites[cell].kind]

func journey(p: Dictionary) -> String:
	if p.job < 0:
		return "On duty between stops"
	var goods: String = Book.GOODS[sim.s.freight[p.job].good].to_lower()
	var role := "Carrying" if p.loaded else "Collecting"
	if p.extra >= 0:
		var second: String = sim.s.freight[p.extra].good
		if second==sim.s.freight[p.job].good:
			goods = Book.quantity(second,2)
		else:
			goods += " + " + Book.GOODS[second].to_lower()
	var hands: int = sim.Relay.hands(sim.s,p)
	if hands>1:
		role = "Crew of %d carrying" % hands if p.loaded else "Crew of %d collecting" % hands
	elif p.mule and p.loaded:
		role = "Mule carrying"
	return role + " " + goods

func carrier_panel(p: Dictionary) -> void:
	var box := Rect2(size.x-356,226 if game.sim.rival else 100,338,326)
	var x := box.position.x
	var y := box.position.y
	window(box,person_name(p.badge))
	Pen.person(self,sim.s.get("culture",0),Pen.PORTERS[p.badge%Pen.PORTERS.size()],0,Pen.Pose.IDLE,int(sim.s.tick/3.0)%8,Vector2(x+55,y+144),2.1)
	if p.job >= 0:
		Pen.icon(self,sim.s.freight[p.job].good,Vector2(x+80,y+128),34)
	if p.get("harness",false):
		write("Harness   ·   +15% pace",x+105,y+95,15,GOLD,heavy)
		lines(journey(p),x+105,y+117,204,15,IVORY,17)
	else:
		lines(journey(p),x+105,y+105,198,17,IVORY)
	draw_line(Vector2(x+22,y+158),Vector2(x+316,y+158),LINE)
	var task: Dictionary = sim.s.freight.get(p.job,{})
	var from := "Mule team" if p.mule else "On foot"
	var toward := "%d runs" % p.runs
	if not task.is_empty():
		from = site_name(task.from)
		toward = site_name(task.to)
	write("Origin" if p.job >= 0 else "Section",x+23,y+186,15,FAINT)
	write(from,x+114,y+186,16,GOLD,heavy)
	write("Final stop" if p.job >= 0 else "Completed",x+23,y+215,15,FAINT)
	write(toward,x+114,y+215,16,GOLD,heavy)
	var ratio: float = p.position / (p.line.size()-1)
	progress_bar(Rect2(x+22,y+233,294,6),ratio,MINT)
	button(Rect2(x+22,y+259,294,44),"Stop following" if game.follow else "Follow carrier","follow",game.follow)
