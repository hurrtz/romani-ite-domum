extends "council.gd"

const Trading = preload("trading.gd")
const Muster = preload("muster.gd")
const SiegePanel=preload("siege_panel.gd")
const Treasury = preload("treasury.gd")
const Cartography = preload("cartography.gd")
var coast := Cartography.new()
var sample := Cartography.new()

func accept_preview(seed_value: int) -> void:
	if sample.current_seed == seed_value and sample.texture:
		coast = sample
		sample = Cartography.new()

func modal_panel() -> void:
	match game.modal:
		"site","catalogue":game.site_actions.draw(self)
		"census": game.census.draw(self)
		"chart": game.chart.draw(self)
		"council": council_panel()
		"treasury": Treasury.draw(self)
		"siege": SiegePanel.draw(self)
		"battle": Muster.draw(self)
		"garrison": garrison_panel()
		"priorities": game.Priorities.draw(self)
		"statistics": game.Statistics.draw(self)
		"relief": relief_panel()
		"stores": game.storage.draw(self)
		"selling": game.selling.draw(self)
		"fairs": game.Invitations.draw(self)
		"merchants": Trading.orders(self)
		"reports": game.reports.draw(self)
		"ledger": ledger()
		"inquiry": game.inquiry.draw(self)
		"stock": stock()
		"recipes": game.recipes.draw(self)
		"charter": charter()
		"crossing": crossing()
		"help": game.Handbook.draw(self)
		"menu": menu()
		"audio": sound_settings()
		"saves": slots()
		"new": game.free_play.draw(self)
		"campaign": game.campaign.draw(self)
		"logbook": game.Logbook.draw(self)
		"arrival": game.Logbook.arrival(self)
		"gate": game.Logbook.gate(self)
		"restore","overwrite","recovery","exit_error","exit_story","unsaved": save_question()
		"roadtip":preload("road_card.gd").endpoint(self)
		"cut": preload("road_card.gd").confirm(self)
		"landing":
			var rect:=Rect2(size/2-Vector2(292,166),Vector2(584,332))
			window(rect,"Found another Harbour Hall?")
			var plan:Dictionary=sim.landing(game.selected)
			if plan:
				Pen.miniature(self,"hall",sim.s.culture,Rect2(rect.position+Vector2(21,75),Vector2(172,154)),1.02)
				var description:="The new Hall opens with the same goods, tools, soldiers, helpers and donkeys as your first one did. Each Hall keeps its own goods and raises new helpers. Connect them by road to share supplies."
				lines(description,rect.position.x+210,rect.position.y+100,337,16,IVORY,23)
				button(Rect2(rect.position+Vector2(253,252),Vector2(302,50)),"Found Harbour Hall","foundhall",true)
			else:
				lines("This landing is no longer available.",rect.position.x+28,rect.position.y+112,475)
			button(Rect2(rect.position+Vector2(28,252),Vector2(208,50)),"Cancel","close")
		"confirm":
			var rect := Rect2(size/2-Vector2(270,147),Vector2(540,294))
			var site:Dictionary=sim.s.sites[game.selected]
			var bare:bool=sim.Blueprint.grading(site)
			window(rect, "Cancel this site?" if bare else "Destroy this building?")
			var description:="Workers go home. " if not site.ready else "The building burns down. The ground is free again after three minutes. "
			if site.kind=="yard" and (site.get("ships",0) or site.has("hull") or sim.on_skylark(site) and site.stage):description+="The ship on the slip is lost. "
			if site.kind=="harbour" and site.ready:description+="An expedition in preparation ends. "
			description+="Nothing is given back and everything inside is lost."
			# Land goes with a garrison, and whatever stands on it burns too.
			var toll:Array=sim.toll(game.selected)
			if toll:description="The land this garrison holds is lost, and %s on it. "%Book.numbered(toll.size(),"other building")+("burns" if toll.size()==1 else "burn")+" as well. Nothing is given back."
			lines(description,rect.position.x+28,rect.position.y+100,475)
			button(Rect2(rect.position+Vector2(28,219),Vector2(220,50)),"Keep building","close")
			button(Rect2(rect.position+Vector2(292,219),Vector2(220,50)),"Cancel site" if bare else "Destroy","demolish",true)

