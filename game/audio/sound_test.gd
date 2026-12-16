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
	assert(mix.surf.stream.loop and mix.night.stream.loop and mix.rain.stream.loop)
	var length := 0.0
	for i in mix.SCORE.size():
		assert(mix.track==i and not mix.song.stream.loop)
		length += mix.song.stream.get_length()
		mix.song.seek(mix.song.stream.get_length()-.09)
		for frame in 45:
			await process_frame
			if mix.track!=i:
				break
		assert(mix.track==(i+1)%mix.SCORE.size())
	assert(mix.track==0 and length>500)
	mix.select_song(3)
	assert(mix.SCORE[mix.track][0]=="Silk River")
	mix.select_song(4)
	for i in 200:
		mix.mix_frame(0.1,false,false)
	assert(mix.song.volume_db == -15 and mix.rain.volume_db == -80)
	mix.mix_frame(0.1,true,false)
	assert(mix.rain.volume_db > -80 and mix.rain.volume_db < -23)
	for i in 60:
		mix.mix_frame(0.1,true,false)
	assert(mix.rain.volume_db == -23)
	for i in 50:
		mix.mix_frame(.1,false,false,1)
	assert(mix.night.volume_db==-20 and mix.surf.volume_db < -72)
	mix.toggle("music")
	assert(mix.song.volume_db == -80 and mix.effects)
	mix.cue("place")
	mix.toggle("effects")
	assert(not mix.sounds.place.playing and mix.surf.volume_db == -80)
	mix.shutdown()
	await create_timer(0.12).timeout
	mix.queue_free()
	await process_frame
	print("PASS community scores, day and night, rain fade and independent mute controls")
	quit()
