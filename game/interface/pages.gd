extends "paint.gd"

var game
var sim
var totals := {}

func modal_panel() -> void:
	match game.modal:
		"ledger": ledger()
		"charter": charter()
		"help": guide()
		"menu": menu()
		"saves": slots()
		"new": new_island()
		"restore","overwrite","recovery","exit_error": save_question()
		"confirm":
			var rect := Rect2(size/2-Vector2(270,147),Vector2(540,294))
			window(rect, "Clear this plot?")
			lines("Carriers will return unused supplies to the hall. Completed buildings also yield half their materials, rounded down.", rect.position.x+28,rect.position.y+110,475)
			button(Rect2(rect.position+Vector2(28,204),Vector2(220,50)),"Keep building","close")
			button(Rect2(rect.position+Vector2(292,204),Vector2(220,50)),"Clear plot","demolish",true)

func menu() -> void:
	var box := Rect2(size/2-Vector2(232,307),Vector2(464,614))
	window(box,"Alderwake")
	var x := box.position.x
	var y := box.position.y
	centered("%s   ·   Day %d   ·   Island %d" % [sim.town_name(),sim.day(),sim.s.seed], Rect2(x,y+72,464,38), 16,GOLD)
	button(Rect2(x+45,y+130,374,48),"Return to the island", "close",true)
	button(Rect2(x+45,y+192,374,48),"Save or load", "saves")
	button(Rect2(x+45,y+254,374,48),"New island", "new")
	button(Rect2(x+45,y+316,374,48),"How to play", "help")
	button(Rect2(x+45,y+378,374,48),"Toggle full screen", "full")
	button(Rect2(x+45,y+440,181,48),"Music " + ("on" if game.sound.music else "off"),"music",game.sound.music)
	button(Rect2(x+238,y+440,181,48),"Sounds " + ("on" if game.sound.effects else "off"),"effects",game.sound.effects)
	button(Rect2(x+45,y+526,374,48),"Save and quit" if not game.write_protected else "Quit without autosave", "quit")
	centered("Autosave every minute   ·   ⌘ S saves now" if not game.write_protected else "Autosave disabled to protect your original file", Rect2(x,y+490,464,29), 14, FAINT)

func slots() -> void:
	var box := Rect2(size/2-Vector2(375,286),Vector2(750,572))
	window(box,"Save or load","menu")
	var x := box.position.x
	var y := box.position.y
	for i in game.Saves.SLOTS.size():
		var slot: String = game.Saves.SLOTS[i]
		var desc: String = game.slot_info.get(slot,"Empty")
		var top: float = y+82+i*82
		plate(Rect2(x+21,top,708,74),OCEAN)
		write(game.Saves.LABELS[i],x+40,top+29,18,GOLD,heavy)
		write(desc,x+40,top+53,15,FAINT)
		if i in [1,2,3]:
			button(Rect2(x+512,top+18,94,38),"Save","save/"+slot)
		if desc not in ["Empty","Unreadable"]:
			button(Rect2(x+616,top+18,94,38),"Load","load/"+slot)
	centered("Manual saves are separate from the automatic and previous-island slots.",Rect2(x+10,y+503,730,40),15,FAINT,normal)

func save_question() -> void:
	var box := Rect2(size/2-Vector2(300,186),Vector2(600,372))
	var x := box.position.x
	var y := box.position.y
	var prompt: Array = {
		"restore": ["Load this save?", "Unsaved changes to this island will be lost. Save it in another slot first if you want to keep it.", "Load island", "restore"],
		"overwrite": ["Replace this slot?", "The current island will replace the previous manual save in this slot.", "Save here", "overwrite"],
		"recovery": ["Could not resume", "Autosave is off to protect your original files. You can load another island or continue and use a manual slot.", "Save or load", "saves"],
		"exit_error": ["Could not save", "Check available disk space and try again. Leaving now will lose unsaved changes.", "Leave without saving", "leave"]
	}[game.modal]
	window(box,prompt[0])
	lines(prompt[1],x+34,y+103,530,17,IVORY,24)
	if game.modal in ["restore","overwrite"]:
		write(game.slot_info.get(game.chosen_slot,""), x+34,y+201,16,GOLD,heavy)
	if game.save_issue != "":
		lines(game.save_issue,x+34,y+245,530,15,ORANGE)
	button(Rect2(x+34,y+284,250,51),"Back","saves" if game.modal in ["restore","overwrite"] else "close")
	button(Rect2(x+310,y+284,256,51),prompt[2],prompt[3],true)

