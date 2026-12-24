extends "page.gd"

# The fight for the two Halls.
const Siege:=preload("../core/siege.gd")
const Duels:=preload("../view/duels.gd")
const Ruin:=preload("../art/ruins.png")

func gone() -> bool:
	return not game.sim.rival or game.sim.winner()!="" and not game.sim.s.has("siege")

func title() -> String:
	var town=game.sim
	return "Gullhaven" if not town.s.has("siege") or town.s.siege.stage=="duel" else town.winner()

func plan() -> Dictionary:
	return game.sim.s.siege if game.sim.s.has("siege") else Siege.plan(game.sim)

func words() -> String:
	var town=game.sim
	if not town.s.has("siege"):
		var why:String=Siege.reason(town)
		return why if why else "The guards of both Halls meet in single combat until one side has nobody left. The losing town burns, and what its Hall holds goes to the winner."
	match plan().stage:
		"duel":return "%d against %d"%[plan().ours.size(),plan().theirs.size()]
		"ruins":return "The stores of the fallen Hall lie open. Send a ship to fetch them." if Siege.won(town.s) else "Gullhaven will send a ship for your stores."
		"claimed":return "The stores have reached the winner’s Hall."
	return "The ship is on its way."

func action() -> Array:
	var town=game.sim
	if game.watching:return []
	if not town.s.has("siege"):return [] if Siege.reason(town) else ["Challenge","challenge"]
	if plan().stage=="ruins" and Siege.won(town.s):return ["Send the ship","recover"]
	return []

func fighting() -> bool:
	return game.sim.s.has("siege") and plan().stage=="duel"

func size(on) -> Vector2:
	return Vector2(336,(258 if fighting() else 150)+on.height_of(words(),336,16)+(46 if action() else 0)+48)

func side(on,x:float,town,name:String,count:int) -> void:
	on.field(area(x,0,160,130))
	if Siege.fallen(town.s):on.draw_texture_rect(Ruin,area(x+26,16,109,77),false)
	else:on.thumb("hall",town.s.culture,at(x+80,50))
	on.centered(name,area(x,84,160,20),16)
	on.centered(town.Book.numbered(count,"soldier"),area(x,104,160,20),14,on.DIM,on.normal)

func draw(on) -> void:
	var m:=plan()
	side(on,0,game.sim,"Your Hall",m.ours.size())
	side(on,176,game.sim.rival,"Gullhaven",m.theirs.size())
	var top:=154.
	if fighting():
		Duels.strip(on,area(0,140,336,100),Siege.sides(game.sim),m,game.accumulator/game.Sim.STEP)
		top=262.
	var y:float=on.lines(words(),at(0,0).x,at(0,top).y,336,16,on.INK,0.,on.C)-box.position.y-6
	if action():on.button(area(88,y,160,34),action()[0],action()[1],true)
	on.button(area(88,box.size.y-34,160,32),"Come home" if game.watching else "Look across","visit")
