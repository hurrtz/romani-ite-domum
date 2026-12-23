extends "page.gd"

# Every ship and what it is doing (RttR iwShip).
const Ships:=preload("../core/ships.gd")

func title() -> String:
	return "Ships"

func size(_on) -> Vector2:
	return Vector2(320,maxi(1,sim.s.get("ships",[]).size())*46-4)

func draw(on) -> void:
	var fleet:Array=sim.s.get("ships",[])
	if not fleet:on.centered("No ships yet",area(0,0,320,42),16,on.DIM,on.normal)
	for i in fleet.size():
		var row:=area(0,i*46,320,42)
		var hot:bool=on.register(row,"seek/%d"%fleet[i].id,"Go there")
		on.field(row,false,hot)
		on.mark("ship",row.position+Vector2(22,21),true)
		on.write(Ships.title(sim.s,fleet[i]),row.position.x+46,row.position.y+18,16,on.INK,on.heavy)
		on.write(Ships.status(sim.s,fleet[i]),row.position.x+46,row.position.y+35,14,on.DIM)
