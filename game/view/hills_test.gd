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
		paths.append(preload("surface.gd").segment(game.sim.s,G.pos(site+step),G.pos(site)))
	return paths

func run() -> void:
	start()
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
	var count:=0
	for plot in sim.s.land:
		var pixel:Vector2=game.world.to_global(R.pos(sim.s,plot))
		assert(game.Lens.nearest(sim.s,game.world.to_local(pixel))==plot)
		if sim.s.rise[plot]>20:count+=1
	assert(count>60)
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
	print("PASS paths on surveyed, partially dug, resumed and flat terrain under a real crew, untouched neighbouring vertices")
	await finish()
