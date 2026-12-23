extends "../tests/play_scene.gd"

const Embers=preload("embers.gd")
const Fire=Embers.Fire

func run() -> void:
	start()
	var town=game.Sim.new()
	town.begin_free(144,"shore")
	var cell:=G.at(-3,0)
	# A fresh blaze in steady rain, with enough time left in the shower
	# to watch the flames go out, the steam rise and the rubble cool.
	for i in 950:town.advance()
	town.put(cell,"lodge",true,true,G.SIDE)
	town.reindex()
	assert(town.retire(cell)=="")
	game.replace_game(town,G.pos(cell)+Vector2(0,-32),3.2)
	game.set_speed(0)
	game.hidden_ui=true
	for i in 12:town.advance()
	var before:=hash(town.s)
	await frame("burning")
	assert(game.world.weather.precipitation==1. and not game.world.weather.snowing)
	assert(before==hash(town.s))
	await restore_shot("burning","restored")
	town=game.sim
	var fire:Dictionary=town.s.burns[cell]
	var last:=Embers.progress(town.s,fire,0.)
	while last<Fire.FLAMES:
		var halfway:=Embers.progress(town.s,fire,.5)
		var next:=Embers.progress(town.s,fire,1.)
		assert(last<halfway and halfway<next)
		assert(Embers.strength(last)>0. and Embers.strength(halfway)<=Embers.strength(last))
		town.advance()
		last=Embers.progress(town.s,fire,0.)
		assert(last==next)
	assert(last==Fire.FLAMES and Embers.strength(last)==0.)
	await frame("steam")
	await restore_shot("steam","steam-restored")
	town=game.sim
	for i in Fire.CLEAR-Fire.FLAMES-1:town.advance()
	assert(town.s.burns.has(cell))
	await frame("rubble")
	town.advance()
	assert(not town.s.has("burns"))
	await frame("cleared")
	print("PASS rain, flame interpolation, pause, reloaded steam and the last tick of rubble")
	await finish()
