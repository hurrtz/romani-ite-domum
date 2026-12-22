extends "../tests/play_scene.gd"

const Plan=preload("../tests/fairgrounds.gd")
const Dance=preload("dance.gd")
const Fair=Dance.Fair

func run() -> void:
	start()
	# Exercise the real players through the dummy audio driver as well.
	var sound=game.sound
	sound.silent=false
	sound.narrator.silent=false
	var solo: Dance=sound.dance
	assert(sound.narrator.Library.LINES.has("after_fair"))
	for guest in 4:
		var report: String=Fair.EVENTS[guest].report
		assert(sound.narrator.Library.LINES.has(report) and report in sound.narrator.IMPORTANT)
		var sim=game.Sim.new()
		sim.begin(144,"shore",guest)
		var site:=Plan.pavilion(sim)
		game.replace_game(sim,G.pos(site),2.)
		assert(Fair.request(sim,site,guest)=="")
		Plan.Partner.add(sim,Fair.EVENTS[guest].cost)
		await frame("supplying")
		assert(not solo.playing)
		assert(Plan.Shift.until(sim,func():return sim.s.fair.stage=="open",3500))
		for tick in 78:sim.advance()
		await frame("playing")
		assert(solo.playing and solo.guest==guest)
		for speed in [1,2,3,4,5,6,1]:
			game.set_speed(speed)
			await frame("tempo"+str(speed))
			var tune: AudioStreamMP3=Dance.TUNES[guest][speed]
			var rate: float=speed*game.GAME_SECONDS_PER_SECOND
			assert(absf(tune.get_length()-Fair.SECONDS/(rate*Dance.VERSES))<.08 and not tune.loop)
			assert(solo.stream==tune and solo.playing and solo.pitch_scale==1.)
			var target: float=(sim.s.sites[site].progress+game.accumulator)/rate
			assert(absf(solo.get_playback_position()-target)<.24,str([target,solo.get_playback_position()]))
		sound.narrator.clear()
		for i in 35:sound.mix_frame(.04,false,false)
		assert(sound.song.volume_db < -46 and solo.volume_db > -15)
		# A caption is only text and leaves the tune at its level.
		var level:=solo.volume_db
		sound.narrator.speak("welcome")
		assert(sound.narrator.subtitle)
		sound.mix_frame(.1,false,false)
		assert(is_equal_approx(solo.volume_db,level))
		game.act("effects")
		await frame("justMusic")
		assert(solo.playing)
		game.act("music")
		assert(not solo.playing and sound.song.stream_paused)
		game.act("music")
		game.act("effects")
		await frame("resumed")
		assert(solo.playing)
		game.center+=Vector2(840,0)
		await frame("away")
		assert(not solo.playing)
		game.center=G.pos(site)
		await frame("back")
		assert(solo.playing)
		game.set_speed(0)
		await frame("still")
		assert(not solo.playing)
		var other=game.Sim.new()
		other.restore(bytes_to_var(var_to_bytes(sim.s)))
		game.replace_game(other,game.center,2.)
		await frame("loaded")
		var resumed:float=(other.s.sites[site].progress+game.accumulator)*3.
		assert(solo.playing and absf(solo.get_playback_position()-resumed)<.24,str([resumed,solo.get_playback_position()]))
		game.modal="menu"
		await frame("reading")
		assert(not solo.playing)
		game.modal=""
		await frame("resume")
		assert(solo.playing)
		assert(Plan.Shift.until(other,func():return not other.s.has("fair"),205))
		await frame("done")
		assert(not solo.playing and sound.track==guest)
	print("PASS 24 arrangements and the reprise keep pitch, position, regional tune and speech priority on speed changes, muting, camera travel and reload")
	await finish()
