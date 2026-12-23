extends "page.gd"

# How many march, and whether the strong or the weak go first
# (RttR iwAttack).
const Party:=preload("../core/expedition.gd")
const Atlas:=preload("../core/landmarks.gd")
var weak:=false
var number:=0
var force:={}

func begin(words:Array) -> void:
	super(words)
	if gone():return
	force=Party.army(sim,cell)
	number=force.limit

func gone() -> bool:
	return sim.s.landmarks.get(cell,{}).get("resolved",0)>=0 or not sim.s.mission.is_empty()

func title() -> String:
	return "Attack "+Atlas.NAMES[sim.s.landmarks[cell].id]

func size(_on) -> Vector2:
	return Vector2(256,168)

func chosen() -> Array:
	return force.ids.slice(0,number)

func draw(on) -> void:
	force=Party.army(sim,cell,weak)
	number=clampi(number,mini(1,force.limit),force.limit)
	on.small_button(area(30,2,36,36),"minus",".number/-1","",number>1)
	on.centered("%d of %d"%[number,force.limit],area(70,2,116,36),20)
	on.small_button(area(190,2,36,36),"plus",".number/1","",number<force.limit)
	on.button(area(0,50,124,28),"The strong",".weak/0",not weak)
	on.button(area(132,50,124,28),"The weak",".weak/1",weak)
	var place:Dictionary=sim.s.landmarks[cell]
	on.centered("Strength %d against %d"%[Party.strength(sim.s,chosen()),Party.opponent(place,"battle")],area(0,88,256,22),16,on.INK,on.normal)
	on.button(area(58,128,140,36),"Attack",".go",true,"",number>0)

func act(words:Array) -> void:
	match words[0]:
		".number":number=clampi(number+int(words[1]),1,maxi(1,force.limit))
		".weak":weak=words[1]=="1"
		".go":
			var from:int=force.paths.keys()[0]
			var why:=Party.begin(sim,cell,from,"battle",number,chosen())
			if why:
				game.tell(why)
				return
			game.sound.cue("place")
			close()
			game.hud.close("place/%d"%cell)
