extends "page.gd"

# The goals of the settlement, the treasures it holds, the great ship at the
# end of the road and what the player has brought along.
const Atlas:=preload("../core/landmarks.gd")
const Artifacts:=preload("../core/artifacts.gd")
const WIDTH:=400.

func title() -> String:
	return "Charter"

func size(_on) -> Vector2:
	return Vector2(WIDTH,sim.MILESTONES.size()*46+76+58+(60 if sim.s.has("artifacts") else 0)+(48 if sim.s.has("campaign") else 0))

func draw(on) -> void:
	for i in sim.MILESTONES.size():
		var step:Dictionary=sim.MILESTONES[i]
		var row:=area(0,i*46,WIDTH,44)
		var done:bool=i<sim.s.chapter
		on.field(row)
		if i==sim.s.chapter:on.draw_rect(Rect2(row.position,Vector2(4,row.size.y)),on.RED)
		on.register(row,"block",step.hint)
		var box_of:=Rect2(row.position+Vector2(8,2),Vector2(48,40))
		Pen.miniature(on,step.target,sim.s.culture,box_of,.36)
		on.write(step.title,row.position.x+68,row.position.y+28,17,on.DIM if done else on.INK,on.heavy)
		on.write("Done" if done else "%d / %d"%[mini(step.goal,sim.progress(i)),step.goal],row.position.x,row.position.y+28,16,on.GOOD if done else on.INK,on.heavy,on.R,WIDTH-12)
	var y:float=sim.MILESTONES.size()*46.+6
	crossing(on,area(0,y,WIDTH,60))
	y+=70
	var i:=0
	for n in sim.s.landmarks:
		var e:Dictionary=sim.s.landmarks[n]
		var ours:bool=sim.relics.has(e.id)
		var spot:=area(i*57.,y,54,54)
		var known:bool=ours or e.found>=0
		var hot:bool=on.register(spot,"open/place/%d"%n if e.found>=0 else "block",Atlas.RELICS[e.id]+"\n"+Atlas.description(e.id) if known else "Not found yet")
		on.field(spot,false,hot and e.found>=0)
		if known:Pen.relic(on,e.id,spot.get_center(),50.,Color.WHITE if ours else Color(1,1,1,.32))
		else:on.centered("?",spot,24,on.LOW)
		i+=1
	if sim.s.has("artifacts"):
		y+=62
		on.write("From the treasury",at(2,0).x,at(0,y+31).y,16,on.DIM,on.heavy)
		for j in sim.s.artifacts.size():
			var id:int=sim.s.artifacts[j]
			var spot:=area(228+j*57.,y,54,54)
			on.field(spot,false,on.register(spot,"open/artifact/%d"%id,Artifacts.NAMES[id]+"\n"+Artifacts.DEEDS[id]))
			Pen.artifact(on,id,spot.get_center(),50.)
	if sim.s.has("campaign"):on.button(area(130,box.size.y-34,140,32),"The letter","open/letter")

# Once the light burns the shipyard may build the Skylark.
func crossing(on,row:Rect2) -> void:
	on.field(row)
	var yard:int=sim.of_kind("yard")
	var sailed:bool=sim.s.has("launch_tick")
	var stage:int=Book.STAGES.size() if sailed else sim.s.sites[yard].get("stage",0) if yard>=0 and sim.s.ribbon else 0
	on.mark("ship",row.position+Vector2(34,30))
	on.write("The Skylark",row.position.x+68,row.position.y+25,17,on.INK,on.heavy)
	var words:="Light the headland first."
	if sailed:words="She has set sail."
	elif sim.s.ribbon:words=Book.STAGES[stage].name+": "+Book.label(Book.STAGES[stage].needs) if yard>=0 else "Build a shipyard on a far coast."
	on.write(words,row.position.x+68,row.position.y+46,15,on.DIM)
	on.write("%d / %d"%[stage,Book.STAGES.size()],row.position.x,row.position.y+25,16,on.GOOD if sailed else on.INK,on.heavy,on.R,WIDTH-12)
