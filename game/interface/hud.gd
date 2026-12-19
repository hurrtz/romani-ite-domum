extends "pages.gd"

const Labels=preload("site_labels.gd")
const SiteMark=preload("../view/site_mark.gd")
const RoadCard = preload("road_card.gd")
const Carrier = preload("carrier.gd")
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
	if not game.read_only():
		report()
	if game.sim.rival:
		regatta()
	minimap()
	tools()
	if game.palette:
		build_panel()
	elif game.shipment.key>=0:
		game.shipment.draw(self)
	elif game.selected >= 0 and sim.s.sites.has(game.selected):
		if game.workforce.site==game.selected:
			game.workforce.draw(self)
		else:
			Inspection.draw(self,game.selected)
	elif sim.s.roads.has(game.selected) and game.modal!="cut":
		RoadCard.draw(self,game.selected)
	if game.building_info and game.modal=="" and game.tool=="" and not game.palette and not game.close_up:
		Labels.draw(self)
	if game.modal != "":
		draw_rect(Rect2(Vector2.ZERO, size), Color("07151838" if game.modal=="cut" else "071518a9"))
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
	elif game.hover>=0 and hit(pointer)=="" and game.modal=="" and (game.tool or game.palette):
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
		y -= 53 if game.tool=="build" else 42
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
	var items: Array = ["person"] + Book.SHELVES[game.shelf]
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
			number = sim.s.people.size()
			var n: int=sim.s.people.values().filter(func(p):return p.phase=="idle").size()
			title = "%d residents  ·  %d idle at home  ·  %d / %d loads   ·   Census   N" % [number,n,sim.s.freight.size(),sim.manifest_limit()]
		else:
			var stored: int=sim.amount(G.HOME,icon)
			if sim.s.has("second"):stored+=sim.amount(sim.s.second,icon)
			title += "  ·  %d on island  ·  %d in the Hall%s" % [number,stored,"s" if sim.s.has("second") else ""]
		var slot := Rect2(x, 23, bw, 45)
		if register(slot, "census" if icon=="person" else ("stock/"+icon if Book.GOODS.has(icon) else "ledger"), title):
			plate(slot, OCEAN)
		if i == 1:
			draw_line(Vector2(x, 29), Vector2(x, 61), LINE)
		Pen.icon(self, icon, Vector2(x + bw * 0.29, 45), 31)
		var count:=shelf_count(number)
		var pt:=19
		while pt>13 and length_of(count,pt,heavy)>bw*.48:pt-=1
		write(count, x + bw*0.52, 52, pt, GOLD if i==0 else IVORY, heavy)
	var time := Rect2(size.x-262, 16, 244, 59)
	border(time)
	var pause:String="Pause" if game.speed else "Resume"
	if game.winter and game.last_speed>1:pause+=" %d×"%game.last_speed
	button(Rect2(time.position.x+10,26,101,39),pause,"pause",not game.speed,"Pause or resume  ·  P","",15)
	if not game.read_only():
		button(Rect2(time.position.x+116,26,68,39),"Plots","plots",game.tool=="plots","Building sites  ·  Space","",15)
	else:
		centered("Visiting" if game.watching else "Closed",Rect2(time.position.x+116,26,68,39),14,FAINT)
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
	if next != "" and not game.read_only():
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
	var state: String = Party.status(m)
	if m.stage=="packing" and m.has("scout"):state=Party.progress(sim.s)
	elif m.stage=="delivery":state="Chest to the Hall"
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
	var stake:bool=race.s.has("siege")
	var line:String=SiegePanel.status(race) if stake else "You %d    ·    Gullhaven %d" % [race.s.chapter,race.rival.s.chapter]
	write(line,box.position.x+17,box.position.y+56,16,IVORY,heavy,L,226)
	var panel:bool=stake or (not result and not game.watching)
	button(Rect2(box.position+Vector2(16,69),Vector2(100 if panel else 226,38)),"Return" if game.watching else ("Visit" if panel else "Visit Gullhaven"),"visit",game.watching)
	if panel:
		button(Rect2(box.position+Vector2(122,69),Vector2(120,38)),"Challenge" if not stake else ("Battle" if not result else "Ruins"),"siege",false,"Founding Hall challenge")

