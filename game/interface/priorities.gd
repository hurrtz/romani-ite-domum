extends RefCounted

# The orders that hold for the whole town, on the scales of Settlers II.
const Command = preload("../core/command.gd")
const Shares = preload("../core/shares.gd")
const Haulage = preload("../core/haulage.gd")
const ToolOrders = preload("../core/tool_orders.gd")
const Book = preload("../core/catalog.gd")
const PAGES := {"military":"Military","goods":"Goods","carriers":"Carriers","tools":"Tools"}
const ROWS := [
	["strong","Who mans the garrisons","Weak","Strong"],
	["attack","How many may attack","None","Most"],
	["inner","Garrisons inland","One guard","Full"],
	["middle","Garrisons near the border","One guard","Full"],
	["border","Garrisons at the border","One guard","Full"]
]
static var page := "military"
static var row := "grain"
static var picked := 0

static func handle(game, action: String, arg: String, value: int) -> void:
	if action=="priorities":
		if arg in PAGES:page = arg
		game.modal = "priorities"
		game.message_left = 0.0
		return
	if game.modal!="priorities":return
	var s: Dictionary = game.sim.s
	var why := ""
	match action:
		"setting":why = Command.change(game.sim,arg,value)
		"portion":why = Shares.change(s,row,arg,value)
		"toolrate":why = ToolOrders.change(s,arg,value)
		"goodsrow":
			if arg in Shares.WEIGHTS:row = arg
			return
		"haulpick":
			picked = clampi(int(arg),0,Haulage.NAMES.size()-1)
			return
		"haul":
			var at := Haulage.order(s).find(picked)
			Haulage.move(s,picked,{"top":0,"up":maxi(0,at-1),"down":at+1,"bottom":Haulage.NAMES.size()}.get(arg,at))
		"defaults":
			match page:
				"military":Command.reset(game.sim)
				"goods":
					s.erase("portions")
					s.erase("shares")
				"carriers":s.erase("haulage")
				"tools":s.erase("toolkit")
	if why:game.tell(why)
	else:game.sound.cue("place")

static func changed(s: Dictionary) -> bool:
	return s.has({"military":"command","goods":"portions","carriers":"haulage","tools":"toolkit"}[page])

# What a step means, told with the largest garrison.
static func meaning(s: Dictionary, key: String) -> String:
	var room: int = Book.GARRISONS.citadel.capacity
	var name: String = Book.NAMES.citadel
	match key:
		"strong":return "The strongest go out and stay out" if Command.setting(s,key)*2>Command.SCALE[key] else "The weakest go out and stay out"
		"attack":return "A full %s sends %d of %d"%[name,Command.attackers(s,room,0),room]
	return "%s   ·   %d of %d guards"%[name,Command.share(room,Command.setting(s,key),Command.SCALE[key]),room]

# One step after the other. Whoever points at one sees what it would do.
static func scale(on, box: Rect2, command: String, value: int, top: int, title: String) -> void:
	var w := box.size.x/(top+1)
	for n in top+1:
		var r := Rect2(box.position+Vector2(n*w,0),Vector2(w,box.size.y))
		var hot: bool = on.register(r,"%s/%d"%[command,n],"%s   ·   %d of %d"%[title,n,top])
		on.plate(r.grow(-1),on.IVORY if hot else (on.GOLD if n==value else (on.BRASS if n<value else on.INK)),3)
		on.plate(r.grow(-3),on.BRASS if n<=value else on.LINE,2)

static func trade(kind: String) -> String:
	return "Building sites" if kind==Shares.SITE else Book.NAMES[kind]

static func good(name: String) -> String:
	return "Food" if name=="food" else Book.GOODS[name]

static func draw(on) -> void:
	var s: Dictionary = on.sim.s
	var box := Rect2(on.size/2-Vector2(390,310),Vector2(780,620))
	on.window(box,"Town orders")
	var x := box.position.x
	var y := box.position.y
	for i in PAGES.size():
		var key: String = PAGES.keys()[i]
		on.button(Rect2(x+300+104*i,y+18,98,34),PAGES[key],"priorities/"+key,key==page,"","",15)
	var note := ""
	match page:
		"military":note = military(on,s,x,y)
		"goods":note = goods(on,s,x,y)
		"carriers":note = carriers(on,s,x,y)
		"tools":note = tools(on,s,x,y)
	var low := box.end.y-90
	on.lines(note,x+28,low+22,440,15,on.FAINT,20)
	on.button(Rect2(x+492,low+18,264,46),"Settlers II settings","defaults",not changed(s),"Back to the settings of a new town")

