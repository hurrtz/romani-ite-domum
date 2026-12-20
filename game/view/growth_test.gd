extends "../tests/play_scene.gd"

const Forestry=preload("forestry.gd")
const Grove=preload("grove.gd")
const Crowns=preload("../art/crowns.gd")
const Frames=preload("frames.gd")
const AGES:=[0,112,207,320]

# A sample of every habitat in spring and under snow, using the same
# renderer and the same maturity clock as a planted tree.
class Orchard extends Node2D:
	var model:={"s":{"tick":0,"regrowth":{1:0}}}
	var season:=0
	var frost:=0.
	var start:=0
	func _draw() -> void:
		draw_rect(Rect2(0,0,1440,900),Color("93a657") if not frost else Color("94adbd"))
		for i in 5:
			for stage in AGES.size():
				model.s.tick=AGES[stage]
				var base:=Vector2(i*284+135,stage*210+204)
				Forestry.standing(self,[base.y,"tree",base,start+i,1.52,1])

func run() -> void:
	var total:=Crowns.HEIGHTS.size()*Grove.MODELS
	assert(total==360 and Crowns.YOUNG.size()==total and Grove.YOUNG.PER_BANK==2*total)
	var state:={"tick":0,"regrowth":{1:0},"stumps":{}}
	for form in Grove.MODELS:
		var obj:=[0,"tree",Vector2.ZERO,form,1.,1]
		var last_height:=0.
		for phase in AGES.size():
			state.tick=AGES[phase]
			var stage:=Forestry.growth(state,1)
			assert(stage==(phase if phase<3 else -1))
			var height:=Forestry.height_scale(state,obj)
			assert(height>last_height)
			last_height=height
			if stage<0:continue
			var index:=stage*Grove.MODELS+form
			var bounds:=Frames.bounds(Grove.YOUNG,index)
			assert(bounds==Frames.bounds(Grove.YOUNG,index+total))
			assert(bounds.size.y>10 and not Crowns.YOUNG[index].is_empty())
			assert(Forestry.screens(state,obj,Rect2(-14,-18,28,18),-4.))
			if stage==0:assert(not Forestry.screens(state,obj,Rect2(-12,-99,24,20),-4.))
	if album and DisplayServer.get_name()!="headless":
		var orchard:=Orchard.new()
		root.add_child(orchard)
		for i in Grove.MODELS/5:
			orchard.start=5*i
			orchard.frost=float(i%2)
			orchard.queue_redraw()
			await frame("ages"+str(i))
		orchard.queue_free()
	print("PASS three young crowns to maturity for all 120 models, masks, roots and snow")
	quit()