func menu() -> void:
	var box := Rect2(size/2-Vector2(232,344),Vector2(464,688))
	window(box,"Romani ite domum")
	var x := box.position.x
	var y := box.position.y
	centered("%s   ·   Day %d   ·   Island %d" % [sim.town_name(),sim.day(),sim.s.seed], Rect2(x,y+72,464,38), 16,GOLD)
	button(Rect2(x+45,y+130,374,48),"Return to the island", "close",true)
	button(Rect2(x+45,y+192,374,48),"Save or load", "saves")
	button(Rect2(x+45,y+254,374,48),"Free play", "new")
	button(Rect2(x+45,y+316,166,48),"How to play", "help")
	button(Rect2(x+219,y+316,200,48),"Town orders","priorities",false,"Garrisons, goods, carriers and tools  ·  O")
	button(Rect2(x+45,y+378,166,48),"Full screen", "full")
	button(Rect2(x+219,y+378,200,48),"Building info  "+("on" if game.building_info else "off"),"building_info",game.building_info,"Names and live status  ·  I","",16)
	button(Rect2(x+45,y+440,166,48),"Statistics","statistics",false,"The town over time  ·  G")
	button(Rect2(x+219,y+440,200,48),"Sound and captions","audio")
	button(Rect2(x+45,y+502,374,48),"Save and return to main menu" if not game.write_protected else "Main menu", "title")
	button(Rect2(x+45,y+600,374,48),"Save and quit" if not game.write_protected else "Quit without autosave", "quit")
	if game.save_issue:
		centered(game.save_issue,Rect2(x+15,y+555,434,37),14,ORANGE)
	else:
		centered("Autosave every minute   ·   ⌘ S saves now" if not game.write_protected else "Autosave disabled to protect your original file", Rect2(x,y+557,464,29), 14, FAINT)

func sound_settings() -> void:
	var box := Rect2(size/2-Vector2(336,214), Vector2(672,428))
	window(box,"Sound and captions","menu")
	var x := box.position.x
	var y := box.position.y
	var mixer = game.sound
	var channels := ["music","effects"]
	var titles := ["Music","Island sounds"]
	var examples := [mixer.SCORE[mixer.track][0],"Weather, work and alerts"]
	for row in channels.size():
		var key: String = channels[row]
		var top := y+82+76*row
		var enabled: bool = mixer.get(key)
		var volume: int = mixer.levels[key]
		plate(Rect2(x+24,top,624,68),OCEAN)
		write(titles[row],x+42,top+29,18,IVORY,heavy)
		write(examples[row],x+42,top+51,14,FAINT)
		button(Rect2(x+245,top+14,76,40),"On" if enabled else "Off",key,enabled)
		for n in range(1,11):
			var command := "volume/%s/%d" % [key,10*n]
			var r := Rect2(x+334+n*23,top+12,23,44)
			var active := enabled and n*10<=volume
			var hot := register(r,command,"%s   ·   %d%%" % [titles[row],10*n])
			plate(r.grow(-1),IVORY if hot else (GOLD if active else INK),3)
			plate(r.grow(-3),BRASS if active else LINE,2)
		write("%d%%" % (volume if enabled else 0),x+587,top+39,15,GOLD,heavy,R,52)
	button(Rect2(x+24,y+245,299,43),"Captions  ·  "+("On" if mixer.captions else "Off"),"captions",mixer.captions,"Show what the villagers and the watch have to say")
	if mixer.captions:
		button(Rect2(x+335,y+245,313,43),"Preview captions","listen",false,"Show the next sample")
	else:
		centered("Captions off",Rect2(x+335,y+245,313,43),15,FAINT)
	centered("These settings apply to all islands on this Mac.",Rect2(x+25,y+294,622,44),15,FAINT,normal)
	if game.front:
		button(Rect2(x+24,y+352,624,46),"Main menu","menu",true)
	else:
		button(Rect2(x+24,y+352,299,46),"Back to menu","menu")
		button(Rect2(x+335,y+352,313,46),"Return to the island","close",true)

func slots() -> void:
	var box := Rect2(size/2-Vector2(375,286),Vector2(750,572))
	window(box,"Load island" if game.front else "Save or load","menu")
	var x := box.position.x
	var y := box.position.y
	for i in game.Saves.SLOTS.size():
		var slot: String = game.Saves.SLOTS[i]
		var desc: String = game.slot_info.get(slot,"Empty")
		var top: float = y+82+i*82
		plate(Rect2(x+21,top,708,74),OCEAN)
		write(game.Saves.LABELS[i],x+40,top+29,18,GOLD,heavy)
		write(desc,x+40,top+53,15,FAINT)
		if not game.front and i in [1,2,3]:
			button(Rect2(x+512,top+18,94,38),"Save","save/"+slot)
		if desc not in ["Empty","Unreadable","From another version"]:
			button(Rect2(x+616,top+18,94,38),"Load","load/"+slot)
	centered("Manual saves are separate from the automatic and previous-island slots.",Rect2(x+10,y+503,730,40),15,FAINT,normal)

