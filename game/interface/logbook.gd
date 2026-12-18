extends RefCounted

const Pen = preload("../view/brush.gd")
const Book = preload("../core/catalog.gd")
const Campaign = preload("campaign.gd")
const Story = Campaign.Story
const Chart = Campaign.Chart
const NEEDS := {
	"leather":["well"], "cured":["saltern"], "glass":["sandpit","kiln"],
	"oil":["claypit","potter","well","olive"], "banquet":["cheese","press","kitchen"]
}

static func plan(kind: String) -> Array:
	return ["Plan "+Book.NAMES[kind].to_lower(),"choose/"+kind]

# Suggest one real command. Resolve it again when clicked, since the town
# keeps running behind the small task card. Never auto-place a workshop.
static func offer(sim, row: Array) -> Array:
	var action: String = row[4]
	var metric: String = row[0]
	match action:
		"council":
			if sim.s.mission: return ["Island council","council"]
			var fallback := -1
			for n in sim.s.landmarks:
				var e: Dictionary = sim.s.landmarks[n]
				var village: bool = e.id>=Story.Places.CULTURE
				if metric=="cache" and village or metric!="cache" and not village:
					continue
				if metric=="visit" and e.resolved>=0 or metric!="visit" and e.resolved<0:
					return ["Island council","landmark/%d"%n]
				if fallback<0: fallback = n
			return ["Island council","landmark/%d"%fallback] if fallback>=0 else ["Island council","council"]
		"crossing":
			if sim.s.ribbon: return ["Shipyard","crossing"]
			return ["View charter","charter"]
		"charter","track":
			if sim.s.ribbon or metric=="charter" and sim.s.chapter>=row[1]:
				return ["View charter","charter"]
			if action=="charter" and sim.s.chapter<=3 and not sim.count("wharf",false):
				return plan("wharf")
			action = sim.next_kind()
			if metric=="charter" and sim.s.campaign.port==0:
				if row[1]==3 and sim.s.chapter<1:
					action = "oven" if sim.count("mill",false) else "mill"
				elif row[1]==6 and sim.s.chapter<3:
					action = "wharf"
				elif row[1]==7 and sim.s.orders<3:
					return ["View charter","charter"]
			if action=="house":
				var incoming: int = sim.households()
				for b in sim.s.sites.values():
					if not b.ready and not b.closing:
						incoming+=Book.HOMES.get(b.kind,0)
				if incoming<3:
					return plan("house")
				return ["View charter","charter"]
	for kind in NEEDS.get(metric,[]):
		if sim.of_kind(kind)<0:
			return plan(kind)
	var cell: int = sim.of_kind(action)
	if cell<0:
		return plan(action)
	var b: Dictionary = sim.s.sites[cell]
	if b.ready and not b.closing:
		if action=="factor":
			return ["See orders","merchants",cell]
		if action=="forester" and metric=="plant":
			return ["Plant a grove","plant",cell]
	return ["Find "+Book.NAMES[action].to_lower(),"inspect/%d"%cell]

static func handle(game, action: String, arg: String) -> void:
	if game.front or game.watching or not game.sim.s.has("campaign"):
		return
	var story: Dictionary = game.sim.s.campaign
	var c: Dictionary = Story.PORTS[story.port]
	match action:
		"logbook":
			game.modal = "logbook"
			game.hidden_ui = false
		"task":
			var index := int(arg)
			if index not in range(c.goals.size()):
				return
			var choice := offer(game.sim,c.goals[index])
			game.modal = ""
			game.reset_tools()
			if choice.size()>2:
				game.act("inspect/%d"%choice[2])
			game.act(choice[1])
		"arrival":
			if story.done>0:
				game.modal = "arrival"
		"nextchapter":
			if story.done>0:
				game.act("title")
				if game.front:
					game.campaign.open(game,story.port+1)