func chart(box: Rect2, good: String) -> void:
	var series: Array = sim.s.history.map(func(snap): return snap[good])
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
	Pen.icon(self, "shell", Vector2(x+662,y+35),28)
	write("%d shells" % sim.s.shells,x+685,y+42,19,GOLD,heavy)
	write("All stocks include deliveries on the road and materials at sites.", x+26,y+95,16,FAINT)
	var labels := ["Goods","Island","In hall","Made","Last 6 minutes","Import one"]
	var offsets := [58,224,325,420,548,755]
	for i in labels.size():
		write(labels[i],x+offsets[i]-54,y+136,15,GOLD,heavy,C,130)
	var row := 0
	for good in Book.GOODS:
		var cy := y + 171 + row*49
		if row % 2 == 0:
			plate(Rect2(x+24,cy-21,832,44),OCEAN,3)
		Pen.icon(self,good,Vector2(x+52,cy),31)
		write(Book.GOODS[good],x+79,cy+6,17,IVORY,heavy)
		for j in 3:
			var n: int = [totals[good],sim.amount(G.HOME,good),sim.s.made.get(good,0)][j]
			centered(str(n),Rect2(x+offsets[j+1]-39,cy-20,100,40),17,IVORY)
		chart(Rect2(x+500,cy-13,135,26),good)
		var price: int = Book.PRICES[good]
		if game.watching:
			centered("Visiting",Rect2(x+689,cy-17,150,34),15,FAINT)
		else:
			button(Rect2(x+689,cy-17,150,34),"%d shells" % price,"buy/"+good,false,"Buy one unit for the hall","shell",15)
		row+=1
	draw_line(Vector2(x+25,y+596),Vector2(box.end.x-25,y+596),LINE)
	write("Next ship   ·   " + sim.order().name,x+28,y+633,20,IVORY,display)
	write(Book.label(sim.order().cargo) + "   ·   Earn %d shells" % sim.order().pay,x+28,y+667,16,GOLD,heavy)
	write("%d orders filled" % sim.s.orders,x+614,y+633,16,FAINT,heavy)
	write("%d trips completed" % sim.s.deliveries,x+614,y+666,16,FAINT,heavy)

func charter() -> void:
	var box := Rect2(size/2 - Vector2(414,354),Vector2(828,708))
	var x := box.position.x
	var y := box.position.y
	window(box, "The island charter")
	write("Each milestone earns four shells. You can work on several at once.", x+26,y+94,16,FAINT)
	for i in sim.MILESTONES.size():
		var step: Dictionary = sim.MILESTONES[i]
		var row := Rect2(x+20,y+116+i*69,788,64)
		var done: bool = i < sim.s.chapter
		var active: bool = i == sim.s.chapter
		plate(row, JADE if active else OCEAN)
		var anchor := row.position
		Pen.house(self, step.target, anchor+Vector2(38,48), 0.39)
		write(step.title,anchor.x+83,anchor.y+26,18,MINT if done else GOLD,heavy)
		write(step.hint,anchor.x+83,anchor.y+48,15,IVORY)
		centered("Done" if done else "%d / %d" % [sim.progress(i),step.goal],Rect2(anchor+Vector2(668,0), Vector2(105,64)),16,MINT if done else IVORY)
	if game.watching:
		button(Rect2(x+24,y+623,780,54),"Return to my island","visit",true)
	elif sim.s.ribbon:
		centered("The fleet has found its way home. Your island is yours to keep.",Rect2(x+20,y+619,788,54),18,MINT,display)
	else:
		button(Rect2(x+24,y+623,780,54),"Go to " + sim.MILESTONES[sim.s.chapter].title,"track",true)

