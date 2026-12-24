extends "page.gd"

# Who gets how much of a scarce good (RttR iwDistribution).
const Shares:=preload("../core/shares.gd")
static var row:="food"

func title() -> String:
	return "Goods"

func takers() -> Array:
	return Shares.trades(row).filter(func(kind):return not sim.Climate.idle(sim.s,kind))

func size(_on) -> Vector2:
	return Vector2(320,50+takers().size()*42+38)

func draw(on) -> void:
	var names:=Shares.WEIGHTS.keys()
	for i in names.size():
		on.good_token(at(i*46,0),"bread" if names[i]=="food" else names[i],".row/"+names[i],"Food" if names[i]=="food" else Book.GOODS[names[i]],row==names[i])
	var kinds:=takers()
	for i in kinds.size():
		var y:=50.+i*42
		on.write("Building sites" if kinds[i]==Shares.SITE else Book.NAMES[kinds[i]],at(0,0).x,at(0,y+14).y,15,on.INK,on.heavy)
		on.slider(area(0,y+18,320,18),Shares.setting(sim.s,row,kinds[i]),Shares.MOST,".set/"+kinds[i],"",may_order())
	on.button(area(100,box.size.y-30,120,28),"Default",".reset",false,"As in a new town",may_order() and sim.s.has("portions"))

func act(words:Array) -> void:
	match words[0]:
		".row":row=words[1]
		".set":Shares.change(sim.s,row,words[1],int(words[2]))
		".reset":
			sim.s.erase("portions")
			sim.s.erase("shares")
