extends SceneTree

const Life=preload("life.gd")
const Sim=preload("../core/voyage.gd")
const G=Sim.G

# Follow feet around a bend. A diagonal of the map is longer on the
# ground, even when it runs vertically on screen after a camera turn.
func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var path:=[G.at(-4,1),G.at(-3,1),G.at(-2,0),G.at(-1,0)]
	var hand:={"line":path,"position":0.,"velocity":.1,"badge":0}
	for direction in [-1,1]:
		hand.velocity=.1*direction
		for bearing in 4:
			Life.Lens.turn=bearing
			var prev:=-1
			var changes:=0
			for i in 301:
				hand.position=i*.01 if direction>0 else 3.-i*.01
				var pose:=Life.Haul.stride(sim,hand,1.)
				if prev>=0 and prev!=pose:
					assert(pose==(prev+1)%8)
					changes+=1
				prev=pose
			var distance:=G.HALF.x*sqrt(2.)*(2.+sqrt(2.))
			var span:=distance*8./changes
			assert(span>=36. and span<=40.,str([direction,bearing,span]))
	assert(Sim.Residents.PACE<=1.24 and Sim.Relay.SPEED<=1.37)
	print("PASS road pace and a 38 pixel stride on the ground through both turns in all four bearings")
	quit()
