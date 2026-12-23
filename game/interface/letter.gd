extends "page.gd"

# The letter that opened the chapter and what it asks for.
const Story:=preload("../core/lanterns.gd")

func port() -> int:
	return game.sim.s.campaign.port

func gone() -> bool:
	return not game.sim.s.has("campaign")

func title() -> String:
	return Story.ROMAN[port()]+"  "+Story.PORTS[port()].title

func size(on) -> Vector2:
	var c:Dictionary=Story.PORTS[port()]
	return Vector2(432,on.height_of(c.letter,400,17,21.)+68+c.goals.size()*32)

func draw(on) -> void:
	var c:Dictionary=Story.PORTS[port()]
	var high:float=on.height_of(c.letter,400,17,21.)
	on.field(area(0,0,432,high+50))
	on.lines(c.letter,at(16,0).x,at(0,26).y,400,17,on.INK,21.)
	on.write(c.writer,at(16,0).x,at(0,high+36).y,15,on.DIM,on.normal,on.R,400)
	for i in c.goals.size():
		goal(on,area(0,high+64+i*32,432,30),c.goals[i],Story.count(game.sim.s,c.goals[i][0]))

static func goal(on,row:Rect2,line:Array,count:int) -> void:
	var done:bool=count>=line[1]
	on.register(row,"block",line[5].replace(". ",".\n"))
	on.mark("palm" if done else "tablet",row.position+Vector2(17,15),true)
	on.write(line[2],row.position.x+42,row.position.y+21,16,on.DIM if done else on.INK)
	on.write("Done" if done else "%d / %d"%[count,line[1]],row.position.x,row.position.y+21,16,on.GOOD if done else on.INK,on.heavy,on.R,row.size.x-6)
