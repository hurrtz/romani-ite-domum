extends RefCounted

# The title screen: the name over the harbour and one stone tablet with
# what can be done.
const Story:=preload("../core/lanterns.gd")
const Sign:=preload("../art/wordmark.png")
const ROW:=44.
# The island of the last automatic save, or empty.
var current:={}
var cursor:=0
var entries:=[]

func open(game) -> void:
	current={}
	var recovery:=""
	if not game.isolated and game.disk.exists("auto"):
		var record:Dictionary=game.disk.read("auto")
		if record.is_empty():
			game.write_protected=true
			recovery="recovery" if game.disk.outdated("auto") else "damaged"
		else:
			var town:Dictionary=record.state
			current={"name":record.get("name","Island"),"day":record.get("day",1),"backup":record.get("recovered",false),
				"port":town.campaign.port if town.has("campaign") else -1,
				"lineup":town.get("orders_of_battle",[]),"mode":town.get("mode","village"),"culture":town.culture,"options":town.options}
	game.hud.close_all()
	game.drop_tools()
	game.press_reset()
	game.front=true
	game.watching=false
	game.world.hide()
	game.daybreak.show()
	game.sound.select_song(game.sound.HOMEWATERS)
	game.save_issue=""
	game.message_left=0.
	cursor=0
	entries.clear()
	if current:entries.append(["continue","Continue"])
	entries.append_array([["open/route","Campaign"],["open/new","New island"],["open/treasury","Treasury"],["open/saves/load","Load"],["open/options","Options"],["quit","Quit"]])
	if recovery:game.hud.open("ask/"+recovery)

func press(game,code:int) -> void:
	match code:
		KEY_UP:cursor=posmod(cursor-1,entries.size())
		KEY_DOWN,KEY_TAB:cursor=posmod(cursor+1,entries.size())
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			game.sound.cue("touch")
			game.act(entries[cursor][0])

func about() -> String:
	var words:="%s, day %d"%[current.name,current.day]
	if current.port>=0:words="Chapter %s. "%Story.ROMAN[current.port]+words
	return words+(". Backup" if current.backup else "")

func draw(on) -> void:
	var width:=280.
	var inside:=entries.size()*ROW-6.+(20. if current else 0.)
	var span:Vector2=on.outer(Vector2(width,inside)+2*on.PAD)
	var top:=roundf((on.size.y-216.-span.y)*.5)
	var x:=roundf(on.size.x*.5)
	on.draw_texture_rect(Sign,Rect2(x-284,top,568,216),false)
	var box:=Rect2(Vector2(x-span.x*.5,top+224),span).abs()
	on.register(box,"block")
	on.frame(box)
	var at:=(box.get_center()-Vector2(width,inside)*.5).round()
	for i in entries.size():
		var row:=Rect2(at,Vector2(width,ROW-6))
		if row.has_point(on.pointer) and not on.game.hud.top():cursor=i
		on.button(row,entries[i][1],entries[i][0],i==cursor,"",true,19)
		at.y+=ROW
		if i==0 and current:
			on.centered(about(),Rect2(at.x,at.y-5,width,20),14,on.DIM,on.normal)
			at.y+=20
	var version:="v"+str(ProjectSettings.get_setting("application/config/version"))
	on.write(version,on.size.x-104,on.size.y-14,13,on.INK,on.normal,on.R,90)
	on.write(version,on.size.x-105,on.size.y-15,13,on.CREAM,on.normal,on.R,90)
	if on.game.save_issue:on.label(on.game.save_issue,Vector2(x,box.end.y+8))