static func card(on) -> void:
	var sim = on.sim
	var s: Dictionary = sim.s
	var port: int = s.campaign.port
	var c: Dictionary = Story.PORTS[port]
	var folded: bool = on.game.fold_goal
	var box := Rect2(18,101,275,46 if folded else 184)
	on.border(box,on.DEEP,true)
	on.register(box,"logbook","Captain’s log   ·   V")
	on.write(Story.ROMAN[port]+"   "+c.title,36,131,18,on.GOLD,on.display)
	on.button(Rect2(242,111,39,26),"+" if folded else "−","fold",false,"Show or hide chapter")
	if folded:
		return
	var index := Story.outstanding(s)
	if index<0:
		Chart.gift(on,port,Vector2(70,186),78)
		on.write("Chapter complete",116,179,17,on.MINT,on.heavy)
		on.write(on.elapsed(s.campaign.done),117,205,16,on.IVORY)
		on.button(Rect2(35,230,241,38),"Read the reply","arrival")
		return
	var row: Array = c.goals[index]
	var number := Story.count(s,row[0])
	var target: int = row[1]
	var name: String = row[2]
	var icon: String = row[3]
	var trading: bool = port==Campaign.LAST and s.chapter<=3 and not sim.count("wharf",false)
	if trading:
		name = "Plan a trading quay"
		icon = "barter"
		target = 1
		number = 0
	elif row[0]=="charter":
		var milestone: Dictionary = sim.MILESTONES[s.chapter]
		number = sim.progress(s.chapter)
		target = milestone.goal
		name = milestone.title
		icon = ["board","bread","home","barter","cloth","barter","book"][s.chapter]
	Pen.icon(on,icon,Vector2(51,169),35)
	on.lines(name,77,166 if on.length_of(name)>195 else 176,195,16,on.IVORY,19)
	on.progress_bar(Rect2(37,203,169,8),float(number)/target)
	on.write("%d / %d"%[number,target],200,214,15,on.GOLD,on.heavy,on.R,74)
	var choice := offer(sim,row)
	on.button(Rect2(35,230,169,38),choice[0],"task/%d"%index,true,sim.current_hint() if row[0]=="charter" and not trading else row[5],"",15)
	on.button(Rect2(208,230,68,38),"Log","logbook",false,"All objectives   ·   V","book",15)

static func progress(sim, row: Array) -> String:
	if row[0]=="charter" and sim.s.campaign.port==0:
		match row[1]:
			1: return "Planks   %d / 6"%mini(6,sim.progress(0))
			3: return "Loaves  %d/6    ·    Homes  %d/3"%[mini(6,sim.progress(1)),mini(3,sim.progress(2))]
			6: return "Ships   %d / 3"%mini(3,sim.s.orders)
			7: return "Light built" if sim.count("light") else "Three ships needed" if sim.s.orders<3 else "Ready to build" if sim.of_kind("light")<0 else "Under construction"
	var count := Story.count(sim.s,row[0])
	var text := "%d / %d"%[mini(row[1],count),row[1]]
	return "Charter   "+text if row[0]=="charter" else text

static func draw(on) -> void:
	var s: Dictionary = on.sim.s
	var port: int = s.campaign.port
	var c: Dictionary = Story.PORTS[port]
	var height: float = 270.0+105*c.goals.size()
	var box := Rect2((on.size-Vector2(1002,height))*.5,Vector2(1002,height))
	on.window(box,"Captain’s log    ·    "+Story.ROMAN[port]+"   "+c.title)
	var x := box.position.x
	var y := box.position.y
	var done: bool = s.campaign.done>0
	Chart.gift(on,port,Vector2(x+79,y+126),93)
	on.write(c.writer,x+150,y+100,18,on.GOLD,on.heavy)
	on.lines(c.letter,x+149,y+127,806,16,on.IVORY,22)
	for i in c.goals.size():
		var row: Array = c.goals[i]
		var count := Story.count(s,row[0])
		var ticked: bool = count>=row[1]
		var at := Vector2(x+26,y+176+i*105)
		var choice := offer(on.sim,row)
		on.plate(Rect2(at,Vector2(950,99)),Color("224b45") if ticked else on.OCEAN)
		Pen.icon(on,row[3],at+Vector2(39,44),45)
		on.write(row[2],at.x+81,at.y+29,18,on.IVORY,on.heavy)
		var units := progress(on.sim,row)
		on.write("Complete" if ticked else units,at.x+486,at.y+29,16,on.MINT if ticked else on.GOLD,on.heavy,on.R,228)
		on.lines(row[5],at.x+81,at.y+56,651,16,on.FAINT,21)
		var good: String = "meal" if row[0]=="banquet" else row[0] if Book.GOODS.has(row[0]) else ""
		if row[0]=="charter" and port==0 and row[3] in ["board","bread","cloth"]:
			good = row[3]
		on.button(Rect2(at+Vector2(747,11 if good else 28),Vector2(188,38)),choice[0],"task/%d"%i,not ticked,"","",16)
		if good:
			on.button(Rect2(at+Vector2(747,53),Vector2(188,36)),"Production map","chain/"+good,false,"","",15)
	var foot := box.end.y-67
	on.button(Rect2(x+27,foot,186,44),"Back to town","close")
	on.centered("The island is paused. Completed work counts in any order.",Rect2(x+215,foot,568,44),16,on.FAINT,on.normal)
	on.button(Rect2(x+782,foot,194,44),"Read the reply" if done else "Island handbook","arrival" if done else "help",done)

