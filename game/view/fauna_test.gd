extends "../tests/play_scene.gd"

const Fauna = preload("fauna.gd")

func run() -> void:
	start()
	game.hidden_ui=true
	assert(Fauna.GAME.get_size()==Fauna.SIZE*Vector2(32,48))
	for turn in 4:
		Fauna.Lens.turn=turn
		for d in G.STEPS:
			var a:={"home":G.HOME,"from":G.HOME,"cell":G.HOME+d,"left":0,"arrived":18,"kind":0}
			var last_foot:=Vector2.ZERO
			for i in 11:
				var shot:=Fauna.motion(a,18.*i/(16.*Fauna.ROUNDS))
				assert(shot.frame==i)
				var axis:=G.pos(G.HOME+d,turn)/64.
				if axis.x:assert(shot.flip==(axis.x<0))
				# It shows the side it goes by: across, down, up or slanting.
				assert(shot.way==Fauna.Face.of(axis))
				assert(Fauna.row(1,shot)==[6,6,13,13,16,16,19,22][shot.way])
				var foot:Vector2=shot.pos+axis*(5-i)*4./Fauna.ROUNDS
				if i:assert(foot.is_equal_approx(last_foot))
				last_foot=foot
	Fauna.Lens.turn=0
	assert(preload("husbandry.gd").ANIMALS.get_size()==Vector2(128*8,128*20))
	game.magnification=3.2
	var s: Dictionary=game.sim.s
	var album_keys:={}
	var last:={}
	var herd:int=s.wildlife.size()
	for t in 560:
		# Animals die at roads and come out of dens: renumbered herds
		# start their trails afresh.
		if s.wildlife.size()!=herd:
			last.clear()
			herd=s.wildlife.size()
		for i in s.wildlife.size():
			var a:Dictionary=s.wildlife[i]
			for f in [0,.5]:
				var shot:=Fauna.motion(a,t+f)
				assert(shot.frame>=0 and shot.frame<16)
				if last.has(i):
					# Settlers II pace: an edge in 20 GF, three ticks.
					assert(shot.pos.distance_to(last[i])<=G.EDGE/Fauna.Herd.STRIDE*.5+.1)
				last[i]=shot.pos
				if i>=3 or f>0:continue
				var name:="%d-%d"%[i,shot.pose]
				# A step takes three ticks now, so walking is pictured at any frame.
				if not album_keys.has(name) and (shot.frame in [6,7,8,9] or shot.pose==Fauna.Gait.WALK):
					game.center=shot.pos-Vector2(0,21)
					await frame(name)
					album_keys[name]=true
		game.sim.advance()
	# Each of the first three animals walks and grazes; standing animals
	# look up in turn.
	for i in 3:
		assert(album_keys.has("%d-%d"%[i,Fauna.Gait.WALK]) and album_keys.has("%d-%d"%[i,Fauna.Gait.GRAZE]),str(album_keys))
	assert(album_keys.size()>=7,str(album_keys))
	game.magnification=1.5
	game.center=Vector2.ZERO
	await frame("grove")
	await restore_shot("grove","resume")
	print("PASS standing, grazing, crossing continuity and identical wildlife after a reload")
	await finish()
