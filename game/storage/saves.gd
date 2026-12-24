extends "snapshot.gd"

const Battle=preload("battle.gd")
const Challenge=preload("challenge.gd")
const Records = preload("records.gd")
const Hunter = preload("../core/hunter.gd")
const Woodland = preload("../core/woodland.gd")
const Fields = preload("../core/fields.gd")
const Fishery = preload("../core/fishery.gd")
const Village = preload("../core/village.gd")
const Expedition = preload("../core/expedition.gd")
const Lanterns = preload("../core/lanterns.gd")
const Landmarks = preload("../core/landmarks.gd")
const Artifacts = preload("../core/artifacts.gd")
const Allies = preload("../core/allies.gd")
const Rowboats=preload("../core/rowboats.gd")
const Doorstep=preload("../core/doorstep.gd")
const Catapult=preload("../core/catapult.gd")
const Counterattack=preload("../core/counterattack.gd")
const Downfall=preload("../core/downfall.gd")
const Garrison = preload("../core/garrison.gd")
const Transport = preload("transport.gd")
const Settlement = preload("settlement.gd")
const VERSION := 26
const MAX_BYTES := 16777216
const SLOTS := ["auto", "one", "two", "three", "previous"]
const LABELS := ["Autosave", "Slot 1", "Slot 2", "Slot 3", "Previous island"]
var folder: String

func _init(location := "user://saves/lattice") -> void:
	folder = ProjectSettings.globalize_path(location)

func path(slot: String) -> String:
	assert(slot in SLOTS)
	return folder.path_join(slot + ".wake")

func valid(envelope: Dictionary) -> bool:
	if not envelope.get("version") is int or envelope.version != VERSION:
		return false
	if not envelope.get("bearing",0) is int or envelope.get("bearing",0) not in range(4):return false
	if not envelope.get("center") is Vector2 or not envelope.center.is_finite():
		return false
	if not envelope.get("zoom") is float or not is_finite(envelope.zoom) or envelope.zoom<=0:
		return false
	if not envelope.get("day",1) is int or not envelope.get("name","") is String or not envelope.get("date","") is String:
		return false
	var state=envelope.get("state")
	var battle:bool=state is Dictionary and state.get("mode")=="battle"
	var towns := Battle.towns(state) if battle else Records.towns(state)
	if towns.is_empty():return false
	for s in towns:
		if not Village.Vision.valid(s) or (not s.has("home") and not Village.Relief.valid(s)) or not Village.Entrances.valid(s) or not island(s) or not Settlement.valid(s):
			return false
	return Battle.valid(towns) if battle else Challenge.valid(towns)

func island(s: Dictionary) -> bool:
	if s.has("shells") or not s.has("options"):
		return false
	if not s.get("culture") is int or s.culture<0 or s.culture>=Village.Communities.NAMES.size():
		return false
	if not s.get("feast_until") is int or not s.get("contracts") is int or s.contracts < 0:
		return false
	if not s.get("banquet_served",false) is bool or s.feast_until<0 or s.feast_until>s.tick+600*(Artifacts.LASTING if Artifacts.has(s,Artifacts.GLASS) else 1):
		return false
	if not Transport.valid(s) or not Village.Crew.valid(s) or not Woodland.valid(s) or not Garrison.valid(s) or not Garrison.Command.valid(s):
		return false
	if not Village.Wildlife.valid(s) or not Hunter.valid(s) or not Village.Builders.valid(s):
		return false
	if not Landmarks.valid(s) or not Allies.valid(s) or not Expedition.valid(s) or not Village.Forester.valid(s):
		return false
	if not Artifacts.valid(s):return false
	if not Rowboats.valid(s) or not Village.Fire.valid(s) or not Village.Climate.valid(s) or not Village.Research.valid(s) or not Downfall.valid(s) or not Catapult.valid(s) or not Counterattack.valid(s):return false
	if not Village.Granite.valid(s) or not Village.Surplus.valid(s) or not Lanterns.valid(s):
		return false
	if not Fields.valid(s) or not Fishery.valid(s):
		return false
	for cell in s.sites:
		if not Doorstep.valid(s,cell):return false
	return true

