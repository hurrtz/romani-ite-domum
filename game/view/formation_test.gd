extends SceneTree

const Life=preload("life.gd")
const Freight=Life.Freight
const G=Life.G

func _init() -> void:
	var island=preload("../core/voyage.gd").new()
	island.begin(144,"shore")
	var s: Dictionary=island.s
	var bends:=[]
	var cell:=G.at(-5,-1)
	bends.append(cell)
	for d in [1,G.SIDE,-1,G.SIDE,1,1,-G.SIDE,1,G.SIDE,1-G.SIDE,1+G.SIDE,G.SIDE,-1,1-G.SIDE]:
		cell+=d
		bends.append(cell)
	var checked:=0
	var max_step:=0.
	var poses:={}
	for good in ["log","board"]:
		var hands: int=island.Relay.PREVIOUS_HANDS[good]
		s.freight[0]={"good":good}
		for forward in [true,false]:
			var team: Array=[12,9,16].slice(0,hands)
			var lane:={"job":0,"badge":12,"mule":false,"loaded":true,"wait":0,"staff":team,
				"forward":forward,"position":0.0,"velocity":0.0,"line":bends}
			var prev:={}
			var length:=bends.size()-1
			for i in range(length*60+1):
				var u:=i/60.
				lane.position=u if forward else length-u
				var feet: Array=Life.stance(lane,island,1.).feet
				# Measure the road direction independently on both sides
				# of the sampled position, including at the apex of a bend.
				var dir:=G.point(bends,lane.position+.06)-G.point(bends,lane.position-.06)
				if not forward:dir=-dir
				for j in team.size():
					var id:int=team[j]
					if j:assert(dir.dot(feet[j-1]-feet[j])>0,str([i,forward,dir,feet]))
					if prev.has(id):max_step=maxf(max_step,prev[id].distance_to(feet[j]))
					prev[id]=feet[j]
					checked+=1
				var axis:Vector2=feet[0]-feet.back()
				var pose:=Freight.frame(good,axis)
				assert(pose==Freight.frame(good,-axis))
				poses[pose]=true
	assert(poses.size()==64 and max_step<3.6,str([poses.size(),max_step]))
	print("PASS %d ordered feet through bends in both directions. All 32 load angles, %.2f px peak"%[checked,max_step])
	quit()
