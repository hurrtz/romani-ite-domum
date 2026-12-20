extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Work=preload("workshop.gd")
const Workers=preload("workers.gd")
const Places=Work.Craft
const Book=Work.Book
const Trades=Places.Trades

# New jobs must have a scene for every seat and a visible assignment
# while the rest of the crew is still on the way.
func catalogue() -> void:
	var seats:=0
	for kind in Book.NAMES:
		var jobs:=Trades.workshop(kind).duplicate()
		if kind=="barracks":jobs.append(Trades.TRAINEE)
		if jobs.is_empty():
			assert(kind in Book.HOMES or kind in Book.CIVIC or kind in Book.GARRISONS or kind in ["hall","light"],kind)
			continue
		var field:bool=kind in ["farm","fold","lodge","forester","hunter","quarry","pier"]
		assert(Work.illustrated(kind) or field,kind)
		for i in jobs.size():
			var role:=Places.job(kind,i)
			assert(role>=0,str([kind,jobs[i]]))
			if kind in Places.YARDS:
				var sheet=Places.YARDS[kind]
				assert(role in sheet.CAST and sheet.PER_BANK>8,kind)
				assert(sheet.CAST[role].any(func(p):return p!=null),kind)
			else:
				assert(field or kind in Places.HARVEST or kind in Places.Berths.JOBS or kind in ["store","lookout"],kind)
			seats+=1
	print("%d buildings and %d working positions"%[Book.NAMES.size(),seats])

func run() -> void:
	catalogue()
	for kit in Trades.Equipment.LABELS:
		var kind:=Trades.Equipment.shop(kit)
		var order:={"kind":kind,"making":kit,"stock":{}}
		var good:=Trades.Equipment.cargo(kit)
		assert(Work.finished(order,.5).is_empty())
		assert(Work.finished(order,.98)==[good])
		order.erase("making")
		order.stock[good]=1
		assert(Work.finished(order,0.)==[good])
		order.stock[good]=0
		assert(Work.finished(order,0.).is_empty())
		assert(Work.finished(order,.98).is_empty())
	start()
	for kind in Book.HOMES:
		var town=game.Sim.new()
		town.begin(144,"village",0)
		var cell:=G.at(-2,2)
		town.put(cell,kind,true)
		town.reindex()
		var home:Dictionary=town.s.sites[cell]
		var doors=Work.Porches.Doors
		assert(doors.leisure(town,cell,home,0)<0)
		game.replace_game(town,G.pos(cell)-Vector2(0,20),2.6)
		game.set_speed(0)
		game.hidden_ui=true
		town.s.tick+=19
		assert(doors.visit(town,cell,0,doors.place(0,kind))==1.)
		town.s.tick+=26
		assert(doors.leisure(town,cell,home,0)==3. and town.dish(home,0)=="")
		await frame(kind+"-leisure")
		assert(town.s.eaten==0)
		home.stock.bread=1
		town.work(cell)
		assert(doors.leisure(town,cell,home,0)<0 and town.s.eaten==1)
		town.s.tick+=town.SUPPER+50
		for id in home.family:town.s.people[id].phase="out"
		assert(doors.leisure(town,cell,home,0)<0)
	for kind in ["lookout","store","claypit","barracks","smith","toolwright"]:
		for n in 4:
			var town=game.Sim.new()
			town.begin(144,"village",n)
			var cell:=G.at(-2,2)
			town.put(cell,kind,true)
			town.reindex()
			if kind=="store":assert(town.provision(cell,"board")=="")
			var b:Dictionary=town.s.sites[cell]
			if kind=="barracks":
				assert(town.Assignments.offer(town,town.Hiring.new(town.s),cell,b))
				for tick in 900:
					if b.present==1:break
					Shift.step(town)
				assert(b.present==1)
			else:Shift.staff(town,cell)
			game.replace_game(town,G.pos(cell)-Vector2(0,51),2.85)
			game.set_speed(0)
			game.hidden_ui=true
			var label:String=kind+str(n)
			await frame(label)
			if DisplayServer.get_name()!="headless":
				var feet:Dictionary=game.world.life.staff.feet
				for i in b.crew.size():
					assert(Vector3i(cell,Places.job(kind,i),Workers.SHOP) in feet,str([kind,i,feet]))
			for i in 24:Shift.step(town)
			await frame(label+"-later")
			if kind in ["smith","toolwright"]:
				var kit:="axe" if kind=="smith" else "rod"
				if b.has("making"):
					while b.progress>0:town.work(cell)
				b.stock.clear()
				town.s.tool_orders=[kit]
				b.stock=town.needs(b).duplicate()
				for tick in 180:
					if b.progress>town.work_seconds(b)*.97:break
					town.work(cell)
				assert(b.making==kit)
				await frame(label+"-made")
			town.Assignments.release(town,b)
			await frame(label+"-empty")
			if DisplayServer.get_name()!="headless":
				for actor in game.world.life.staff.feet:assert(actor.x!=cell or actor.z!=Workers.SHOP,str([actor,kind]))
	print("PASS occupied scenes, partial teams, empty stores and off-duty workers")
	await finish()