func read_file(filename: String) -> Dictionary:
	var result := decode(filename,MAX_BYTES)
	if result and result.get("state") is Dictionary and result.state.get("mode")=="battle":
		if not Battle.unpack(result.state):return {}
	elif result:Records.link_stone(result.get("state"))
	return result if result and valid(result) else {}

func read(slot: String) -> Dictionary:
	var record := read_file(path(slot))
	if record.is_empty():
		record = read_file(path(slot) + ".bak")
		if not record.is_empty():
			record.recovered = true
	return record

func exists(slot: String) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")

# The version that wrote this save, or -1 if its bytes are damaged.
func written_by(slot: String) -> int:
	for suffix in ["",".bak"]:
		var found = decode(path(slot)+suffix,MAX_BYTES).get("version")
		if found is int:return found
	return -1

func outdated(slot: String) -> bool:
	return exists(slot) and written_by(slot) not in [-1,VERSION]

# Nobody can read this save any more. Give both copies another name instead
# of leaving them in the way of every later one. Nothing is deleted.
func set_aside(slot: String) -> Error:
	var stem := folder.path_join(slot+(".v%d"%written_by(slot) if outdated(slot) else ".damaged"))
	var target := stem
	var n := 1
	while FileAccess.file_exists(target+".wake") or FileAccess.file_exists(target+".wake.bak"):
		n += 1
		target = "%s-%d"%[stem,n]
	for suffix in ["",".bak"]:
		if not FileAccess.file_exists(path(slot)+suffix):continue
		var err := DirAccess.rename_absolute(path(slot)+suffix,target+".wake"+suffix)
		if err != OK:return err
	return OK

func write(slot: String, town, center: Vector2, zoom: float, bearing:=0) -> Error:
	var envelope := {
		"version": VERSION, "state": town.s, "center": center, "zoom": zoom,
		"name": town.town_name(), "day": town.day(), "date": Time.get_datetime_string_from_system(false,true)
	}
	if bearing:envelope.bearing=bearing
	return write_record(slot,envelope)

# Preserve the actual camera, date and simulation the player left behind.
# The opening screen has no live island of its own to save.
func checkpoint() -> Error:
	if not exists("auto"):
		return OK
	var current := read("auto")
	if current.is_empty():
		return ERR_FILE_CORRUPT
	current.erase("recovered")
	return write_record("previous",current)

func write_record(slot: String, envelope: Dictionary) -> Error:
	var record := prepare(envelope)
	if record.is_empty():
		return ERR_INVALID_DATA
	return write_checked(path(slot),record,read_file)

# What goes to disk, or nothing if nobody could load it again. A running
# battle also knows what the others have built, which is not saved. Check
# the record the way it will be read, never the running game.
func prepare(envelope: Dictionary) -> Dictionary:
	var state = envelope.get("state")
	if not state is Dictionary or state.get("mode")!="battle":
		return envelope if valid(envelope) else {}
	var record := Battle.pack(envelope)
	var reading := Battle.pack(envelope)
	return record if Battle.unpack(reading.state) and valid(reading) else {}

func summaries() -> Dictionary:
	var summary := {}
	for slot in SLOTS:
		var data := read(slot)
		if data.is_empty():
			summary[slot] = "From another version" if outdated(slot) else ("Unreadable" if exists(slot) else "Empty")
		else:
			var day: int = data.get("day",1)
			summary[slot] = "%s, day %d, %s" % [data.get("name","Island"), day, data.get("date","")]
			if data.state.has("campaign"):
				summary[slot] = "Chapter %s, "%Lanterns.ROMAN[data.state.campaign.port]+summary[slot]
			if data.get("recovered",false):
				summary[slot] += ", backup"
	return summary