static func military(on, s: Dictionary, x: float, y: float) -> String:
	for i in ROWS.size():
		var line: Array = ROWS[i]
		var key: String = line[0]
		var top := y+80+86*i
		on.plate(Rect2(x+24,top,732,78),on.OCEAN)
		on.write(line[1],x+42,top+31,18,on.IVORY,on.heavy)
		on.write(meaning(s,key),x+42,top+56,14,on.MINT)
		scale(on,Rect2(x+392,top+12,346,34),"setting/"+key,Command.setting(s,key),Command.SCALE[key],line[1])
		on.write(line[2],x+394,top+66,13,on.FAINT)
		on.write(line[3],x+394,top+66,13,on.FAINT,on.normal,on.R,342)
	return "Every garrison follows these orders unless you choose a number of guards for it. One guard always stays."

static func goods(on, s: Dictionary, x: float, y: float) -> String:
	for i in Shares.WEIGHTS.size():
		var name: String = Shares.WEIGHTS.keys()[i]
		on.button(Rect2(x+24,y+80+61*i,158,53),good(name),"goodsrow/"+name,name==row,"Who gets how much of it","bread" if name=="food" else name,16)
	var kinds := Shares.trades(row)
	for i in kinds.size():
		var at := Vector2(x+200+282*(i/7),y+80+61*(i%7))
		var value := Shares.setting(s,row,kinds[i])
		on.plate(Rect2(at,Vector2(274,53)),on.OCEAN)
		on.write(trade(kinds[i]),at.x+12,at.y+20,15,on.IVORY,on.heavy)
		on.write(str(value) if value else "None",at.x+12,at.y+20,14,on.MINT if value else on.ORANGE,on.normal,on.R,250)
		scale(on,Rect2(at+Vector2(10,28),Vector2(254,18)),"portion/"+kinds[i],value,Shares.MOST,trade(kinds[i]))
	return "Fresh goods are shared out in these proportions. A trade set to nothing gets only what is left in the stores."

static func carriers(on, s: Dictionary, x: float, y: float) -> String:
	var order := Haulage.order(s)
	for i in order.size():
		var who: int = order[i]
		var r := Rect2(x+24,y+76+29*i,420,27)
		var hot: bool = on.register(r,"haulpick/%d"%who,"Choose it, then move it up or down")
		on.plate(r,on.GOLD if who==picked else (on.BRASS if hot else on.LINE),3)
		on.plate(r.grow(-1),on.JADE if who==picked else on.OCEAN,2)
		on.write(str(i+1),x+32,r.position.y+19,14,on.FAINT,on.normal,on.R,22)
		on.Pen.icon(on,Haulage.ICONS[who],Vector2(x+80,r.get_center().y),24)
		on.write(Haulage.NAMES[who],x+104,r.position.y+19,15,on.IVORY,on.heavy if who==picked else on.normal)
	var at := order.find(picked)
	on.write(Haulage.NAMES[picked],x+470,y+106,20,on.GOLD,on.heavy)
	var steps := [["top","To the top"],["up","Up"],["down","Down"],["bottom","To the bottom"]]
	for i in steps.size():
		on.button(Rect2(x+470,y+126+58*i,286,48),steps[i][1],"haul/"+steps[i][0],false)
	on.lines("Place %d of %d. Carriers lift the good that stands highest here, and the oldest load first among equals."%[at+1,order.size()],x+470,y+386,280,15,on.FAINT,20)
	return "This is what a carrier takes first from a flag where several goods are waiting."

static func tools(on, s: Dictionary, x: float, y: float) -> String:
	var kits := ToolOrders.START.keys()
	for i in kits.size():
		var kit: String = kits[i]
		var at := Vector2(x+24+370*(i/6),y+80+71*(i%6))
		var value := ToolOrders.priority(s,kit)
		var title: String = ToolOrders.Equipment.LABELS[kit]
		on.plate(Rect2(at,Vector2(362,63)),on.OCEAN)
		on.Pen.icon(on,"kit/"+kit,at+Vector2(30,31),38)
		on.write(title,at.x+60,at.y+24,16,on.IVORY,on.heavy)
		on.write("%d in the chest   ·   %s"%[maxi(0,on.sim.Residents.unclaimed(s,kit)),str(value) if value else "none"],at.x+60,at.y+24,14,on.MINT if value else on.ORANGE,on.normal,on.R,288)
		scale(on,Rect2(at+Vector2(58,35),Vector2(292,19)),"toolrate/"+kit,value,ToolOrders.MOST,title)
	return "Tools you order in the tool chest come first. The others are drawn by lot with these chances. The remaining tools are made when somebody needs one."
