extends Node

const THEME = preload("homewaters.mp3")
const COVE = preload("cove.mp3")
const RAIN = preload("rain.mp3")
const CUES := {
	"touch":preload("touch.wav"), "place":preload("place.wav"), "bell":preload("bell.wav")
}
var music := true
var effects := true
var isolated := false
var silent := false
var song: AudioStreamPlayer
var surf: AudioStreamPlayer
var rain: AudioStreamPlayer
var sounds := {}
var prefs := ConfigFile.new()
var file := "user://preferences.cfg"

func setup(sandbox: bool, mute_output := false) -> void:
	isolated = sandbox
	silent = mute_output
	if not isolated and FileAccess.file_exists(file) and prefs.load(file) == OK:
		music = prefs.get_value("sound","music",true)
		effects = prefs.get_value("sound","effects",true)
	song = player(THEME)
	surf = player(COVE)
	rain = player(RAIN)
	for id in CUES:
		sounds[id] = player(CUES[id],false)

func player(stream: AudioStream, loop := true) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -70.0
	add_child(p)
	if loop and not silent:
		p.play()
	return p

func mix_frame(delta: float, wet: bool, reading: bool) -> void:
	var mix_speed := 20.0 * delta
	var fade := -4.0 if reading else 0.0
	song.volume_db = move_toward(song.volume_db,-15.0 + fade if music else -80.0, mix_speed)
	surf.volume_db = move_toward(surf.volume_db,(-28.0 if wet else -20.0)+fade if effects else -80.0,mix_speed)
	rain.volume_db = move_toward(rain.volume_db,-23.0+fade if effects and wet else -80.0,mix_speed)

func cue(id: String) -> void:
	if silent or not effects or not sounds.has(id):
		return
	var p: AudioStreamPlayer = sounds[id]
	p.volume_db = -18.0 if id == "touch" else -15.0
	p.play()

func shutdown() -> void:
	silent = true
	for p in get_children():
		p.stop()
		p.stream = null

func toggle(channel: String) -> void:
	if channel == "music":
		music = not music
		if not music:
			song.volume_db = -80.0
	else:
		effects = not effects
		if not effects:
			surf.volume_db = -80.0
			rain.volume_db = -80.0
			for p in sounds.values():
				p.stop()
	if not isolated:
		prefs.set_value("sound","music",music)
		prefs.set_value("sound","effects",effects)
		if prefs.save(file) != OK:
			push_warning("Audio choices will only last for this session.")