func minimap() -> void:
	var outer := Rect2(18, size.y-172, 245, 154)
	border(outer, DEEP, true)
	map_rect = Rect2(outer.position+Vector2(10,11),Vector2(225,132))
	register(outer, "map", "Move camera")
	var extent:=G.Options.scale_of(sim.s)
	coast.paper(self,map_rect,sim.s,Vector2.INF,sim.revealed)
	coast.boundary(self,map_rect,sim)
	for line in sim.sections.lines:
		draw_line(Cartography.pos(map_rect,line.front(),extent),Cartography.pos(map_rect,line.back(),extent),Color("eac47f"),1.8,true)
	for cell in sim.s.sites:
		var b: Dictionary = sim.s.sites[cell]
		var p := Cartography.pos(map_rect,cell,extent)
		if b.has("beds") or cell==G.HOME:
			draw_circle(p,4.0,INK)
			draw_circle(p,2.7,GOLD if cell==G.HOME else IVORY)
		else:
			draw_rect(Rect2((p-Vector2(2,2)).round(),Vector2(5,4)),INK)
			draw_rect(Rect2((p-Vector2(1,1)).round(),Vector2(3,2)),Color("ff8751") if b.ready else GOLD)
	for cell in sim.s.landmarks:
		var e: Dictionary = sim.s.landmarks[cell]
		if e.found >= 0 and Atlas.blocks(sim.s,cell):
			var p := Cartography.pos(map_rect,cell,extent)
			draw_circle(p,4.0,INK)
			draw_circle(p,3.0,GOLD if e.resolved == -1 else MINT)
	Cartography.camera(self,map_rect)
	Cartography.compass(self,map_rect.position+Vector2(18,34),.48)
	button(Rect2(map_rect.end-Vector2(37,34),Vector2(34,31)),"M","chart",false,"Open island chart  ·  M","",16)

	for i in 2:
		var box:=Rect2(map_rect.position+Vector2(157+33*i,3),Vector2(30,28))
		var sign_x:=1 if i else -1
		var text:="Turn island right  ·  Q" if i else "Turn island left  ·  Shift + Q"
		button(box,"","turnview/right" if i else "turnview/left",false,text)
		draw_set_transform(box.get_center(),0,Vector2(sign_x,1))
		draw_arc(Vector2(0,1),7.,-.54,4.14,18,IVORY,2.,true)
		draw_colored_polygon([Vector2(9,-8),Vector2(8,0),Vector2(1,-4)],GOLD)
		draw_set_transform(Vector2.ZERO)

func map_position(point: Vector2) -> Vector2:
	return game.Lens.from_map(Cartography.world_at(map_rect,point,G.Options.scale_of(sim.s)))

func placement(x: float, y: float, width: float) -> void:
	var box:=Rect2(x,y-59,width,54)
	register(box,"block")
	border(box)
	var line:=box.position.y+9
	var side:int=game.facing
	button(Rect2(x+10,line,114,36),"Rotate  ·  R","rotate",false,"Turn clockwise  ·  Shift + R turns back","",15)
	button(Rect2(x+130,line,69,36),"Auto","orient/0",not side,"Choose an available entrance, preferring connected flags","",15)
	for i in G.STEPS.size():
		var d:int=G.STEPS[i]
		var rect:=Rect2(x+206+44*i,line,40,36)
		var where:Vector2=game.Lens.pos(G.HOME+d).normalized()
		var tint:=GOLD if side==d else IVORY
		button(rect,"","orient/"+str(d),side==d,sim.Entrances.label(game.Lens.side(d))+" entrance")
		var p:=rect.get_center()
		var q:=p+where*10
		draw_line(p-where*10,q,tint,2.4,true)
		draw_polyline([q-where.rotated(.65)*9,q,q-where.rotated(-.65)*9],tint,2.4,true)
	var text: String=Book.NAMES[game.kind]+"   ·   "+sim.Blueprint.SIZES[sim.Blueprint.size_of(game.kind)]
	if side:text+="   ·   "+sim.Entrances.label(game.Lens.side(side))+" entrance"
	elif game.hover>=0 and sim.open_land.has(game.hover):text+="   ·   "+sim.Entrances.label(game.Lens.side(game.preview_side))+" entrance"
	var tip_line:="Shift repeats   ·   Right-click cancels"
	if game.kind in Book.GARRISONS:
		tip_line="Mint marks the first claim   ·   Gold needs more guards"
	elif game.kind=="hunter":
		tip_line="Tracks mark nearby game   ·   Animals move between plots"
	elif game.kind in ["lodge","quarry"]:
		tip_line="Mint marks the work trail   ·   Gold marks the road"
	elif not game.auto_road:tip_line="Place the entrance flag now and connect its road later"
	if game.chosen_plot>=0:tip_line="Enter builds on the gold plot   ·   Click to place elsewhere"
	draw_line(Vector2(x+389,line),Vector2(x+389,line+35),LINE)
	write(text,x+405,line+13,16,GOLD,heavy)
	write(tip_line,x+405,line+34,14,IVORY)

