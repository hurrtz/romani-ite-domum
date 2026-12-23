extends "page.gd"

# The places an island can be kept in. Overwriting asks a second time.
var saving:=false
var info:={}
var sure:=""

func begin(words:Array) -> void:
	saving=words.size()>1 and words[1]=="save"
	refresh()

func refresh() -> void:
	info={} if game.isolated else game.disk.summaries()

func title() -> String:
	return "Save" if saving else "Load"

func slots() -> Array:
	return ["one","two","three"] if saving else game.Saves.SLOTS

func size(_on) -> Vector2:
	return Vector2(420,slots().size()*52+(26 if game.save_issue else -4))

func draw(on) -> void:
	var list:=slots()
	for i in list.size():
		var slot:String=list[i]
		var words:String=info.get(slot,"Empty")
		var full:bool=words!="Empty"
		var open:bool=saving or words not in ["Empty","Unreadable","From another version"]
		var row:=area(0,i*52,420,48)
		on.field(row)
		on.write(game.Saves.LABELS[game.Saves.SLOTS.find(slot)],row.position.x+12,row.position.y+20,16,on.INK,on.heavy)
		on.write(words,row.position.x+12,row.position.y+39,14,on.DIM)
		var caption:="Save" if saving else "Load"
		var command:="."+("save" if saving else "load")+"/"+slot
		if (saving and full or not saving and not game.front) and sure!=slot:command=".sure/"+slot
		elif sure==slot:caption="Replace" if saving else "Really?"
		on.button(Rect2(row.position+Vector2(322,8),Vector2(90,32)),caption,command,sure==slot,"The island now in play is lost" if sure==slot and not saving else "",open)
	if game.save_issue:on.centered(game.save_issue,area(0,list.size()*52,420,24),14,on.WARN,on.normal)

func act(words:Array) -> void:
	match words[0]:
		".sure":sure=words[1]
		".save":
			if game.store_game(words[1]):
				refresh()
				sure=""
				game.sound.cue("place")
		".load":game.resume_game(words[1])