static func arrival(on) -> void:
	var game = on.game
	var s: Dictionary = on.sim.s
	var port: int = s.campaign.port
	var c: Dictionary = Story.PORTS[port]
	var last := port==Campaign.LAST
	var box := Rect2(on.size/2-Vector2(400,337),Vector2(800,674))
	var x := box.position.x
	var y := box.position.y
	var mid := x+400
	on.window(box,"The Lantern Route   ·   "+("Voyage complete" if last else "Chapter "+Story.ROMAN[port]+" complete"))
	for i in 12:
		var p := Vector2(mid,y+178)
		var d := Vector2.from_angle(i*TAU/12)
		var v := d*94
		var b := d.orthogonal()*20
		on.draw_colored_polygon(PackedVector2Array([p,p+v+b,p+v-b]),on.OCEAN)
	for i in [93,91]:
		on.draw_arc(Vector2(mid,y+178),i,0,TAU,104,on.BRASS if i==93 else on.LINE,1,true)
	if last:
		for i in 4:
			Chart.gift(on,i,Vector2(mid+[-289,-171,171,289][i],y+174),97)
	else:
		for d in [-1,1]:
			on.draw_line(Vector2(mid+d*114,y+177),Vector2(mid+d*288,y+177),on.LINE,2)
			on.draw_circle(Vector2(mid+d*302,y+177),5,on.BRASS)
			on.draw_circle(Vector2(mid+d*302,y+177),2,on.GOLD)
	Chart.gift(on,port,Vector2(mid,y+178),178)
	on.centered(c.keepsake,Rect2(x,y+278,800,37),26,on.GOLD,on.display)
	Campaign.letter(on,Vector2(x+108,y+319),c.ending,"The pilots of "+on.sim.town_name())
	var time: int = s.campaign.done
	var record: int = game.journal.best(port,s.culture)
	var timing: String = on.elapsed(time)
	if record and record<time:
		timing += "    ·    Best  "+on.elapsed(record)
	on.centered("%s    ·    %s    ·    %s"%[c.title,Campaign.Peoples.NAMES[s.culture],timing],Rect2(x+20,y+517,760,37),18,on.IVORY)
	var note: String = game.save_issue if game.save_issue else game.journal.notice()
	if not note and game.write_protected:
		note = "Autosave is off. Save this island in a manual slot to keep it."
	if note:
		on.centered(note,Rect2(x+18,y+557,764,36),15,on.ORANGE)
	else:
		var next := "Every shore is lit. Try the crossing with another community." if last else "Next stop    ·    "+str(Story.PORTS[port+1].title)
		on.centered(next,Rect2(x+18,y+557,764,36),17,on.MINT)
	var foot := y+603
	on.button(Rect2(x+35,foot,223,45),"Keep playing","close")
	if game.journal.pending:
		on.button(Rect2(x+280,foot,212,45),"Retry saving","retry")
	else:
		on.button(Rect2(x+280,foot,212,45),"Save island","saves")
	var label := "Main menu" if game.write_protected else ("Route map" if last else "Next chapter")
	on.button(Rect2(x+514,foot,251,45),label,"nextchapter",true,"Return to the main menu" if game.write_protected else "Save and return to the route map")
