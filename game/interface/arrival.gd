extends "page.gd"

# The gate has opened and the chapter is won.
const Story:=preload("../core/lanterns.gd")
const Gateway:=preload("../view/gateway.gd")
const Artifacts:=preload("../core/artifacts.gd")

func chapter() -> int:
	return game.sim.s.campaign.port

func gone() -> bool:
	return game.sim.s.get("campaign",{}).get("done",0)<=0

func halts() -> bool:
	return true

func title() -> String:
	return Story.ROMAN[chapter()]+"  "+Story.PORTS[chapter()].title

func size(on) -> Vector2:
	return Vector2(432,262+on.height_of(Story.PORTS[chapter()].ending,400,17,21.)+44+(22 if note() else 0))

func note() -> String:
	if game.save_issue:return game.save_issue
	return game.journal.notice() if game.journal.notice() else game.treasury.notice()

func draw(on) -> void:
	var c:Dictionary=Story.PORTS[chapter()]
	on.field(area(0,0,432,186))
	Gateway.draw(on,at(216,168),Gateway.moment(),1.,1.)
	Pen.artifact(on,chapter(),at(30,219),50.)
	on.write(c.keepsake,at(64,0).x,at(0,213).y,18,on.INK,on.heavy)
	on.write(Artifacts.DEEDS[chapter()],at(64,0).x,at(0,234).y,15,on.DIM)
	var time:int=game.sim.s.campaign.done
	on.write("%d min"%floori(time*preload("../core/calendar.gd").REAL_SECONDS/game.sim.HZ/60.),at(0,0).x,at(0,213).y,16,on.DIM,on.normal,on.R,428)
	var y:float=on.lines(c.ending,at(16,0).x,at(0,272).y,400,17,on.INK,21.)-box.position.y
	if note():on.write(note(),at(0,0).x,at(0,y).y,14,on.WARN)
	y=box.size.y-34
	on.button(area(0,y,136,32),"Stay here","close/arrival")
	if game.journal.pending or game.treasury.pending:on.button(area(148,y,136,32),"Try again","retry")
	on.button(area(296,y,136,32),"Set out","nextchapter",true)