func tools() -> void:
	var w := 857 if not game.read_only() else 738
	var x := floorf((size.x-w)*0.5)
	var y := size.y - 90
	border(Rect2(x, y, w, 72), DEEP, true)
	register(Rect2(x, y, w, 72), "block")
	if game.read_only() and not game.watching:
		button(Rect2(x+13,y+13,348,46),"Battle of the Halls","siege",true,"","shield")
	elif game.watching:
		button(Rect2(x+13,y+13,348,46),"Return to my island","visit",true,"","home")
	for i in TOOLS.size():
		if game.read_only() and (i<3 or i>5):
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
			placement(x,y,w)
			return
		"scout": info="Choose a destination in the mist   ·   The scout will return to this flag"
		"survey": info="Choose mountain ground   ·   The geologist will test up to four nearby plots"
		"plots":
			var count:int=sim.Blueprint.SIZES.size()
			var panel:=Rect2((size.x-(count*108+265))*.5,y-53,count*108+265,42)
			plate(panel,DEEP)
			var left:=panel.position.x
			write("Choose a plot",left+14,y-26,15,IVORY,heavy)
			for i in count:
				var slot:=left+141+i*108
				SiteMark.draw(self,Vector2(slot,y-32),i,1.,true)
				write(sim.Blueprint.SIZES[i] if i else "Flag only",slot+18,y-26,15,IVORY,heavy)
			write("Space to hide",panel.end.x-125,y-26,15,GOLD,heavy)
			return
		"plant": info = "Click green dots to plant   ·   Click again to unmark   ·   Right-click ends"
		"road","marker":
			if game.tool=="marker" or game.road_start<0:
				var flagging:bool=game.tool=="marker"
				button(Rect2(x+10,y-49,135,38),"Lay road  ·  R" if flagging else "Place flag  ·  F","road" if flagging else "marker",false,"Switch planning tool")
				info="Click a road or meadow to plant a flag" if flagging else "Choose a start flag or place one on open land"
			else:
				road_controls(x,y,w)
				return
		"remove": info = "Select a road tile or building to clear   ·   Right-click cancels"
	if info.is_empty() and game.traffic:
		info = "Traffic   ·   Green is quiet, orange is busy   ·   White lines show deliveries"
	if not info.is_empty() and not game.palette:
		var length := length_of(info, 15, heavy) + 38
		var rect := Rect2((size.x-length)*0.5, y-49, length, 38)
		plate(rect, DEEP)
		centered(info, rect, 15)

func road_controls(x:float,y:float,w:float) -> void:
	var box:=Rect2(x,y-63,w,55)
	border(box,DEEP,true)
	register(box,"block")
	var count:int=game.road_draft.size()-1
	var title:="Choose a turn or connect to a flag or road"
	var detail:="Click clear ground to plan  ·  Esc cancels"
	if count:
		title="1 section" if count==1 else "%d sections"%count
		detail="Click to extend  ·  Join a road or flag to finish"
		button(Rect2(x+w-306,y-55,115,39),"Undo","undoroad",false,"Remove one section  ·  Right-click or Backspace")
		button(Rect2(x+w-183,y-55,171,39),"End flag  ·  F","endroad",true,"Plant a flag and finish  ·  Enter","pennant",16)
	if game.hover>=0 and game.hover!=game.road_draft.back() and sim.road_point(game.hover):
		var plan:Dictionary=game.plans.forecast(sim,game.road_start,game.hover)
		if plan.line.size()>=2:
			var end:int=plan.line.back()
			var action:="Join road" if sim.s.roads.has(end) else "Extend"
			if sim.s.markers.has(end):action="Join flag"
			title="%s   ·   %.1f s out   ·   %.1f s back"%[action,plan.out,plan.back]
			if plan.up or plan.down:title+="   ·   %d up   %d down"%[plan.up,plan.down]
		elif count and game.hover==game.road_draft[-2]:title="Undo one section"
		else:title="No clear path to this plot"
	write(title,x+19,y-40,16,GOLD,heavy,L,w-340)
	write(detail,x+19,y-20,14,IVORY,normal,L,w-340)

