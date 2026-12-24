extends "page.gd"

# The letter that opened the chapter and what it asks for.
const Story:=preload("../core/lanterns.gd")
const Artifacts:=preload("../core/artifacts.gd")

func port() -> int:
	return game.sim.s.campaign.port

func gone() -> bool:
	return not game.sim.s.has("campaign")

func title() -> String:
	return Story.ROMAN[port()]+"  "+Story.PORTS[port()].title

func size(on) -> Vector2:
	var c:Dictionary=Story.PORTS[port()]
	return Vector2(432,on.height_of(c.letter,400,17,21.)+68+c.goals.size()*32+(46 if game.sim.s.campaign.has("cairn") else 0))

func draw(on) -> void:
	var c:Dictionary=Story.PORTS[port()]
	var high:float=on.height_of(c.letter,400,17,21.)
	on.field(area(0,0,432,high+50))
	on.lines(c.letter,at(16,0).x,at(0,26).y,400,17,on.INK,21.)
	on.write(c.writer,at(16,0).x,at(0,high+36).y,15,on.DIM,on.normal,on.R,400)
	for i in c.goals.size():
		goal(on,area(0,high+64+i*32,432,30),c.goals[i],Story.count(game.sim.s,c.goals[i][0]))
	if game.sim.s.campaign.has("cairn"):buried(on,area(0,high+72+c.goals.size()*32,432,36),port(),Story.Cairn.taken(game.sim.s))

# Where the chapter's find lies, or what it was.
static func buried(on,row:Rect2,chapter:int,home:bool) -> void:
	on.field(Rect2(row.position,Vector2(36,36)))
	var id:=Artifacts.find(chapter)
	if home:
		Pen.artifact(on,id,row.position+Vector2(18,18),32.)
		on.register(row,"block",Artifacts.DEEDS[id])
		on.write(Artifacts.NAMES[id],row.position.x+46,row.position.y+23,16,on.DIM)
		on.write("In the treasury",row.position.x,row.position.y+23,16,on.GOOD,on.heavy,on.R,row.size.x-6)
		return
	Pen.cairn(on,false,row.position+Vector2(18,25),.72)
	on.lines(Story.PORTS[chapter].hint,row.position.x+46,row.position.y+14,row.size.x-50,14,on.INK,17.)

static func goal(on,row:Rect2,line:Array,count:int) -> void:
	var done:bool=count>=line[1]
	on.register(row,"block",line[5].replace(". ",".\n"))
	on.mark("palm" if done else "tablet",row.position+Vector2(17,15),true)
	on.write(line[2],row.position.x+42,row.position.y+21,16,on.DIM if done else on.INK)
	on.write("Done" if done else "%d / %d"%[count,line[1]],row.position.x,row.position.y+21,16,on.GOOD if done else on.INK,on.heavy,on.R,row.size.x-6)
