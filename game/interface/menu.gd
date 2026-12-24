extends "page.gd"

# The main menu of Settlers II: every overview and every setting of the
# town behind one picture each.
const TILE:=Vector2(92,82)
const ENTRIES:=[
	["scales","shares","Goods"],["cart","haulage","Transport"],["tools","tools","Tools"],
	["helmet","army","Military"],["ship","fleet","Ships"],["stock","stock","Inventory"],
	["chart","figures","Statistics"],["goods","made","Production"],["hourglass","output","Productivity"],
	["houses","houses","Buildings"],["charter","charter","Charter"],["tablet","research","Research"],
]
const BAR:=34.

func title() -> String:
	return "Main menu"

func size(_on) -> Vector2:
	return Vector2(3*TILE.x-4,4*TILE.y+BAR)

func draw(on) -> void:
	for i in ENTRIES.size():
		var spot:=area(i%3*TILE.x,floori(i/3.)*TILE.y,TILE.x-4,TILE.y-4)
		var open:bool=ENTRIES[i][1]!="research" or sim.Research.on(sim.s)
		var hot:bool=on.register(spot,".open/"+ENTRIES[i][1] if open else "block","" if open else "Nobody studies on this island") and open
		on.raised(spot,false,hot)
		on.mark(ENTRIES[i][0],spot.position+Vector2(44,29),false,Color.WHITE if open else Color(1,1,1,.32))
		on.centered(ENTRIES[i][2],Rect2(spot.position+Vector2(0,56),Vector2(88,18)),14)
	on.button(area(0,4*TILE.y,3*TILE.x-4,BAR),"Options",".open/options")

# As in Settlers II the menu makes way for what was chosen.
func act(words:Array) -> void:
	if words[0]==".open":
		close()
		game.hud.open(words[1])
