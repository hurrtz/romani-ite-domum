extends "page.gd"

# One piece from the treasury: the find that has just come home, or one
# that stands beside the Hall.
const Artifacts:=preload("../core/artifacts.gd")
const WIDTH:=320.
var id:=0

func begin(words:Array) -> void:
	id=clampi(int(words[1]),0,Artifacts.NAMES.size()-1)

func title() -> String:
	return Artifacts.NAMES[id]

func note() -> String:
	if game.treasury.notice():return game.treasury.notice()
	if Artifacts.has(sim.s,id):return "It stands beside your Hall."
	return "It goes along to your next island." if id in game.treasury.taken() else "It waits in the treasury on the title screen."

func size(on) -> Vector2:
	return Vector2(WIDTH,142+on.height_of(Artifacts.STORIES[id],WIDTH,16)+on.height_of(Artifacts.DEEDS[id],WIDTH,17)+on.height_of(note(),WIDTH,15)+52)

func draw(on) -> void:
	on.field(area(0,0,WIDTH,128))
	Pen.artifact(on,id,at(WIDTH*.5,64),100.)
	var y:float=on.lines(Artifacts.STORIES[id],at(0,0).x,at(0,150).y,WIDTH,16,on.DIM,0.,on.C)
	y=on.lines(Artifacts.DEEDS[id],at(0,0).x,y+4,WIDTH,17,on.INK,0.,on.C)
	on.lines(note(),at(0,0).x,y+4,WIDTH,15,on.WARN if game.treasury.notice() else on.DIM,0.,on.C)
	on.button(area(90,box.size.y-34,140,32),"Go on","close/"+key,true)
