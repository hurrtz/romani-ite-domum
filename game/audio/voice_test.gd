extends SceneTree

const Sound = preload("sound.gd")
const Book = preload("../core/catalog.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	await process_frame
	await process_frame
	var sound := Sound.new()
	var path := OS.get_cache_dir().path_join("alderwake-mix-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()])
	sound.file = path
	root.add_child(sound)
	sound.setup(false)
	var voice = sound.narrator
	assert(voice.speak("welcome"))
	assert(voice.playing and voice.speaker=="Steward")
	assert(not voice.speak("done"))
	assert(voice.speak("victory") and voice.pending=="victory")
	assert(voice.speak("united") and voice.pending=="united")
	sound.toggle("voices")
	assert(not voice.playing and voice.captions)
	voice.update(5)
	assert(voice.event=="united" and not voice.playing and voice.subtitle.contains("four shores"))
	voice.update(6)
	assert(not voice.speak("united"))
	assert(voice.speak("saw"))
	assert(voice.subtitle=="One log in, two planks out.")
	voice.update(12.5)
	assert(voice.speak("saw"))
	sound.toggle("captions")
	assert(voice.event.is_empty() and not voice.speak("preview"))
	sound.level("voices",50)
	assert(voice.voice_ok and voice.speak("preview"))
	assert(voice.volume_db < -7.0)
	sound.level("music",30)
	sound.toggle("effects")
	sound.shutdown()
	var next := Sound.new()
	next.file = path
	root.add_child(next)
	next.setup(false)
	assert(next.music and not next.effects and next.voices and not next.captions)
	assert(next.levels.music==30 and next.levels.voices==50)
	assert(next.narrator.speak("resume"))
	next.toggle("voices")
	next.toggle("captions")
	for port in preload("../core/lanterns.gd").PORTS.size():
		var speaker: String = ["Livia","Edda","Binta","Mei","Pilot"][port]
		for prefix in ["story","landfall"]:
			next.narrator.clear()
			assert(next.narrator.speak(prefix+str(port)))
			assert(next.narrator.speaker==speaker and next.narrator.subtitle)
	for kind in Book.NAMES:
		var b := {"kind":kind,"progress":1.0,"ready":true,"paused":false,"closing":false}
		next.narrator.clear()
		assert(next.narrator.visit(b),kind)
		next.narrator.clear()
		b.paused = true
		assert(not next.narrator.visit(b))
	assert(DirAccess.remove_absolute(path)==OK)
	next.shutdown()
	await create_timer(0.13).timeout
	sound.queue_free()
	next.queue_free()
	await process_frame
	print("PASS voice priorities, no overlap, captions, cooldown, every workplace and preference restore")
	quit()
