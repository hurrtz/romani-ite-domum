extends "page.gd"

# What the campaign has brought home for good: five keepsakes from the gates
# and five finds from under the cairns. Three go along to the next island.
const Artifacts:=preload("../core/artifacts.gd")
const Story:=preload("../core/lanterns.gd")
const Atlas:=preload("../core/landmarks.gd")
const CARD:=Vector2(162,196)
const PITCH:=Vector2(172,206)

func gone() -> bool:
	return not game.front

func title() -> String:
	return "Treasury"

func size(_on) -> Vector2:
	return Vector2(PITCH.x*Artifacts.CHAPTERS-10,PITCH.y*2+46)

# Where a find lies, as far as its letter tells.
static func side(port:int) -> String:
	var place:Array=Story.PORTS[port].cairn
	return Atlas.direction(G.at(place[0],place[1])).to_lower()

func draw(on) -> void:
	for id in Artifacts.NAMES.size():
		card(on,id,Rect2(box.position+PITCH*Vector2(id%Artifacts.CHAPTERS,floori(id/float(Artifacts.CHAPTERS))),CARD))
	var y:=PITCH.y*2
	var taken:Array=game.treasury.taken()
	var left:float=box.size.x-170.
	on.write("%d of %d go along to the next island"%[taken.size(),Artifacts.CARRY],at(2,0).x,at(0,y+17).y,17,on.INK,on.heavy)
	var note:String=game.save_issue if game.save_issue else game.treasury.notice()
	if note:on.write(note,at(2,0).x,at(0,y+37).y,14,on.WARN)
	else:on.write("Click a piece to take it along or to leave it at home. On the island it stands beside your Hall.",at(2,0).x,at(0,y+37).y,15,on.DIM)
	if game.treasury.pending:on.button(area(left-160,y+8,150,36),"Try again","retry")
	on.button(area(left,y+8,170,36),"Back","close/"+key,true)

func card(on,id:int,row:Rect2) -> void:
	var port:=Artifacts.chapter(id)
	var chapter:Dictionary=Story.PORTS[port]
	var owned:bool=game.treasury.owns(id)
	var taken:bool=id in game.treasury.taken()
	var known:bool=owned or port<=game.journal.unlocked
	on.raised(row,taken,on.register(row,".take/%d"%id if owned else "block",Artifacts.STORIES[id] if owned else "") and owned)
	var picture:=Rect2(row.position+Vector2(0,8),Vector2(row.size.x,84))
	var name:String=Artifacts.NAMES[id]
	var words:String=Artifacts.DEEDS[id]
	if not known:
		on.centered("?",picture,44,on.LOW,on.display)
		name="Chapter "+Story.ROMAN[port]
		words=""
	elif not owned:
		if Artifacts.buried(id):name="Something buried"
		words="%s, in the %s"%[chapter.title,side(port)] if Artifacts.buried(id) else "Finish “%s”"%chapter.title
	if known:Pen.artifact(on,id,picture.get_center(),100.,Color.WHITE if owned else Color(0,0,0,.24))
	var tint:Color=on.CREAM if taken else on.INK if owned else on.LOW
	on.centered(name,Rect2(row.position+Vector2(0,100),Vector2(row.size.x,22)),16,tint,on.heavy)
	on.lines(words,row.position.x+9,row.position.y+137,row.size.x-18,14,tint if taken else on.DIM,16.,on.C)

func act(words:Array) -> void:
	if words[0]==".take" and game.treasury.choose(int(words[1]))!=OK:game.save_issue=game.treasury.notice()

# The three places on a page from which one sets out. Nothing while the
# treasury is empty.
static func shelf(on,game,row:Rect2) -> void:
	if not game.treasury.owned():return
	var taken:Array=game.treasury.taken()
	var hint:="Treasury"
	for id in taken:hint+="\n%s: %s"%[Artifacts.NAMES[id],Artifacts.DEEDS[id]]
	var hot:bool=on.register(row,"open/treasury",hint)
	on.write("Taken along",row.position.x,row.get_center().y+5,15,on.INK if hot else on.DIM,on.heavy,on.R,row.size.x-126)
	for i in Artifacts.CARRY:
		var spot:=Rect2(row.end.x-118+i*40.,row.position.y,38,row.size.y)
		on.field(spot,false,hot)
		if i<taken.size():Pen.artifact(on,taken[i],spot.get_center(),32.)
