extends RefCounted

# The orders that hold for the whole town, on the scales of Settlers II.
const Command = preload("../core/command.gd")
const Book = preload("../core/catalog.gd")
const ROWS := [
	["strong","Who mans the garrisons","Weak","Strong"],
	["attack","How many may attack","None","Most"],
	["inner","Garrisons inland","One guard","Full"],
	["middle","Garrisons near the border","One guard","Full"],
	["border","Garrisons at the border","One guard","Full"]
]

static func handle(game, action: String, arg: String, value: int) -> void:
	match action:
		"priorities":
			game.modal = "priorities"
			game.message_left = 0.0
		"setting":
			if game.modal!="priorities":return
			var why := Command.change(game.sim,arg,value)
			if why:game.tell(why)
			else:game.sound.cue("place")
		"defaults":
			if game.modal!="priorities":return
			Command.reset(game.sim)
			game.sound.cue("place")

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

static func draw(on) -> void:
	var s: Dictionary = on.sim.s
	var box := Rect2(on.size/2-Vector2(390,310),Vector2(780,620))
	on.window(box,"Town orders   ·   Military")
	var x := box.position.x
	var y := box.position.y
	for i in ROWS.size():
		var row: Array = ROWS[i]
		var key: String = row[0]
		var top := y+80+86*i
		on.plate(Rect2(x+24,top,732,78),on.OCEAN)
		on.write(row[1],x+42,top+31,18,on.IVORY,on.heavy)
		on.write(meaning(s,key),x+42,top+56,14,on.MINT)
		scale(on,Rect2(x+392,top+12,346,34),"setting/"+key,Command.setting(s,key),Command.SCALE[key],row[1])
		on.write(row[2],x+394,top+66,13,on.FAINT)
		on.write(row[3],x+394,top+66,13,on.FAINT,on.normal,on.R,342)
	var low := box.end.y-90
	on.lines("Every garrison follows these orders unless you choose a number of guards for it. One guard always stays.",x+28,low+12,440,15,on.FAINT,20)
	on.button(Rect2(x+492,low+18,264,46),"Settlers II settings","defaults",not s.has("command"),"Back to the settings of a new town")
