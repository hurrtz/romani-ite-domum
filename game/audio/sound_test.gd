extends SceneTree

const Sound = preload("sound.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	await process_frame
	await process_frame
	var mix := Sound.new()
	root.add_child(mix)
	mix.setup(true)
	assert(mix.song.stream.get_length() > 100)
	assert(mix.surf.stream.loop and mix.song.stream.loop and mix.rain.stream.loop)
	for i in 200:
		mix.mix_frame(0.1,false,false)
	assert(mix.song.volume_db == -15 and mix.rain.volume_db == -80)
	mix.mix_frame(0.1,true,false)
	assert(mix.rain.volume_db > -80 and mix.rain.volume_db < -23)
	for i in 60:
		mix.mix_frame(0.1,true,false)
	assert(mix.rain.volume_db == -23)
	mix.toggle("music")
	assert(mix.song.volume_db == -80 and mix.effects)
	mix.cue("place")
	mix.toggle("effects")
	assert(not mix.sounds.place.playing and mix.surf.volume_db == -80)
	mix.shutdown()
	await create_timer(0.12).timeout
	mix.queue_free()
	await process_frame
	print("PASS original score, rain fade and independent mute controls")
	quit()
