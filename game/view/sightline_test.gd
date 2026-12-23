extends "../tests/play_scene.gd"

const Shift=preload("../tests/shift.gd")
const Sight=preload("sightline.gd")
const Craft=preload("craft.gd")

func run() -> void:
	start()
	for kind in Craft.YARDS:
		for n in 4:
			for step in G.STEPS:
				var area:=Sight.work_area(kind,n,step)
				var sheet=Craft.YARDS[kind]
				for role in sheet.CAST:
					for pose in range(1,sheet.PER_BANK):
						if kind=="barracks" and role==18 and pose>=sheet.LEAVING:
							assert(sheet.CAST[role][pose]==null)
							continue
						var point:=Craft.station(kind,n,step,role,pose)
						assert(area.grow(1).has_point(point),kind)
	# A flag at the lower left keeps its plot for the goods that lie there.
	for kind in Craft.ASIDE:
		for n in 5:
			var left:float=Sight.work_area(kind,n,G.SIDE).position.x
			assert(left>=-30.,str([kind,n,left]))
	var sim=game.sim
	sim.begin(144,"village",1)
	# No building stands beside another. A legal well two edges down
	# the diagonal stands in front of the kitchen's work area.
	var site:=G.at(4,2)
	var origin:=G.pos(site)
	var next:=G.at(6,4)
	assert(sim.can_build(site,"kitchen")=="")
	sim.put(site,"kitchen",true)
	sim.reindex()
	assert(sim.can_build(next,"well")=="")
	sim.put(next,"well",true)
	sim.reindex()
	var view:=Sight.apron(sim.s,site)
	assert(view.has_area() and not Sight.apron(sim.s,-1).has_area())
	assert(Sight.hides(sim.s,[0,"house",G.pos(next),next],view,origin.y))
	assert(not Sight.hides(sim.s,[0,"workshop",G.pos(next),next],view,origin.y))
	assert(not Sight.hides(sim.s,[0,"house",origin,site],view,origin.y))
	assert(not Sight.hides(sim.s,[0,"house",origin+Vector2(200,40),next],view,origin.y))
	var b: Dictionary=sim.s.sites[site]
	b.stock=sim.needs(b).duplicate()
	Shift.staff(sim,site)
	for i in 66:sim.work(site)
	game.center=origin+Vector2(0,-12)
	var original: Vector2=game.center
	game.hidden_ui=false
	await frame("before")
	var life=game.world.life
	assert(life.yard<0)
	game.world_click(site)
	await frame("selected")
	assert(game.center==original and game.magnification==game.DEFAULT_ZOOM)
	assert(life.yard==site and life.focus<0 and not game.close_up)
	# Plants leave the ground to those who work there, and tall ones keep
	# clear of the view of it. Flowers may stand at the edge.
	var plants:=0
	for obj in life.scenery:
		if obj[1] not in ["shrub","prop"] or obj.size()>5:continue
		plants+=1
		var sheet=life.Understory.PATCHES if obj[1]=="shrub" else life.Pen.NATURE
		var cut:Rect2=life.Pen.Frames.bounds(sheet,obj[3])
		var factor:float=obj[4]/sheet.DENSITY
		var picture:=Rect2(obj[2]+(cut.position-sheet.PIVOT)*factor,cut.size*factor)
		for cell in [site,next]:
			var area:=Sight.apron(sim.s,cell)
			assert(not area.has_point(obj[2]),str([obj,cell]))
			if picture.size.y>=12. and obj[2].y>area.position.y:
				assert(not area.grow(-2).intersects(picture),str([obj,cell]))
	assert(plants>200,str(plants))
	game.hidden_ui=true
	await frame("hidden")
	assert(life.yard<0 and game.hud.has("house/%d"%site))
	game.hidden_ui=false
	game.act("watch/%d"%site)
	await frame("watch")
	assert(life.yard<0 and life.focus==site)
	game.act("watch")
	assert(game.center==original)
	game.hud.close_all()
	await frame("after")
	assert(life.yard<0 and life.focus<0)
	if album and DisplayServer.get_name()!="headless":
		var a:=Image.load_from_file(album.path_join("before.png")).get_data()
		var shown:=Image.load_from_file(album.path_join("selected.png")).get_data()
		var restored:=Image.load_from_file(album.path_join("after.png")).get_data()
		assert(a!=shown and a==restored)
	print("PASS map selection reveals each work area separately from Watch and restores the ordinary view")
	await finish()
