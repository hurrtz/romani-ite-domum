extends AudioStreamPlayer

const Lens=preload("../view/lens.gd")

const Fair=preload("../core/fair.gd")
const G=Fair.G
const VERSES:=1.5
const TUNES:=[
	{1:preload("dances/guild1.mp3"),2:preload("dances/guild2.mp3"),3:preload("dances/guild3.mp3"),4:preload("dances/guild4.mp3"),5:preload("dances/guild5.mp3"),6:preload("dances/guild6.mp3")},
	{1:preload("dances/dyers1.mp3"),2:preload("dances/dyers2.mp3"),3:preload("dances/dyers3.mp3"),4:preload("dances/dyers4.mp3"),5:preload("dances/dyers5.mp3"),6:preload("dances/dyers6.mp3")},
	{1:preload("dances/pilots1.mp3"),2:preload("dances/pilots2.mp3"),3:preload("dances/pilots3.mp3"),4:preload("dances/pilots4.mp3"),5:preload("dances/pilots5.mp3"),6:preload("dances/pilots6.mp3")},
	{1:preload("dances/lanterns1.mp3"),2:preload("dances/lanterns2.mp3"),3:preload("dances/lanterns3.mp3"),4:preload("dances/lanterns4.mp3"),5:preload("dances/lanterns5.mp3"),6:preload("dances/lanterns6.mp3")},
	# The Celtic dances use the Guild Fair's tunes until their own are written.
	{1:preload("dances/guild1.mp3"),2:preload("dances/guild2.mp3"),3:preload("dances/guild3.mp3"),4:preload("dances/guild4.mp3"),5:preload("dances/guild5.mp3"),6:preload("dances/guild6.mp3")}
]
const TRIM:=[0.0,0.0,.4,1.3,0.0]
var guest:=0
var distance:=0.0

# The animation clock holds the note position, even on a restored island.
# Swap arrangements on speed changes. Never transpose the instrument.
func listen(town, speed: int, step_rate: float, between: float, center: Vector2, zoom: float, screen: Vector2) -> void:
	var f: Dictionary=town.s.get("fair",{})
	if f.get("stage")!="open" or not TUNES[f.guest].has(speed):
		stop()
		return
	var b: Dictionary=town.s.sites[f.site]
	var offset: Vector2=(Lens.pos(f.site)-center)*zoom
	var edge:=maxf(absf(offset.x)/screen.x,absf(offset.y)/screen.y)
	if edge>.56 or b.paused or b.closing or not town.Assignments.ready(b) or not town.connected(f.site):
		stop()
		return
	distance=smoothstep(.22,.56,edge)
	guest=f.guest
	var tune: AudioStreamMP3=TUNES[guest][speed]
	var elapsed:float=b.progress+between
	var verse:=float(Fair.SECONDS)/VERSES
	var time:=(elapsed if elapsed<verse else elapsed-verse*.5)/(speed*step_rate)
	if elapsed>=Fair.SECONDS or time>=tune.get_length()-.035:
		stop()
		return
	# On slow frames the simulation caps catch-up time. Correct drift
	# larger than a fraction of a beat without seeking every audio buffer.
	if stream!=tune or not playing or absf(time-get_playback_position())>.19:
		stream=tune
		volume_db=-35.0
		play(time)

func mix(delta: float, level: float) -> float:
	if not playing:return 0.
	volume_db=move_toward(volume_db,-13.6+level+TRIM[guest]-distance*32.0,delta*50.)
	return (1.0-distance)*34.
