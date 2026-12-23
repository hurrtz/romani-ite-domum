extends "page.gd"

# What a carrier takes first where several goods lie (RttR iwTransport).
const Haulage:=preload("../core/haulage.gd")
const ACROSS:=5
static var picked:=0

func title() -> String:
	return "Transport"

func size(_on) -> Vector2:
	return Vector2(ACROSS*58-4,3*58+66)

func draw(on) -> void:
	var order:=Haulage.order(sim.s)
	for i in order.size():
		var who:int=order[i]
		var spot:=area(i%ACROSS*58,floori(i/float(ACROSS))*58,54,54)
		var hot:bool=on.register(spot,".pick/%d"%who,Haulage.NAMES[who])
		on.raised(spot,who==picked,hot)
		on.good(Haulage.ICONS[who],spot.get_center()+Vector2(0,3),true)
		on.write(str(i+1),spot.position.x+5,spot.position.y+15,13,on.CREAM if who==picked else on.DIM,on.heavy)
	var place:=order.find(picked)
	var y:=3*58.+2
	on.centered(Haulage.NAMES[picked],area(0,y,box.size.x,20),16)
	var last:=order.size()-1
	for row in [["first",0,0],["left",40,place-1],["right",80,place+1],["last",120,last]]:
		on.small_button(area(row[1],y+26,36,32),row[0],".to/%d"%row[2],"",may_order() and row[2] in range(last+1) and row[2]!=place)
	on.button(area(170,y+26,116,32),"Default",".reset",false,"As in a new town",may_order() and sim.s.has("haulage"))

func act(words:Array) -> void:
	match words[0]:
		".pick":picked=int(words[1])
		".to":Haulage.move(sim.s,picked,int(words[1]))
		".reset":sim.s.erase("haulage")
