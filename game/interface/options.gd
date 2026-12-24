extends "page.gd"

# Sound, screen, saving and leaving.
const CREDITS:="Set in Cinzel by Natanael Gama and Alegreya Sans by Juan Pablo del Peral, both under the SIL Open Font License."

func title() -> String:
	return "Options"

func size(on) -> Vector2:
	return Vector2(300,(126. if game.front else 278.)+(38. if war() else 0.)+on.height_of(CREDITS,300,13,16.)+8)

func draw(on) -> void:
	var y:=0.
	for row in [["music","Music","horn"],["effects","Sounds","mask"]]:
		var on_now:bool=game.sound.get(row[0])
		on.token(at(0,y),row[2],"sound/"+row[0],"Switch off" if on_now else "Switch on",on_now)
		on.write(row[1],at(52,0).x,at(0,y+15).y,15,on.INK,on.heavy)
		on.slider(area(52,y+20,248,20),game.sound.levels[row[0]]/10 if on_now else 0,10,".level/"+row[0])
		y+=50
	on.button(area(0,y+4,300,32),"Leave full screen" if full() else "Full screen","full")
	y+=42
	if not game.front:
		on.button(area(0,y,146,32),"Save","open/saves/save")
		on.button(area(154,y,146,32),"Load","open/saves/load")
		on.button(area(0,y+38,300,32),"Title screen","title")
		on.button(area(0,y+76,300,32),"Save and quit" if not game.write_protected else "Quit","quit")
		on.centered(str(sim.town_name())+", day %d"%sim.day(),area(0,y+(152 if war() else 114),300,24),15,on.DIM,on.normal)
		y+=148
		if war():
			on.button(area(0,y-34,300,32),"Give up","open/ask/surrender")
			y+=38
	on.lines(CREDITS,at(0,0).x,at(0,y+14).y,300,13,on.DIM,16.,on.C)

# Only against other towns on the same island.
func war() -> bool:
	return not game.front and game.sim.rivals.size()>0 and not game.sim.s.has("lost")

func full() -> bool:
	return game.get_window().mode==Window.MODE_FULLSCREEN

func act(words:Array) -> void:
	if words[0]==".level":game.sound.level(words[1],int(words[2])*10)
