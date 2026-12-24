extends "page.gd"

# The military settings (RttR iwMilitary).
const Command:=preload("../core/command.gd")
const ROWS:=[["strong","Who goes to the border","The weak","The strong"],["attack","Who joins an attack","Nobody","Most"],
	["aid","Who helps a garrison nearby","Nobody","One for each enemy"],
	["inner","Garrisons inland","One guard","Full"],["middle","Garrisons near the border","One guard","Full"],["border","Garrisons at the border","One guard","Full"]]

func title() -> String:
	return "Military"

func size(_on) -> Vector2:
	return Vector2(300,ROWS.size()*62+86)

func draw(on) -> void:
	for i in ROWS.size():
		var row:Array=ROWS[i]
		var y:=i*62.
		on.write(row[1],at(0,0).x,at(0,y+15).y,16,on.INK,on.heavy)
		on.slider(area(0,y+21,300,18),Command.setting(sim.s,row[0]),Command.SCALE[row[0]],".set/"+row[0],"",may_order())
		on.write(row[2],at(22,0).x,at(0,y+53).y,13,on.DIM)
		on.write(row[3],at(22,0).x,at(0,y+53).y,13,on.DIM,on.normal,on.R,256)
	var y:=ROWS.size()*62.
	# How many hold each rank, from the recruit upwards.
	for rank in Watch.TOP+1:
		var spot:=area(rank*60.+2,y,56,44)
		var count:int=sim.s.guards.filter(func(g):return g.rank==rank and not g.has("dead")).size()
		on.field(spot)
		on.write(str(count),spot.position.x,spot.position.y+20,17,on.INK if count else on.DIM,on.heavy,on.C,56)
		for n in rank:on.draw_rect(Rect2(spot.position+Vector2(28-rank*3.5+n*7,30),Vector2(5,5)),on.RED)
		on.register(spot,"block",Watch.title(sim.s,{"rank":rank,"origin":sim.s.culture}))
	on.button(area(90,box.size.y-28,120,28),"Default",".reset",false,"As in a new town",may_order() and sim.s.has("command"))

func act(words:Array) -> void:
	match words[0]:
		".set":Command.change(sim,words[1],int(words[2]))
		".reset":Command.reset(sim)
