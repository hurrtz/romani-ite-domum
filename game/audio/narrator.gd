extends AudioStreamPlayer

const Book=preload("../core/catalog.gd")
const Library = preload("lines.gd")
const FINALES := ["won","lost","tie","light","united","launch"]
const IMPORTANT := ["recovered","defeat","victory","treaty","discovery","border","promotion","mule","medal","exchange","rematch","guild_fair","dyers_parade","wayfinders_day","lantern_nights","fire_feast"]
const CHATTER := ["build","done","trade","road","relay","timber","feast","banquet","recruit","milestone","sailing","after_fair"]
var previous := {}
var last_line := {}
var now := 0.0
var finish := 0.0
var pending := ""
var event := ""
var speaker := ""
var subtitle := ""
var voice_ok := true
var captions := true
var silent := false

func configure(voice_on: bool, show_text: bool, db: float) -> void:
	voice_ok = voice_on
	captions = show_text
	volume_db = db
	if not voice_ok and playing:
		stop()
	if not voice_ok and not captions:
		clear()

func clear() -> void:
	stop()
	stream = null
	now = 0.0
	finish = 0.0
	event = ""
	subtitle = ""
	speaker = ""
	pending = ""
	previous.clear()

func update(delta: float) -> void:
	now += delta
	if now >= finish and not playing:
		event = ""
		subtitle = ""
		speaker = ""
		if pending and now >= finish+0.35:
			var next := pending
			pending = ""
			deliver(next)

func speak(id: String) -> bool:
	if not Library.LINES.has(id) or (not voice_ok and not captions):
		return false
	if id=="preview":
		stop()
		pending = ""
		deliver(id)
		return true
	if silent:
		return false
	# Keep one place for an ending or important report. A harbour race result
	# takes precedence over a simultaneous lighthouse call.
	if id in FINALES or id in IMPORTANT:
		if event==id or now-previous.get(id,-INF)<10.0:
			return false
		if event or playing or pending:
			if id in FINALES or pending.is_empty():
				pending = id
				return true
			return false
	elif event or pending or playing:
		return false
	elif id in CHATTER:
		if now<finish+6.0 or now-previous.get(id,-INF)<38.0:
			return false
	elif now-previous.get(id,-INF)<12.0:
		return false
	deliver(id)
	return true

func deliver(id: String) -> void:
	var options: Array = Library.LINES[id]
	var index: int = (last_line.get(id,-1)+1) % options.size()
	last_line[id] = index
	var line: Array = options[index]
	speaker = line[0]
	subtitle = line[1]
	stream = line[2]
	event = id
	previous[id] = now
	finish = now+maxf(1.7,stream.get_length()+0.28)
	if voice_ok and not silent:
		play()

# Keep a personal greeting out of the report queue. By the time the
# report finishes a walker may already be working or the camera elsewhere.
func greet(id: String, person: String, moment := "") -> bool:
	if not Library.LINES.has(id):return false
	if moment:
		var actor: String = Library.LINES[id][0][3]
		id=Library.REPLIES.get(actor,{}).get(moment,"")
	if not id or not speak(id):return false
	if person:speaker=person
	return true

func visit(b: Dictionary, credit := "") -> bool:
	if not b.ready or b.paused or b.closing:
		return false
	var role: String = b.kind
	if role in ["post","fort","citadel"]:
		role = "guard"
	if role == "light":
		role = "beacon"
	if role in Book.CIVIC or role in ["lookout","barracks","yard","wharf","house","guard","beacon","hall","inn","market","store","court","terrace","picket","factor","stall"] or b.progress>0:
		return greet(role,credit)
	return false
