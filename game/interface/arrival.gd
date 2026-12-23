extends "page.gd"

# The gate has opened and the chapter is won.
const Story:=preload("../core/lanterns.gd")
const Gateway:=preload("../view/gateway.gd")
const Gifts:=preload("../art/keepsakes.png")

func chapter() -> int:
	return game.sim.s.campaign.port

func gone() -> bool:
	return game.sim.s.get("campaign",{}).get("done",0)<=0

func halts() -> bool:
	return true

func title() -> String:
	return Story.ROMAN[chapter()]+"  "+Story.PORTS[chapter()].title

static func gift(on,index:int,centre:Vector2,tint:=Color.WHITE,width:=48.) -> void:
	on.draw_texture_rect_region(Gifts,Rect2((centre-Vector2(width,width)*.5).round(),Vector2(width,width)),Rect2(index*96,0,96,96),tint)

func size(on) -> Vector2:
	return Vector2(432,250+on.height_of(Story.PORTS[chapter()].ending,400,17,21.)+44+(22 if note() else 0))

func note() -> String:
	return game.save_issue if game.save_issue else game.journal.notice()

func draw(on) -> void:
	var c:Dictionary=Story.PORTS[chapter()]
	on.field(area(0,0,432,186))
	Gateway.draw(on,at(216,168),Gateway.moment(),1.,1.)
	gift(on,chapter(),at(30,216))
	on.write(c.keepsake,at(64,0).x,at(0,222).y,18,on.INK,on.heavy)
	var time:int=game.sim.s.campaign.done
	on.write("%d min"%floori(time*preload("../core/calendar.gd").REAL_SECONDS/game.sim.HZ/60.),at(0,0).x,at(0,222).y,16,on.DIM,on.normal,on.R,428)
	var y:float=on.lines(c.ending,at(16,0).x,at(0,260).y,400,17,on.INK,21.)-box.position.y
	if note():on.write(note(),at(0,0).x,at(0,y).y,14,on.WARN)
	y=box.size.y-34
	on.button(area(0,y,136,32),"Stay here","close/arrival")
	if game.journal.pending:on.button(area(148,y,136,32),"Try again","retry")
	on.button(area(296,y,136,32),"Set out","nextchapter",true)
