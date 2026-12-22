extends SceneTree

const Life=preload("life.gd")
const Sim=preload("../core/voyage.gd")
const G=Sim.G

# Every edge covers one unit of ground, including a change of axis.
func _init() -> void:
	var sim:=Sim.new()
	sim.begin(144,"shore")
	var path:=[G.at(-4,-1),G.at(-3,-1),G.at(-2,0),G.at(-1,0)]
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
			var distance:=G.EDGE*3.
			var span:=distance*8./changes
			assert(span>=36. and span<=40.,str([direction,bearing,span]))
	var rate:=preload("../island.gd").GAME_SECONDS_PER_SECOND
	# Settlers II: a flat edge (64 ground pixels) costs 10 and a carrier
	# covers it in one wall second at normal speed.
	var speed:=G.EDGE*Sim.Relay.SPEED*rate/(10.*sim.STEP)
	assert(absf(speed-G.EDGE)<.01,str(speed))
	for culture in Life.Pen.PEOPLE.size():
		sim.s.culture=culture
		for slot in Life.Pen.PORTERS.size():
			hand.staff=[slot]
			# Short and long fitted costumes alternate. Compare against
			# actual drawing scale, independently of the walk clock.
			var expected:=38.
			if culture in [0,4]:
				var pixels:=48 if slot%2==0 else 52
				expected=pixels*Life.Pen.Frames.scale(null)/2.
			assert(Life.Haul.Way.cycle(culture,Life.Pen.PORTERS[slot])==expected)
			var ground:=G.EDGE*3.
			for direction in [-1,1]:
				hand.velocity=.1*direction
				for bearing in 4:
					Life.Lens.turn=bearing
					var prior:=-1
					var changes:=0
					for i in 501:
						hand.position=3.*(i if direction>0 else 500-i)/500.
						var pose:=Life.Haul.stride(sim,hand,1.)
						if prior>=0 and pose!=prior:
							assert(pose==(prior+1)%8)
							changes+=1
						prior=pose
						assert(pose==Life.Haul.Way.beat(path,hand.position,direction<0,expected))
					assert(changes==roundi(ground*8./expected),str([culture,slot,direction,bearing,changes]))
	# One pace for everybody, carriers and residents alike.
	assert(Sim.Residents.PACE==G.PACE and Sim.Relay.SPEED==G.PACE)
	print("PASS one Settlers II speed and fitted strides on the ground through both turns in all four bearings")
	quit()
