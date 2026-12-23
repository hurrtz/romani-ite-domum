extends "../tests/play_scene.gd"

const Pen=preload("brush.gd")
const Door=preload("doors.gd")

func run() -> void:
	start()
	for i in 4:
		var town=game.Sim.new()
		town.begin(144,"village",i)
		var hall:Dictionary=town.s.sites[G.HOME]
		var side:int=hall.facing
		side=G.side(side,0)
		var bounds:=Pen.silhouette("hall",i,side)
		var sill:=Door.entry(town.s,G.HOME)
		var flag:=G.pos(town.front(G.HOME))
		print(i,"  ",bounds,"  ",sill,"  ",flag)
		assert(bounds.size.x>=150. and bounds.size.y>=160. and bounds.has_point(sill))
		# As in Settlers II the door is above the middle of the plot. The
		# steps lead down to the flag, which stands on open ground.
		assert(sill.x*flag.x>0 and flag.y-sill.y>32. and not Pen.hall_at(i,side,flag))
		assert(town.s.sites.has(G.HOME) and hall.stock)
		game.replace_game(town,game.HOME_CAMERA,game.DEFAULT_ZOOM)
		game.set_speed(0)
		game.hidden_ui=false
		await frame("town"+str(i))
		var tower:Vector2=Pen.Measurements.BELLS[i]*Pen.direction(i,"hall",side)
		assert(Pen.hall_at(i,side,tower))
		if DisplayServer.get_name()!="headless":
			assert(game.pick(game.world.to_global(tower))==G.HOME,str(tower))
			assert(game.pick(game.world.to_global(Vector2(0,-37)))==G.HOME)
			assert(game.pick(game.screen(flag,Vector2(-13,-20)))==town.front(G.HOME))
			var sky:=bounds.position+Vector2(3,3)
			assert(not Pen.hall_at(i,side,sky))
			click(game.world.to_global(tower))
			assert(game.hud.has("house/%d"%G.HOME))
			game.hud.close_all()
			game.drop_tools()
		game.center=Vector2(0,-54)
		game.magnification=3.2
		game.hidden_ui=true
		await frame("hub"+str(i))
		var door:=Door.place(i,"hall")
		var opened:=false
		for j in 1150:
			town.advance()
			if j<120 and not opened and j%2==0:
				await process_frame
				await process_frame
				if game.world.life.arrivals.get(Vector2i(G.HOME,door.z),0.)>=.93:
					await frame("open"+str(i))
					opened=true
		if DisplayServer.get_name()!="headless":assert(opened)
		await frame("night"+str(i))
		await restore_shot("night"+str(i),"night-copy"+str(i))
		town=game.sim
		while town.s.tick<9600:town.advance()
		await frame("snow"+str(i))
	print("PASS four civic landmarks, single entrance, stocks, lamps and saved night")
	await finish()
