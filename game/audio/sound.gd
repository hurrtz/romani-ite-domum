extends Node

const Work = preload("work.gd")
const Dance = preload("dance.gd")
const Narrator = preload("narrator.gd")
const SCORE := [
	["Sunlit Arcades",preload("arcades.mp3"),-0.4],
	["Indigo Tide",preload("indigo.mp3"),1.8],
	["The Long Snow",preload("longsnow.mp3"),0.0],
	["Silk River",preload("silkriver.mp3"),0.4],
	# Placeholder: the Celts hear Aurelia's song until they have their own.
	["Sunlit Arcades",preload("arcades.mp3"),-0.4],
	["Homewaters",preload("homewaters.mp3"),0.0]
]
# One song per community comes first. The title screen plays Homewaters.
const HOMEWATERS := 5
const NIGHT = preload("moonbay.mp3")
const COVE = preload("cove.mp3")
const RAIN = preload("rain.mp3")
const CUES := {
	"discovery":preload("work/discovery.wav"), "touch":preload("touch.wav"), "place":preload("place.wav"), "bell":preload("bell.wav")
}
var music := true
var effects := true
var voices := true
var captions := true
var narrator := Narrator.new()
var work := Work.new()
var dance := Dance.new()
var levels := {"music":80, "effects":80, "voices":80}
var isolated := false
var silent := false
var track := 0
var song: AudioStreamPlayer
var night: AudioStreamPlayer
var surf: AudioStreamPlayer
var rain: AudioStreamPlayer
var sounds := {}
var prefs := ConfigFile.new()
var file := "user://preferences.cfg"

func setup(sandbox: bool, mute_output := false) -> void:
	isolated = sandbox
	silent = mute_output
	if not isolated and FileAccess.file_exists(file) and prefs.load(file) == OK:
		for key in ["music","effects","voices","captions"]:
			var enabled = prefs.get_value("sound",key,true)
			if enabled is bool:
				set(key,enabled)
		for key in levels:
			var number = prefs.get_value("sound",key+"_level",80)
			if number is int:
				levels[key] = clampi(number,10,100)
	work.setup(self)
	add_child(dance)
	add_child(narrator)
	narrator.silent = silent
	narrator.configure(voices,captions,-7.0+gain("voices"))
	song = player(SCORE[track][1])
	song.finished.connect(next_song)
	night = player(NIGHT)
	surf = player(COVE)
	rain = player(RAIN)
	song.stream_paused = not music
	surf.stream_paused = not effects
	rain.stream_paused = not effects
	night.stream_paused = not effects
	for id in CUES:
		sounds[id] = player(CUES[id],false)

func player(stream: AudioStream, autoplay := true) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -70.0
	add_child(p)
	if autoplay and not silent:
		p.play()
	return p

func next_song() -> void:
	select_song((track+1)%SCORE.size())

func select_song(index: int) -> void:
	if index==track and song.playing:
		return
	track = index
	song.stream = SCORE[track][1]
	song.volume_db = -62
	if not silent:
		song.play()
		song.stream_paused = not music

func mix_frame(delta: float, wet: bool, reading: bool, dusk := 0.0) -> void:
	var mix_speed := 20.0 * delta
	narrator.update(delta)
	var fade := -4.0 if reading else 0.0
	if narrator.playing:
		fade -= 4.0
	var music_db := fade + gain("music")
	var duck := dance.mix(delta,music_db)
	var target: float = -15.0 + SCORE[track][2] + music_db - duck
	song.volume_db = move_toward(song.volume_db,target if music else -80.0,60.0 * delta if duck else mix_speed)
	var day_gain := linear_to_db(maxf(.001,1.0-dusk))
	var night_gain := linear_to_db(maxf(.001,dusk))
	var base := (-28.0 if wet else -20.0)+fade+gain("effects")
	surf.volume_db = move_toward(surf.volume_db,base+day_gain if effects else -80.0,mix_speed)
	night.volume_db = move_toward(night.volume_db,base+night_gain if effects else -80.0,mix_speed)
	rain.volume_db = move_toward(rain.volume_db,-23.0+fade+gain("effects") if effects and wet else -80.0,mix_speed)

func cue(id: String) -> void:
	if silent or not effects or not sounds.has(id):
		return
	var p: AudioStreamPlayer = sounds[id]
	p.volume_db = (-18.0 if id == "touch" else -15.0) + gain("effects")
	p.play()

func shutdown() -> void:
	silent = true
	narrator.silent = true
	narrator.clear()
	for p in get_children():
		p.stop()
		p.stream = null

func drain() -> void:
	# Audio runs on wall time. A scene timer can expire before the next
	# buffer if a test or a long simulation step is catching up.
	var until := Time.get_ticks_msec()+180
	for i in 4:
		await get_tree().process_frame
	while Time.get_ticks_msec()<until:
		await get_tree().process_frame

func gain(channel: String) -> float:
	return linear_to_db(levels[channel]/80.0)

func level(channel: String, value: int) -> void:
	if not levels.has(channel):
		return
	levels[channel] = clampi(value,10,100)
	set(channel,true)
	configure()

func toggle(channel: String) -> void:
	if channel not in ["music","effects","voices","captions"]:
		return
	set(channel,not get(channel))
	configure()

func configure() -> void:
	song.stream_paused = not music
	surf.stream_paused = not effects
	rain.stream_paused = not effects
	night.stream_paused = not effects
	if not music:
		dance.stop()
		song.volume_db = -80.0
	if not effects:
		work.stop()
		surf.volume_db = -80.0
		rain.volume_db = -80.0
		night.volume_db = -80.0
		for p in sounds.values():
			p.stop()
	narrator.configure(voices,captions,-7.0+gain("voices"))
	if not isolated:
		for key in ["music","effects","voices","captions"]:
			prefs.set_value("sound",key,get(key))
		for key in levels:
			prefs.set_value("sound",key+"_level",levels[key])
		if prefs.save(file) != OK:
			push_warning("Audio choices will only last for this session.")