func save_question() -> void:
	var box := Rect2(size/2-Vector2(300,186),Vector2(600,372))
	var x := box.position.x
	var y := box.position.y
	var prompt: Array = {
		"restore": ["Load this save?", "Unsaved changes to this island will be lost. Save it in another slot first if you want to keep it.", "Load island", "restore"],
		"overwrite": ["Replace this slot?", "The current island will replace the previous manual save in this slot.", "Save here", "overwrite"],
		"recovery": ["Island from another version" if game.welcome.outdated else "Could not resume", ("Your last island was saved by another version of the game and cannot be opened here. " if game.welcome.outdated else "Neither automatic save could be read. ")+"Its file is kept. Start a new island or load one, and it will be saved automatically.", "New island", "new"],
		"unsaved": ["Leave this island?", "Autosave is off to protect the original files. Use a manual slot to keep your progress before returning to the main menu.", "Leave without saving", "return_now"],
		"exit_story": ["Chapter record pending", "Your result is still in memory. Back lets you try again. A finished island in a save slot can restore the result later.", "Quit without record", "leave"],
		"exit_error": ["Could not save", "Check available disk space and try again. Leaving now will lose unsaved changes.", "Leave without saving", "leave"]
	}[game.modal]
	if game.modal=="restore" and game.front:
		prompt[1] = "Your manual saves stay in their slots. The next autosave will record the loaded island."
	window(box,prompt[0])
	lines(prompt[1],x+34,y+103,530,17,IVORY,24)
	if game.modal in ["restore","overwrite"]:
		write(game.slot_info.get(game.chosen_slot,""), x+34,y+201,16,GOLD,heavy)
	if game.save_issue != "":
		lines(game.save_issue,x+34,y+245,530,15,ORANGE)
	button(Rect2(x+34,y+284,250,51),"Back","saves" if game.modal in ["restore","overwrite"] else "close")
	button(Rect2(x+310,y+284,256,51),prompt[2],prompt[3],true)

func chart(box: Rect2, good: String) -> void:
	var series: Array = sim.s.history.map(func(snap): return snap.get(good,0))
	series.append(totals[good])
	var high := maxi(5, series.max())
	var points := PackedVector2Array()
	for i in series.size():
		var x := box.end.x - (series.size() - i - 1)*box.size.x/36.0
		points.append(Vector2(x,box.end.y-series[i]*box.size.y/high))
	draw_line(Vector2(box.position.x,box.end.y),box.end,LINE)
	if points.size() > 1:
		draw_polyline(points, MINT, 1.8,true)
	draw_circle(points[-1], 2.8, GOLD)