func guide() -> void:
	var box := Rect2(size/2 - Vector2(435,335),Vector2(870,670))
	var x := box.position.x
	var y := box.position.y
	window(box, "How to play")
	var entries := [
		["saw","Start with a sawmill","Click First planks, then a green dot on the meadow. Carriers deliver logs and stone. The sawmill supplies planks for new buildings."],
		["house","Shape the roads","Auto road connects new sites. For manual paths, press R and click two points. Continue from the endpoint or right-click to finish."],
		["mill","Follow the goods","Select a building to see shortages, pause work or prioritize deliveries. Build a windmill and a bakery to turn grain into bread."],
		["post","Grow and trade","Cottages add carriers. A wayhouse extends your boundary. Build a trading quay by the sea, supply three ships and light the coast."]
	]
	for i in entries.size():
		var item: Array = entries[i]
		var cy := y+105+i*126
		Pen.house(self,item[0],Vector2(x+70,cy+45),0.66)
		write(item[1],x+128,cy,19,GOLD,display)
		lines(item[2],x+128,cy+26,383,15,IVORY)
	draw_line(Vector2(x+545,y+90),Vector2(x+545,y+585),LINE)
	var keys := [
		["Move","Drag / WASD"],["Zoom","Pinch / wheel"],["Centre","H"],["Pause","Space"],
		["Speed","1 / 2 / 4"],["Build","B"],["Repeat","Shift + click"],["Road / Clear","R / X"],
		["Traffic","T"],["Ledger","L"],["Charter","C"],["Hide controls","F10"],
		["Full screen","F11"],["Cancel","Esc / right-click"]
	]
	for i in keys.size():
		write(keys[i][0],x+574,y+108+35*i,15,FAINT)
		write(keys[i][1],x+696,y+108+35*i,15,IVORY,heavy,R,143)
	centered("Simulation paused while you read.",Rect2(x+20,box.end.y-67,830,40),15,FAINT,normal)
func new_island() -> void:
	var box := Rect2(size/2-Vector2(396,295),Vector2(792,590))
	window(box,"Settle a new island","menu")
	var x := box.position.x
	var y := box.position.y
	var active: String = game.next_mode
	var notes := {
		"village":"Start with six buildings, working roads and a charter to guide you.",
		"shore":"Begin with only the hall, three logs and two loaves. Plan every road and industry.",
		"race":"Race Gullhaven to finish the charter. Visit your rival at any time."
	}
	var row := 0
	for key in game.Sim.MODES:
		var b := Rect2(x+25,y+87+row*118,383,106)
		var hot := register(b,"mode/"+key)
		var chosen: bool = key == active
		plate(b,GOLD if chosen else LINE)
		plate(b.grow(-1),JADE if (chosen or hot) else OCEAN)
		write(game.Sim.MODES[key],b.position.x+17,b.position.y+30,19,GOLD if chosen else IVORY,display)
		lines(notes[key],b.position.x+17,b.position.y+55,345,15,IVORY,19)
		row+=1
	var water := Rect2(x+430,y+87,335,225)
	plate(water,Color("155665"))
	var mid := water.get_center()+Vector2(0,10)
	for cell in game.preview:
		var point := mid+G.pos(cell)*0.103
		var tone := Color("8ba551")
		match game.preview[cell]:
			"tree": tone = Color("316541")
			"rock": tone = Color("baab8f")
		var dot := Rect2(point-Vector2(4,3),Vector2(8,6)).intersection(water)
		if dot.has_area():
			draw_rect(dot,tone)
	Pen.icon(self,"home",mid,24)
	centered("Island %d" % game.next_seed,Rect2(x+430,y+315,335,46),17,GOLD)
	button(Rect2(x+430,y+372,164,50),"Another island","seed/random")
	button(Rect2(x+602,y+372,163,50),"Original bay","seed/first")
	var notice := "Your current settlement will replace the Previous island checkpoint."
	centered(notice if game.save_issue == "" else game.save_issue,Rect2(x+23,y+444,746,44),16,FAINT if game.save_issue == "" else ORANGE,normal)
	button(Rect2(x+25,y+507,364,54),"Back","menu")
	button(Rect2(x+403,y+507,362,54),"Set sail","begin",true)