func world_tip() -> void:
	var cell: int = game.hover
	if game.tool=="scout":
		tooltip("Send a scout here  ·  Right-click cancels",pointer,MINT)
		return
	if game.tool=="survey":
		var issue:String=sim.Patrol.issue(sim,game.origin_flag,"survey",cell)
		tooltip(issue if issue else "Start here and test nearby plots for iron or copper",pointer,ORANGE if issue else MINT)
		return
	if not sim.sees(cell):
		tooltip("Last surveyed" if sim.charted(cell) else "Unexplored  ·  Send a scout from a flag",pointer)
		return
	if game.winter and not game.watching and game.tool in ["","plots"] and sim.landing(cell):
		tooltip("Large plot  ·  Found a second Harbour Hall",pointer,MINT)
		return
	if game.tool=="plant":
		var hut: int = game.nursery
		if sim.s.plots.get(cell)==hut:
			tooltip("Cancel this planting",pointer,GOLD)
		else:
			var why: String = sim.Forester.can_order(sim,hut,cell,game.plans.walks(sim,hut))
			tooltip(why if why else "Mark this meadow for the forester",pointer,ORANGE if why else MINT)
	elif game.tool == "build":
		var reason: String = sim.can_build(cell, game.kind, game.auto_road, game.facing)
		var valid := reason.is_empty()
		if reason == "No clear road to the village":
			reason = "No route here. Leave a gap for a road or clear a neighbouring plot."
		if valid:
			reason = sim.Blueprint.SIZES[sim.capacity(cell)] + " plot  ·  " + Book.NAMES[game.kind] + "  ·  " + Book.label(Book.COST[game.kind])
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
	elif (game.tool=="plots" or game.palette) and sim.open_land.has(cell) and sim.capacity(cell):
		var why:String=sim.can_build(cell,"well",game.auto_road)
		tooltip(why if why else sim.Blueprint.SIZES[sim.capacity(cell)]+" plot  ·  Choose a building",pointer,ORANGE if why else MINT)
	elif game.tool=="road" and game.road_start>=0 and game.road_start!=cell and sim.road_point(cell):
		var route:Dictionary=game.plans.forecast(sim,game.road_start,cell)
		if route.line.size()>=2 and (route.up or route.down):
			tooltip("Orange climbs   ·   Blue descends   ·   Double arrows mark steep slopes",pointer)
	elif game.tool == "road" and not sim.road_point(cell):
		tooltip("Roads need a clear plot in your territory", pointer, ORANGE)

