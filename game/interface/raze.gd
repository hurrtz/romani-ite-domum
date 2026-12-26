extends "page.gd"

# Settlers II asks once before a building goes up in flames.

func title() -> String:
	return "Destroy"

func begin(words:Array) -> void:
	super(words)

# The building at this place, or the one that stands by this flag.
func subject() -> int:
	if sim.s.sites.has(cell):return cell
	var doors:Array=sim.Roadworks.doors(sim.s,cell)
	return doors[0] if doors else -1

func gone() -> bool:
	var site:=subject()
	return site<0 or sim.s.sites[site].closing

func size(_on) -> Vector2:
	return Vector2(224,150)

func draw(on) -> void:
	var b:Dictionary=sim.s.sites[subject()]
	on.thumb(b.kind,b.get("origin",sim.s.culture),at(112,28))
	on.centered(Book.NAMES[b.kind],area(0,58,224,22),17)
	var bare:bool=not b.ready and sim.Blueprint.grading(b)
	on.lines("Its goods go back to a store." if bare else "Everything inside will burn.",at(0,0).x,at(0,96).y,224,15,on.DIM,0.,on.C)
	on.button(area(0,118,108,30),"Destroy","raze_now/%d"%cell,true)
	on.button(area(116,118,108,30),"Keep","close/"+key)
