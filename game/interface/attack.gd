extends "page.gd"

# How many march, and whether the strong or the weak go first (RttR
# iwAttack). Against a village, or a garrison or Hall of another town.
const Party:=preload("../core/expedition.gd")
const Atlas:=preload("../core/landmarks.gd")
const Invasion:=preload("../core/invasion.gd")
const WIDTH:=256.
var weak:=false
var number:=0
var force:={}

func begin(words:Array) -> void:
	super(words)
	if gone():return
	number=muster().size()

func enemy():
	return Invasion.target(sim.rivals,cell)

func gone() -> bool:
	if sim.s.has("lost"):return true
	if enemy():return not sim.sees(cell) or not Invasion.valid_target(enemy(),cell)
	return sim.s.landmarks.get(cell,{}).get("resolved",0)>=0 or not sim.s.mission.is_empty()

func title() -> String:
	return Invasion.name_of(enemy().s) if enemy() else "Attack "+Atlas.NAMES[sim.s.landmarks[cell].id]

# Whoever may go, in the order in which they are taken.
func muster() -> Array:
	if not enemy():
		force=Party.army(sim,cell,weak)
		return force.ids.slice(0,force.limit)
	force=Invasion.pool(sim,enemy(),cell)
	var ids:Array=force.ids.duplicate()
	if weak:ids.reverse()
	return ids

# Those chosen to go, or the first in line, from the last muster.
func going() -> Array:
	var ids:Array=force.get("ids",[]).duplicate()
	if weak and enemy():ids.reverse()
	return ids.slice(0,maxi(1,number))

func odds(crew:Array) -> float:
	return Invasion.chance(sim,crew,enemy(),cell,helpers(crew.size())) if enemy() else Party.chance(sim.s,crew,cell)

# A line about cold or heat and one about the ground, as far as they matter.
func reasons(crew:Array) -> Array:
	if not crew:return []
	return Invasion.reasons(sim,crew,enemy(),cell,helpers(crew.size())) if enemy() else Party.reasons(sim.s,crew,cell)

# Who would come to help from the garrisons we can see.
func helpers(attackers:int) -> Array:
	var ready:=Invasion.willing(enemy(),cell,attackers)
	var ids:=[]
	for post in ready:
		if sim.sees(post):ids.append_array(ready[post])
	return ids

func size(on) -> Vector2:
	var high:=172.+(90. if enemy() else 0.)+20.*reasons(going()).size()
	return Vector2(WIDTH,high if force.get("ids") else high-120.+on.height_of(trouble(),WIDTH,16))

func trouble() -> String:
	return force.get("reason","") if force.get("reason","") else "Nobody can be spared. Staff a nearby garrison or raise the attacking share in Military."

func draw(on) -> void:
	var ids:=muster()
	number=clampi(number,mini(1,ids.size()),ids.size())
	var y:=0.
	if enemy():
		var b:Dictionary=enemy().s.sites[cell]
		var inside:=Watch.present(enemy().s,cell).size()
		var near:=helpers(number).size()
		on.field(area(0,0,WIDTH,82))
		on.thumb(b.kind,b.get("origin",enemy().s.culture),at(60,42))
		on.write("Founding Hall" if cell==sim.G.home(enemy().s) else "Hall" if b.kind=="hall" else Book.NAMES[b.kind],at(122,0).x,at(0,36).y,16,on.INK,on.heavy)
		on.write("%d inside"%inside if inside else "Nobody inside",at(122,0).x,at(0,56).y,15,on.DIM)
		if near:on.write("%d would help"%near,at(122,0).x,at(0,74).y,15,on.DIM)
		y=90.
	if not ids:
		on.lines(trouble(),at(0,0).x,at(0,y+14).y,WIDTH,16,on.INK,0.,on.C)
		return
	on.small_button(area(30,y+2,36,36),"minus",".number/-1","",number>1)
	on.centered("%d of %d"%[number,ids.size()],area(70,y+2,116,36),20)
	on.small_button(area(190,y+2,36,36),"plus",".number/1","",number<ids.size())
	on.button(area(0,y+50,124,28),"The strong",".weak/0",not weak)
	on.button(area(132,y+50,124,28),"The weak",".weak/1",weak)
	on.centered(verdict(odds(ids.slice(0,number))),area(0,y+90,WIDTH,22),16,on.INK,on.normal)
	for words in reasons(going()):
		on.centered(words,area(0,y+110,WIDTH,20),14,on.DIM,on.normal)
		y+=20
	on.button(area(58,y+130,140,36),"Attack",".go",true,"",number>0)

# Fights are even blow by blow, so the odds can be told beforehand.
static func verdict(chance:float) -> String:
	var tenths:=roundi(chance*10.)
	if tenths<=0:return "They would hardly win."
	if tenths>=10:return "They will almost surely win."
	return "They win %s in 10."%("once" if tenths==1 else "%d times"%tenths)

func act(words:Array) -> void:
	match words[0]:
		".number":number=clampi(number+int(words[1]),1,maxi(1,muster().size()))
		".weak":weak=words[1]=="1"
		".go":
			var crew:=muster().slice(0,number)
			var why:String
			if enemy():why=Invasion.send(sim,enemy(),cell,number,weak)
			else:why=Party.begin(sim,cell,force.paths.keys()[0],"battle",number,crew)
			if why:
				game.tell(why)
				return
			game.sound.cue("place")
			close()
			game.hud.close("place/%d"%cell)
