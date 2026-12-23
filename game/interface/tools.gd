extends "page.gd"

# How often the smith makes each tool (RttR iwTools).
const Orders:=preload("../core/tool_orders.gd")

func title() -> String:
	return "Tools"

func size(_on) -> Vector2:
	return Vector2(428,6*52+34)

func draw(on) -> void:
	var kits:=Orders.START.keys()
	for i in kits.size():
		var kit:String=kits[i]
		var x:=floori(i/6.)*220.
		var y:=i%6*52.
		on.field(area(x,y,44,46))
		on.good("kit/"+kit,at(x+22,y+17),on.grain<1.5)
		on.write(str(maxi(0,sim.Residents.unclaimed(sim.s,kit))),at(x,0).x,at(0,y+42).y,13,on.INK,on.heavy,on.C,44)
		on.register(area(x,y,44,46),"block","In store")
		on.write(Orders.Equipment.LABELS[kit],at(x+52,0).x,at(0,y+15).y,15,on.INK,on.heavy)
		on.slider(area(x+52,y+22,156,18),Orders.priority(sim.s,kit),Orders.MOST,".set/"+kit,"",may_order())
	on.button(area(154,box.size.y-28,120,28),"Default",".reset",false,"As in a new town",may_order() and sim.s.has("toolkit"))

func act(words:Array) -> void:
	match words[0]:
		".set":Orders.change(sim.s,words[1],int(words[2]))
		".reset":sim.s.erase("toolkit")
