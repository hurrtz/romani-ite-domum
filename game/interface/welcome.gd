extends RefCounted

const Story = preload("../core/lanterns.gd")
const Sign = preload("../art/wordmark.png")
const Pen = preload("../view/brush.gd")
const ALLOWED := [
	"title","leave","retry","menu","help","topic","close","dismiss","quit","full","continue",
	"campaign","port","pilot","reply","setsail",
	"saves","load","restore","new","begin","seed","option","mode","culture",
	"audio","music","effects","captions","listen","volume"
]
var current := {}
# The last island was saved by another version of the game.
var outdated := false
var cursor := 0
var entries := []

func open(game) -> void:
	current = {}
	if not game.isolated and game.disk.exists("auto"):
		var record: Dictionary = game.disk.read("auto")
		if record.is_empty():
			game.write_protected = true
			outdated = game.disk.outdated("auto")
		else:
			var town: Dictionary = record.state
			current = {
				"name":record.get("name","Island"),"day":record.get("day",1),
				"backup":record.get("recovered",false),"seed":town.seed,
				"port":town.campaign.port if town.has("campaign") else -1,
				"mode":town.get("mode","village"),"culture":town.culture,"options":town.options
			}
	game.reset_tools()
	game.front = true
	game.watching = false
	game.press_reset()
	game.world.hide()
	game.daybreak.show()
	game.sound.narrator.clear()
	game.sound.select_song(game.sound.HOMEWATERS)
	game.modal = "recovery" if game.write_protected else "title"
	game.save_issue = ""
	game.message_left = 0.0
	cursor = 0
	list_actions()

func list_actions() -> void:
	entries.clear()
	if current:
		var label := "%s   ·   Day %d"%[current.name,current.day]
		if current.port>=0:
			label = "Chapter %s   ·   "%Story.ROMAN[current.port]+label
		if current.backup: label += "   ·   Backup"
		entries.append(["continue","Continue",label,"hall"])
	entries.append(["campaign","Campaign",Story.NAME,"light"])
	entries.append(["new","Free play","Choose your island and people","mill"])
	entries.append(["saves","Load island",""])
	entries.append(["help","How to play",""])
	entries.append(["audio","Sound and captions",""])
	entries.append(["quit","Quit",""])

func notice(game) -> String:
	if game.write_protected:
		return "Your last island cannot be opened. Its file is kept, and the new island saves automatically."
	if game.front and current.is_empty():
		return "Your island will save automatically as you play."
	return "Your current settlement will replace the Previous island checkpoint."

func press(game, code: int) -> void:
	match code:
		KEY_UP: cursor = posmod(cursor-1,entries.size())
		KEY_DOWN,KEY_TAB: cursor = posmod(cursor+1,entries.size())
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			game.sound.cue("touch")
			game.act(entries[cursor][0])
		KEY_SLASH,KEY_QUESTION,KEY_F1: game.act("help")
		KEY_C: game.act("campaign")
		KEY_F: game.act("new")
		KEY_L: game.act("saves")
		KEY_A: game.act("audio")

const KEYS:={"campaign":"C","new":"F","saves":"L","help":"F1","audio":"A"}

func option(on, item: Array, box: Rect2, focus: bool) -> void:
	var major:bool=item[2]!=""
	var hovered:bool=on.register(box,item[0])
	var active:bool=hovered or focus
	var start:=box.position
	var cy:=box.get_center().y
	var colour:Color=on.GOLD if active else on.IVORY
	if major or active:
		on.plate(box,on.GOLD if active else Color("56716a"),6)
		on.plate(box.grow(-1),Color("823b25") if active else Color("1b3d42"),6)
		on.draw_line(start+Vector2(7,3),Vector2(box.end.x-7,start.y+3),Color("ffbb6e88") if active else Color("96d3c235"))
	if major:
		var culture:int=current.get("culture",0) if item[0]=="continue" else 0 if item[0]=="campaign" else 2
		Pen.miniature(on,item[3],culture,Rect2(start+Vector2(13,6),Vector2(65,65)))
		on.write(item[1],start.x+93,cy-5,24,on.IVORY,on.display)
		var subtitle:String=item[2]
		if on.length_of(subtitle,16)>box.size.x-107:
			while subtitle and on.length_of(subtitle+"…",16)>box.size.x-107:
				subtitle=subtitle.left(-1)
			subtitle+="…"
		on.write(subtitle,start.x+94,cy+21,16,on.IVORY if active else on.FAINT)
	else:
		var point:=Vector2(start.x+27,cy)
		var gem:=PackedVector2Array([point+Vector2(0,-5),point+Vector2(5,0),point+Vector2(0,5),point+Vector2(-5,0)])
		on.draw_colored_polygon(gem,on.GOLD if active else on.BRASS)
		on.write(item[1],start.x+51,cy+7,20,on.IVORY,on.heavy)
	if KEYS.has(item[0]):
		var key:=Rect2(box.end.x-48,start.y+12 if major else cy-13,30,26)
		on.plate(key,Color("071f27aa"),4)
		on.centered(KEYS[item[0]],key,14,colour)
	elif active:
		on.centered("›",Rect2(box.end.x-55,cy-20,44,40),25,on.GOLD)

func draw(on) -> void:
	var x:float=maxf(315.,on.size.x*.22)
	var h:=50.
	for entry in entries:
		h+=86 if entry[2] else 51
	var y:float=round((on.size.y-244-h)*.5)
	on.draw_texture_rect(Sign,Rect2(x-284,y,568,216),false)
	var box:=Rect2(x-232,y+235,464,h)
	on.border(box,Color("0c2229f5"),true)
	var top:=box.position.y+26
	var focused:bool=not box.has_point(on.pointer)
	for i in entries.size():
		var big:bool=entries[i][2]!=""
		if not big and entries[i-1][2]:top+=3
		option(on,entries[i],Rect2(x-208,top,416,77 if big else 49),i==cursor and focused)
		top+=86 if big else 51
	var foot:=Rect2(on.size.x-114,on.size.y-46,90,25)
	on.plate(foot,Color("0c1a21ce"))
	on.centered("v"+str(ProjectSettings.get_setting("application/config/version")),foot,14,on.IVORY)
	if on.game.save_issue:
		var notice:=Rect2(x-300,box.end.y+8,600,36)
		on.plate(notice,on.DEEP)
		on.centered(on.game.save_issue,notice,15,on.ORANGE)