func ledger() -> void:
	var box := Rect2(size/2-Vector2(440,359),Vector2(880,718))
	var x := box.position.x
	var y := box.position.y
	window(box, "Island ledger")
	if not game.watching:
		button(Rect2(x+350,y+15,132,36),"Reports  ·  Y","reports",false,"Go to recent events","",15)
		button(Rect2(x+490,y+15,142,36),"Workshops","reports/Workshops",false,"Work completed in the last minute","",15)
	button(Rect2(x+640,y+15,142,36),"Statistics  ·  G","statistics",false,"The town over time","",15)
	var tabs := Book.SHELVES.keys()
	var tab_width := 615.0 / tabs.size()
	for i in tabs.size():
		button(Rect2(x+25+tab_width*i,y+73,tab_width-6,37),tabs[i],"shelf/"+tabs[i],game.shelf == tabs[i])
	var label:String="Priority  ·  "+Book.GOODS[sim.s.priority_good] if sim.s.has("priority_good") else "Select a good to trace it."
	write(label,x+642,y+98,15,GOLD if sim.s.has("priority_good") else FAINT,normal,R,213)
	var labels := ["Goods","Island","In hall","Made","Last 6 minutes","Give to get one"]
	var offsets := [58,224,325,420,548,755]
	for i in labels.size():
		write(labels[i],x+offsets[i]-54,y+136,15,GOLD,heavy,C,130)
	var row := 0
	for good in Book.SHELVES[game.shelf]:
		var cy := y + 171 + row*49
		var hover := register(Rect2(x+24,cy-21,656,44),"stock/"+good,"View supply and demand")
		if hover or row % 2 == 0:
			plate(Rect2(x+24,cy-21,832,44),JADE if hover else OCEAN,3)
		Pen.icon(self,good,Vector2(x+52,cy),31)
		write(Book.GOODS[good],x+79,cy+6,17,IVORY,heavy)
		var stored:int=sim.hall_stock(good)
		for j in 3:
			var n: int = [totals[good],stored,sim.s.made.get(good,0)][j]
			centered(str(n),Rect2(x+offsets[j+1]-39,cy-20,100,40),17,IVORY)
		chart(Rect2(x+500,cy-13,135,26),good)
		var terms:=Book.offer(good)
		if game.watching:
			centered("Visiting",Rect2(x+689,cy-17,150,34),15,FAINT)
		else:
			button(Rect2(x+689,cy-17,150,34),Book.label(terms),"buy/"+good,false,"Trade "+Book.label(terms)+" for "+Book.quantity(good,1),"barter",15)
		row+=1
	draw_line(Vector2(x+25,y+596),Vector2(box.end.x-25,y+596),LINE)
	write("Next ship   ·   " + sim.order().name,x+28,y+633,20,IVORY,display)
	write(Book.label(sim.order().cargo) + "   →   "+Book.label(sim.order().bring),x+28,y+667,16,GOLD,heavy)
	write("%d orders filled" % sim.s.orders,x+614,y+633,16,FAINT,heavy)
	write("%d trips completed" % sim.s.deliveries,x+614,y+666,16,FAINT,heavy)

