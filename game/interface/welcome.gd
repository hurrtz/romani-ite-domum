extends RefCounted

const Story = preload("../core/lanterns.gd")
const Sign = preload("../art/wordmark.png")
const Pen = preload("../view/brush.gd")
const ALLOWED := [
	"title","leave","retry","menu","help","topic","close","dismiss","quit","full","continue",
	"campaign","port","pilot","reply","setsail",
	"saves","load","restore","new","begin","seed","option","mode","culture",
	"audio","music","effects","voices","captions","listen","volume"
]
var current := {}
var clock := 0.0
var cursor := 0
var entries := []

func open(game) -> void:
	current = {}
	if not game.isolated and game.disk.exists("auto"):
		var record: Dictionary = game.disk.read("auto")
		if record.is_empty():
			game.write_protected = true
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
	clock = 0.0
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
	entries.append(["audio","Sound and voices",""])
	entries.append(["quit","Quit",""])

func notice(game) -> String:
	if game.write_protected:
		return "Autosave is off. Save this island in a manual slot."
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

func option(on, item: Array, box: Rect2, focus: bool) -> void:
	var major: bool = item[2]!=""
	var hovered: bool = on.register(box,item[0])
	var active: bool = hovered or focus
	var base := Color("834323") if active else Color("1e4147") if major else Color("122d32")
	on.plate(box,on.GOLD if active else on.LINE if major else Color("2c5050"))
	on.plate(box.grow(-1),base)
	var start := box.position
	if major:
		var culture: int = current.get("culture",0) if item[0]=="continue" else 0 if item[0]=="campaign" else 2
		Pen.miniature(on,item[3],culture,Rect2(start+Vector2(12,5),Vector2(64,65)))
		on.write(item[1],start.x+93,start.y+33,23,on.IVORY,on.display)
		on.write(item[2],start.x+94,start.y+58,16,on.IVORY if active else on.FAINT)
		on.draw_line(start+Vector2(5,2),Vector2(box.end.x-5,start.y+2),on.BRASS if active else on.LINE)
	else:
		on.centered(item[1],box,19,on.IVORY if active else Color("e3e3c9"),on.heavy)
	if active:
		var p := Vector2(box.end.x-24,box.get_center().y)
		on.draw_colored_polygon(PackedVector2Array([p+Vector2(-4,-7),p+Vector2(4,0),p+Vector2(-4,7)]),on.GOLD)

func draw(on) -> void:
	var x := maxf(326.0,on.size.x*.5-391.0)
	var h := 46.0
	for entry in entries:
		h+=85 if entry[2] else 58
	var y: float = (on.size.y-162-h)*.5
	on.draw_texture_rect(Sign,Rect2(x-302,y,604,160),false)
	var box := Rect2(x-218,y+162,436,h)
	on.border(box,Color("0d252cf5"),true)
	var top := box.position.y+26
	var focused: bool = not box.has_point(on.pointer)
	for i in entries.size():
		var big: bool = entries[i][2]!=""
		option(on,entries[i],Rect2(x-193,top,386,76 if big else 49),i==cursor and focused)
		top+=85 if big else 58
	var foot := Rect2(on.size.x-158,on.size.y-45,135,27)
	on.plate(foot,Color("0c1a21ce"))
	on.centered("Alderwake  "+str(ProjectSettings.get_setting("application/config/version")),foot,14,on.FAINT)
	if on.game.save_issue:
		on.centered(on.game.save_issue,Rect2(x-307,box.end.y+8,614,36),15,on.ORANGE)
