extends "page.gd"

# The five chapters of the campaign.
const Story:=preload("../core/lanterns.gd")
const Peoples:=preload("../core/communities.gd")
const Letter:=preload("letter.gd")
const Treasury:=preload("treasury.gd")
const LIST:=300.
const WIDE:=432.
const LAST:=4
var port:=0
var pilot:=0
var reply:=false

func begin(words:Array) -> void:
	port=clampi(int(words[1]) if words.size()>1 else game.journal.unlocked,0,LAST)
	pilot=game.hud.front.current.get("culture",0)
	game.save_issue=""

func gone() -> bool:
	return not game.front

func title() -> String:
	return Story.NAME

func size(_on) -> Vector2:
	return Vector2(LIST+20+WIDE,548)

func draw(on) -> void:
	var journal=game.journal
	for i in Story.PORTS.size():
		var row:=area(0,i*88,LIST,82)
		var open:bool=i<=journal.unlocked
		var won:bool=journal.best(i)>0
		on.raised(row,i==port,on.register(row,".port/%d"%i))
		var tint:Color=on.CREAM if i==port else on.INK if open else on.LOW
		var faint:Color=on.CREAM if i==port else on.DIM
		on.centered(Story.ROMAN[i],Rect2(row.position+Vector2(6,0),Vector2(44,82)),24,tint)
		on.write(Story.PORTS[i].title,row.position.x+58,row.position.y+36,19,tint,on.display)
		var words:String=Peoples.NAMES[Story.culture(i,pilot)] if i<LAST else "Any people"
		if won:words+=". Done in %d min"%minutes(journal.best(i))
		elif not open:words="Finish chapter "+Story.ROMAN[i-1]+" first"
		on.write(words,row.position.x+58,row.position.y+58,14,faint)
		if won:Pen.artifact(on,i,row.end-Vector2(30,41),50.)
	var c:Dictionary=Story.PORTS[port]
	var x:=LIST+20
	on.field(area(x,0,WIDE,208))
	on.lines(c.ending if reply else c.letter,at(x+16,0).x,at(0,28).y,WIDE-32,17,on.INK,21.)
	on.write("From the log" if reply else c.writer,at(x+16,0).x,at(0,196).y,15,on.DIM,on.normal,on.R,WIDE-32)
	if journal.best(port):on.button(area(x+8,176,110,26),"The letter" if reply else "The reply",".reply")
	on.lines(c.arrival,at(x+4,0).x,at(0,232).y,WIDE-8,15,on.DIM)
	for i in c.goals.size():
		var goal:Array=c.goals[i]
		var spot:=area(x,300+i*30,WIDE,24)
		on.mark("tablet",spot.position+Vector2(14,12),true)
		on.write(goal[2],spot.position.x+36,spot.position.y+17,16,on.INK)
	if port<=journal.unlocked:Letter.buried(on,area(x,394,WIDE,36),port,game.treasury.owns(Treasury.Artifacts.find(port)))
	if port==LAST:
		for i in Peoples.NAMES.size():
			on.button(area(x+i*(WIDE+2)/5.,434,(WIDE+2)/5.-2,28),Peoples.NAMES[i].get_slice(" ",0),".pilot/%d"%i,pilot==i,Peoples.NAMES[i]+"\n"+Peoples.DESCRIPTIONS[i],true,14)
		on.planned(area(0,468,box.size.x,26))
	var note:String=game.save_issue if game.save_issue else journal.notice() if journal.notice() else game.treasury.notice()
	if note:on.write(note,at(0,0).x,at(0,508).y,14,on.WARN)
	on.button(area(0,510,150,36),"Back","close/"+key)
	if journal.pending or game.treasury.pending:on.button(area(x,510,150,36),"Try again","retry")
	else:Treasury.shelf(on,game,area(x,510,232,36))
	on.button(area(box.size.x-190,510,190,36),"Set sail","setsail/%d/%d"%[port,pilot],true,"",port<=journal.unlocked,18)

static func minutes(ticks:int) -> int:
	return maxi(1,floori(ticks*preload("../core/calendar.gd").REAL_SECONDS/10./60.))

func act(words:Array) -> void:
	match words[0]:
		".port":
			port=clampi(int(words[1]),0,LAST)
			reply=false
		".pilot":
			if int(words[1]) in range(Peoples.NAMES.size()):pilot=int(words[1])
		".reply":reply=not reply

func press(code:int) -> bool:
	if code in [KEY_UP,KEY_DOWN]:act([".port",str(port+(1 if code==KEY_DOWN else -1))])
	else:return false
	return true
