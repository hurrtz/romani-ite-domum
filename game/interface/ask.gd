extends "page.gd"

# What has to be settled before the game goes on.
const TEXTS:={
	"unsaved":["Leave the island?","It is not saved automatically, because an older island could not be read. Save it in a slot of its own to keep it.","Leave","leave_now"],
	"exit_error":["Not saved","Your island could not be saved. If you leave now, what happened since the last save is lost.","Quit","shutdown"],
	"exit_story":["Chapter not recorded","The end of the chapter could not be written down. A saved island brings it back later.","Quit","shutdown"],
	"exit_treasury":["Treasury not saved","What this island brought to the treasury could not be written down. A saved island brings it back later.","Quit","shutdown"],
	"surrender":["Give up?","Your town will burn down. The others play on, and you can watch.","Give up","giveup"],
	"fallen":["Your Hall has fallen","An enemy soldier is inside. The Hall and all it holds belong to the enemy now, and your people flee. The others play on, and you can watch.","Title screen","title"],
	"alone":["The island is yours","Every other town has fallen. You can go on building.","Title screen","title"],
	"recovery":["Another version","Your last island comes from another version of the game and cannot be opened. Its file is kept.","Go on","close/ask/recovery"],
	"damaged":["Damaged save","Your last island cannot be read. Its file is kept, and the next island is saved as usual.","Go on","close/ask/damaged"],
}
var which:=""

func begin(words:Array) -> void:
	which=words[1]

func halts() -> bool:
	return true

func title() -> String:
	return TEXTS[which][0]

func size(on) -> Vector2:
	return Vector2(320,on.height_of(TEXTS[which][1],320,16)+52+(20 if game.save_issue else 0))

func draw(on) -> void:
	var y:float=on.lines(TEXTS[which][1],at(0,0).x,at(0,16).y,320,16)-box.position.y
	if game.save_issue:on.write(game.save_issue,at(0,0).x,at(0,y).y,14,on.WARN)
	y=box.size.y-34
	if which in ["recovery","damaged"]:on.button(area(90,y,140,32),TEXTS[which][2],TEXTS[which][3],true)
	else:
		on.button(area(16,y,140,32),"Stay","close/"+key)
		on.button(area(164,y,140,32),TEXTS[which][2],TEXTS[which][3],true)