func build_panel() -> void:
	var chosen:int=game.chosen_plot
	if chosen>=0 and not sim.capacity(chosen):
		var stop:=Rect2((size.x-478)*.5,size.y-169,478,68)
		var pos:=stop.position
		register(stop,"block")
		border(stop,DEEP,true)
		SiteMark.draw(self,pos+Vector2(34,34),0,1.,true)
		write("Only a flag fits here",pos.x+58,pos.y+40,17,IVORY,heavy)
		button(Rect2(pos+Vector2(252,14),Vector2(156,40)),"Place flag","plotflag",true,"Make this plot a road endpoint")
		button(Rect2(pos+Vector2(420,14),Vector2(40,40)),"×","close",false,"Close  ·  Esc","",25)
		return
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
	button(Rect2(box.end.x-250,y+18,174,37), "Auto road " + ("on" if game.auto_road else "off"), "auto", game.auto_road, "Build a road to a connected flag with each new site")
	button(Rect2(box.end.x-60,y+18,40,37), "×", "close", false, "Close  ·  Esc", "", 25)
	var selection: Array = Book.GROUPS[game.group]
	if game.group=="Civic":
		selection=selection.filter(func(id):return Book.CIVIC[id].shore==sim.s.culture)
	var w := (span-36) / selection.size()
	var description := "Match the roof symbol to a plot or select a plot to see what fits."
	if chosen>=0:
		description=sim.Blueprint.SIZES[sim.capacity(chosen)]+" plot     ·     Choose a building to preview its entrance."
		button(Rect2(x+156,y+225,128,30),"Place flag","plotflag",false,"Make this plot a road endpoint","",14)
	button(Rect2(x+20,y+225,128,30),"Sites  ·  Space","plots",false,"Close the menu and show available ground","",14)
	for i in selection.size():
		var kind: String = selection[i]
		var card := Rect2(x+19+i*w,y+69,w-4,151)
		var needs:int=sim.Blueprint.size_of(kind)
		var issue:String=sim.can_build(chosen,kind,game.auto_road) if chosen>=0 else ""
		var focused := register(card, ("atplot/" if chosen>=0 else "choose/")+kind,issue)
		plate(card, GOLD if focused else LINE)
		plate(card.grow(-1), JADE if focused else OCEAN)
		var mid := card.get_center().x
		if kind in Book.CIVIC:
			var width_art:=minf(188.,card.size.x*.4)
			var title_x:=card.position.x+width_art+21
			Pen.miniature(self,kind,sim.s.culture,Rect2(card.position.x+12,y+77,width_art,132))
			write(Book.NAMES[kind],title_x,y+106,20,IVORY,heavy)
			lines(Book.DESCRIPTIONS[kind],title_x,y+123,card.end.x-title_x-12,16,FAINT,20)
			mid=title_x+76.
		else:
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
			var crowded := false
			for good in cost:
				if 26.0+length_of(str(cost[good]),15,heavy)>slot:crowded=true
			if crowded:
				# Four costs, or a cost in two figures, on a narrow card: set
				# each symbol against its own number and shrink the row to
				# fit, so no number hides under the next symbol.
				var size := 20.0
				var pt := 14
				var row := 0.0
				while true:
					row=5.0*(cost.size()-1)
					for good in cost:
						row+=roundf(size*1.17)+1.0+length_of(str(cost[good]),pt,heavy)
					if row<=card.size.x-8.0 or size<=14.0:break
					size-=2.0
					pt=maxi(12,pt-1)
				var left := mid-row*.5
				for good in cost:
					var symbol := roundf(size*1.17)
					Pen.icon(self,good,Vector2(left+symbol*.5,y+198),size)
					write(str(cost[good]),left+symbol+1.0,y+203,pt,GOLD if totals[good] >= cost[good] else ORANGE,heavy)
					left+=symbol+1.0+length_of(str(cost[good]),pt,heavy)+5.0
			else:
				var start := mid - cost.size()*slot/2
				for good in cost:
					Pen.icon(self, good, Vector2(start+10,y+198),22)
					write(str(cost[good]), start+23, y+204, 15, GOLD if totals[good] >= cost[good] else ORANGE, heavy)
					start += slot
		if issue:plate(card.grow(-1),Color("0f252697"))
		SiteMark.draw(self,card.position+Vector2(17,17),needs,1.,true)
		if focused:
			description = Book.DESCRIPTIONS[kind]
			if kind == "yard" and not sim.s.ribbon:
				description = "Complete the charter to unlock the shipyard."
			if kind == "light" and sim.s.orders < 3:
				description = "Fulfil three trade orders to unlock the lighthouse."
			if sim.Trades.JOBS.has(kind):
				description += "     ·     Crew of %d" % sim.Assignments.jobs({"kind":kind,"ready":true}).size()
			description += "     ·     %d s groundwork + %d s assembly" % [sim.Blueprint.grade(kind),sim.Blueprint.assembly(kind)]
			description=issue if issue else sim.Blueprint.SIZES[needs]+"  ·  "+description
	var inset:=291 if chosen>=0 else 155
	var pt:=15
	while pt>12 and length_of(description,pt,normal)>span-inset-25:pt-=1
	centered(description,Rect2(x+inset,y+225,span-inset-15,30),pt,FAINT,normal)

func road_use(cell: int) -> String:
	var pressure: float = sim.s.traffic.get(cell,0.0)
	return "Busy" if pressure > 6.0 else ("Steady" if pressure > 2.0 else "Light")

func person_name(id: int) -> String:
	return sim.Communities.citizen(sim.s.culture,id)

func journey(p: Dictionary) -> String:
	if p.job < 0:
		return Carrier.status(sim.s,p,game.accumulator/sim.STEP)
	var goods: String = Book.name_of(sim.s.freight[p.job].good).to_lower()
	var role := "Carrying" if p.loaded else "Collecting"
	if p.has("bales"):
		return role+" %d goods on %d mules"%[2+p.bales.size(),1+p.train.size()]
	if p.extra >= 0:
		var second: String = sim.s.freight[p.extra].good
		if second==sim.s.freight[p.job].good:
			goods = Book.quantity(second,2)
		else:
			goods += " + " + Book.name_of(second).to_lower()
	var hands: int = sim.Relay.hands(sim.s,p)
	if hands>1:
		role = "Crew of %d carrying" % hands if p.loaded else "Crew of %d collecting" % hands
	elif p.mule and p.loaded:
		role = "Mule carrying"
	return role + " " + goods
