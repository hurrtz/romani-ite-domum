extends "../tests/play_scene.gd"

const R=preload("../core/relief.gd")
const Shift=preload("../tests/shift.gd")

func surface(site:int) -> Array[float]:
	var mesh=game.world.ground
	var center:Vector2i=Vector2i(G.offset(site))*3+Vector2i.ONE*mesh.water
	var levels:Array[float]=[]
	for k in 9:
		var offset:=Vector2i(k%3-1,floori(k/3.)-1)
		var vertex:Color=mesh.samples.get_pixelv(center+offset)
		var height:=R.vertex(game.sim.s,site,k)
		assert(is_equal_approx(vertex.r,height))
		levels.append(vertex.r)
	return levels

func approaches(site:int) -> Array:
	var paths:=[]
	for step in G.STEPS:
		var leg:PackedVector2Array=game.plans.freight_line(game.sim,site+step,site)
		var fresh:=preload("surface.gd").segment(game.sim.s,G.pos(site+step),G.pos(site))
		assert(leg==fresh)
		paths.append(leg)
	return paths

func deliveries() -> void:
	var freight:={
		1:{"path":[1,2,3,4],"cursor":1,"good":"log"},
		2:{"path":[4,3,2],"cursor":0,"good":"water"},
		3:{"path":[4,5],"cursor":0,"good":""},
		4:{"path":[6,7],"cursor":1,"good":"fish"}
	}
	var near:=Vector2i(2,3)
	var far:=Vector2i(3,4)
	assert(game.plans.delivery_counts(freight)=={near:2,far:2})
	freight[1].cursor+=1
	assert(game.plans.delivery_counts(freight)=={near:1,far:2})
	freight.erase(2)
	assert(game.plans.delivery_counts(freight)=={far:1})
	freight[1].cursor+=1
	assert(game.plans.delivery_counts(freight).is_empty())
	var ink:=Color("fff0a790")
	var paper:=Color("283d32")
	var repeated:=paper
	for n in range(1,90):
		repeated=repeated.blend(ink)
		assert(paper.blend(game.plans.delivery_color(n)).is_equal_approx(repeated))

func run() -> void:
	start()
	deliveries()
	var sim=game.Sim.new()
	sim.begin(144,"shore")
	sim.s.sites[G.HOME].stock.merge({"stone":10,"board":10},true)
	# Settlers II levels only medium and larger sites: the nearest sawmill
	# plot on a slope (meadows are gentle).
	var site:=-1
	for plot in G.near(G.HOME,8.):
		if sim.can_build(plot,"saw")!="":continue
		var levels:=range(9).map(func(k):return R.vertex(sim.s,plot,k))
		if levels.max()-levels.min()>3.:
			site=plot
			break
	assert(site>=0 and sim.build(site,"saw")=="")
	game.replace_game(sim,G.pos(site)+Vector2(0,-12),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	await frame("survey")
	game.tool="build"
	var count:=0
	for plot in sim.s.land:
		var pixel:Vector2=game.world.to_global(R.pos(sim.s,plot))
		assert(game.pick(pixel)==plot)
		if sim.s.rise[plot]>20:count+=1
	assert(count>60)
	game.tool=""
	var hill:=G.pos(G.at(-3,-6))
	var cursor:Vector2=game.screen(hill)
	game.zoom_at(.65,cursor)
	await frame("zoom")
	assert(cursor.distance_to(game.screen(hill))<1.6)
	game.pan(Vector2(15,-24))
	await frame("pan")
	assert(game.screen(hill).distance_to(cursor-Vector2(15,-24)*game.magnification)<2.5)
	game.center=G.pos(site)+Vector2(0,-12)
	game.magnification=3.2
	var virgin:=surface(site)
	var original_legs:=approaches(site)
	assert(approaches(site)==original_legs)
	var neighbour:=surface(site+3)
	var before:int=game.world.ground.version
	assert(virgin.max()-virgin.min()>3.)
	# The leveller changes the first of the five points a few seconds in.
	assert(Shift.until(sim,func():return not sim.s.get("levelled",{}).is_empty()))
	await frame("first")
	assert(game.world.ground.version>before and surface(site)!=virgin)
	assert(Shift.until(sim,func():return sim.s.sites[site].progress>=.6*sim.Blueprint.grade("saw")))
	await frame("half")
	var middle:=surface(site)
	var graded_legs:=approaches(site)
	assert(graded_legs!=original_legs)
	assert(middle!=virgin and surface(site+3)==neighbour)
	await restore_shot("half","restored")
	sim=game.sim
	assert(surface(site)==middle and approaches(site)==graded_legs)
	assert(Shift.until(sim,func():return sim.s.sites[site].progress>=sim.Blueprint.grade("saw")))
	await frame("terrace")
	var flat:=surface(site)
	assert(flat.max()==flat.min() and surface(site+3)==neighbour)
	assert(approaches(site)!=graded_legs)
	assert(Shift.until(sim,func():return sim.s.sites[site].ready))
	await frame("saw")
	assert(surface(site)==flat and surface(site+3)==neighbour)
	print("PASS freight paths on surveyed, partially dug, resumed and flat terrain under a real crew, untouched neighbouring vertices")
	await finish()