func stock() -> void:
	var good: String = game.commodity
	var report: Dictionary = game.allocation
	var box := Rect2(size/2-Vector2(385,326),Vector2(770,652))
	var x := box.position.x
	var y := box.position.y
	window(box,Book.GOODS[good]+"  ·  Supply")
	Pen.icon(self,good,Vector2(x+367,y+33),36)
	write("%d on island" % totals[good],x+392,y+41,17,GOLD,heavy)
	button(Rect2(x+554,y+15,145,36),"Full ledger","ledger",false,"View all goods","board",15)
	var labels := ["Free to move","Reserved","On the road","Held at sites"]
	var values := [report.free,report.booked,report.moving,report.held]
	for i in 4:
		var area := Rect2(x+23+i*182,y+85,177,76)
		plate(area,OCEAN)
		centered(str(values[i]),Rect2(area.position+Vector2(0,7),Vector2(177,32)),22,MINT if i==0 else IVORY,display)
		centered(labels[i],Rect2(area.position+Vector2(0,40),Vector2(177,29)),15,FAINT)
	var parcel: int = game.shipment.choose(sim,good)
	if parcel>=0:
		write("Reserved goods await pickup. Held goods stay at their site.",x+24,y+191,15,FAINT)
		button(Rect2(x+535,y+169,210,35),"Follow a shipment","parcel/"+str(parcel),true,"Watch this parcel all the way to its destination","",15)
	elif not game.watching and good in ["board","log"] and report.free==0:
		write("A sawmill needs two logs and one stone to build.",x+24,y+191,15,GOLD)
		var helper:="lodge" if good=="board" else "quarry"
		var hint:="No materials needed" if good=="board" else "Build a quarry with two logs"
		button(Rect2(x+401,y+169,162,36),Book.NAMES[helper],"choose/"+helper,false,hint,"",15)
		button(Rect2(x+570,y+169,175,36),Book.NAMES.forester,"choose/forester",false,"Plant more trees without spending goods","sapling",15)
	else:
		lines("Reserved stock is waiting for pickup. Goods at sites are set aside for building or use.",x+24,y+189,724,15,FAINT)
	var producer: String = report.producer
	if not producer:
		# Boats have no recipe: the shipyard builds one when a ferry asks.
		plate(Rect2(x+23,y+216,724,137),OCEAN)
		Pen.miniature(self,"yard",sim.s.culture,Rect2(x+29,y+221,119,127),1.1)
		write(Book.NAMES.yard,x+157,y+250,20,IVORY,display)
		lines("Builds one boat from every plank.",x+157,y+282,353,15,FAINT,18)
	else:
		var recipe: Dictionary = Book.RECIPES[producer]
		var make: String = Book.NAMES[producer]
		plate(Rect2(x+23,y+216,724,137),OCEAN)
		Pen.miniature(self,producer,sim.s.culture,Rect2(x+29,y+221,119,127),1.1)
		write(make,x+157,y+250,20,IVORY,display)
		if report.producers.size()>1:
			var other: String = report.producers[(report.producers.find(producer)+1)%report.producers.size()]
			button(Rect2(x+332,y+225,189,34),"See "+Book.NAMES[other],"stock/"+good+"/"+other,false,"Show another source for this good","",14)
		var rate := Book.quantity(good,Book.products(producer)[good]) + " every %.1f s" % (recipe.seconds / sim.rate(producer))
		if producer == "lodge":
			rate = "One log per timber run"
		if producer=="hunter":
			rate = "One hide and one cut of meat per trip"
		if recipe.needs.is_empty():
			write(rate,x+157,y+278,16,GOLD,heavy)
			lines(Book.DESCRIPTIONS[producer],x+157,y+308,353,15,FAINT,18)
		else:
			write(rate+("  ·  One of these" if recipe.has("any") else "  ·  Inputs"),x+157,y+278,15,GOLD,heavy)
			var parts: Array = recipe.needs.keys()
			var step := minf(175,363.0/parts.size())
			for j in parts.size():
				var part: String = parts[j]
				var label := Book.quantity(part,recipe.needs[part])
				var caption := str(recipe.needs[part]) if length_of(label,14,heavy)>step-42 else label
				button(Rect2(x+157+step*j,y+294,step-4,40),caption,"stock/"+part,false,"Trace "+label,part,14)
		var found: Array = report.workshops
		if found.size() > 0:
			button(Rect2(x+536,y+239,191,40),"Find workshop","inspect/"+str(found[0]),false,"Inspect the first producer","",15)
		else:
			centered("None on the island",Rect2(x+516,y+239,211,40),15,FAINT)
		if not game.watching:
			button(Rect2(x+536,y+292,191,40),"Plan workshop","choose/"+producer,true,"Choose a plot","",15)
	var orders: Array = report.requests
	var page: int = game.demand_page
	write("Waiting for "+Book.GOODS[good].to_lower(),x+24,y+395,20,IVORY,display)
	if orders.size() > 3:
		var pages := ceili(orders.size()/3.0)
		button(Rect2(x+580,y+365,165,40),"More  ·  %d / %d" % [page+1,pages],"demand/"+str((page+1)%pages))
	if orders.is_empty():
		centered("No active sites are short of this good.",Rect2(x+23,y+443,724,83),16,MINT)
	for j in range(page*3,mini(page*3+3,orders.size())):
		var item: Dictionary = orders[j]
		var site: Dictionary = sim.s.sites[item.cell]
		var top := y+411+(j%3)*57
		var row := Rect2(x+23,top,724,52)
		var hot := register(row,"inspect/"+str(item.cell),"Inspect this site")
		plate(row,JADE if hot else OCEAN)
		Pen.miniature(self,site.kind,sim.s.culture,Rect2(x+29,top+4,52,47))
		write(Book.NAMES[site.kind],x+87,top+33,17,IVORY,heavy)
		write("%d short" % item.missing,x+286,top+33,16,ORANGE,heavy)
		var status := "%d assigned" % item.incoming if sim.connected(item.cell) else "Needs a road"
		write(status,x+421,top+33,16,FAINT)
		write("Inspect  ›",x+648,top+33,16,GOLD,heavy)
	if not game.watching:
		var early:bool=sim.s.get("priority_good")==good
		var tip:="Prefer this good for the next booking and pickup. Regular loads still get turns."
		if sim.s.has("priority_good") and not early:tip="Replace the priority for "+Book.GOODS[sim.s.priority_good].to_lower()
		button(Rect2(x+24,y+591,223,42),"Remove priority" if early else "Prioritize freight","freight/"+good,early,tip,good,15)
		write("Priority on alternate turns" if early else "One priority good at a time",x+263,y+619,15,MINT if early else FAINT)
	if producer:button(Rect2(x+536,y+591,208,42),"Production map","chain/"+good,false,"See the whole chain","chart",15)

func charter() -> void:
	var box := Rect2(size/2 - Vector2(414,354),Vector2(828,708))
	var x := box.position.x
	var y := box.position.y
	window(box, "The island charter")
	write("You can work on several milestones at once.", x+26,y+94,16,FAINT)
	for i in sim.MILESTONES.size():
		var step: Dictionary = sim.MILESTONES[i]
		var row := Rect2(x+20,y+116+i*69,788,64)
		var done: bool = i < sim.s.chapter
		var active: bool = i == sim.s.chapter
		plate(row, JADE if active else OCEAN)
		var anchor := row.position
		Pen.miniature(self,step.target,sim.s.culture,Rect2(anchor+Vector2(6,5),Vector2(63,53)))
		write(step.title,anchor.x+83,anchor.y+26,18,MINT if done else GOLD,heavy)
		write(step.hint,anchor.x+83,anchor.y+48,15,IVORY)
		centered("Done" if done else "%d / %d" % [sim.progress(i),step.goal],Rect2(anchor+Vector2(668,0), Vector2(105,64)),16,MINT if done else IVORY)
	if game.watching:
		button(Rect2(x+24,y+623,780,54),"Return to my island","visit",true)
	elif sim.s.ribbon:
		button(Rect2(x+24,y+623,780,54),"View voyage record" if sim.s.has("launch_tick") else "Optional voyage  ·  The Long Crossing","crossing",true)
	else:
		button(Rect2(x+24,y+623,780,54),"Go to " + sim.MILESTONES[sim.s.chapter].title,"track",true)

func elapsed(tick: int) -> String:
	var seconds := floori(float(tick)/sim.HZ)
	return "%d min %02d s" % [floori(seconds/60.0),seconds%60]

func crossing() -> void:
	var box := Rect2(size/2-Vector2(385,314),Vector2(770,628))
	var x := box.position.x
	var y := box.position.y
	var launched: bool = sim.s.has("launch_tick")
	var yard: int = sim.of_kind("yard")
	var stage: int = Book.STAGES.size() if launched else (sim.s.sites[yard].stage if yard >= 0 else -1)
	window(box,"The Long Crossing")
	plate(Rect2(x+23,y+83,724,154),OCEAN)
	Pen.house(self,"skylark",Vector2(x+110,y+218),sim.s.culture,1.02)
	if launched:
		write("The Skylark has set sail",x+207,y+123,23,GOLD,display)
		write("Lighthouse lit after " + elapsed(sim.s.get("finished_tick",0)),x+207,y+162,17,IVORY)
		write("Ship launched after " + elapsed(sim.s.launch_tick),x+207,y+193,17,IVORY)
	else:
		write("A ship of your own",x+207,y+122,23,GOLD,display)
		lines("Extend your territory with a staffed guardhouse. On a coast beyond the hall’s original reach, build a shipyard and supply it to launch the Skylark.",x+207,y+153,509,17,IVORY,24)
	for i in Book.STAGES.size():
		var step: Dictionary = Book.STAGES[i]
		var top := y+252+i*69
		var active: bool = stage == i and yard >= 0 and sim.s.sites[yard].ready
		plate(Rect2(x+23,top,724,63),JADE if active else OCEAN)
		centered(str(i+1),Rect2(x+28,top,59,63),22,GOLD,display)
		write(step.name,x+89,top+27,17,IVORY,heavy)
		write(Book.label(step.needs),x+89,top+50,15,FAINT)
		var caption := "Complete" if i < stage else ("At the yard" if active else "%d s of work" % step.seconds)
		centered(caption,Rect2(x+592,top,143,63),16,MINT if i<stage else IVORY)
	var action := "Choose a site for a guardhouse"
	var hint := "No clear route yet. Extend your roads or claim more of the coast."
	if launched:
		action = "Visit the shipyard" if yard >= 0 else "Keep building"
		hint = "Voyage complete  ·  "+Book.label(Book.LAUNCH_CARGO)
	elif game.survey.has("flag"):
		action = "Show a flag site for the shipyard"
		hint = "Add a stop on an existing road to connect the coast."
	elif not game.survey.is_empty():
		var kind: String = game.survey.kind
		action = ("Visit the " if game.survey.placed else "Suggest a site for the ") + Book.NAMES[kind].to_lower()
		hint = "The shipyard receives "+Book.label(Book.LAUNCH_CARGO)+" when your ship sets sail"
	centered(hint,Rect2(x+23,y+464,724,48),16,GOLD)
	button(Rect2(x+23,y+530,215,64),"Close","close")
	button(Rect2(x+251,y+530,496,64),action,"survey",true)
