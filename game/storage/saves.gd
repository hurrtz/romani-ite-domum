extends RefCounted

const Records = preload("records.gd")
const Hunter = preload("../core/hunter.gd")
const Woodland = preload("../core/woodland.gd")
const Village = preload("../core/village.gd")
const Expedition = preload("../core/expedition.gd")
const Lanterns = preload("../core/lanterns.gd")
const Landmarks = preload("../core/landmarks.gd")
const Garrison = preload("../core/garrison.gd")
const Transport = preload("transport.gd")
const VERSION := 5
const MAX_BYTES := 16777216
const SLOTS := ["auto", "one", "two", "three", "previous"]
const LABELS := ["Autosave", "Slot 1", "Slot 2", "Slot 3", "Previous island"]
var folder: String

func _init(location := "user://saves") -> void:
	folder = ProjectSettings.globalize_path(location)

func path(slot: String) -> String:
	assert(slot in SLOTS)
	return folder.path_join(slot + ".wake")

func digest(data: PackedByteArray) -> PackedByteArray:
	var sha := HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(data)
	return sha.finish()

func valid(envelope: Dictionary) -> bool:
	if not envelope.get("version") is int or envelope.version != VERSION:
		return false
	if not envelope.get("center") is Vector2 or not envelope.center.is_finite():
		return false
	if not envelope.get("zoom") is float or not is_finite(envelope.zoom) or envelope.zoom<=0:
		return false
	if not envelope.get("day",1) is int or not envelope.get("name","") is String or not envelope.get("date","") is String:
		return false
	var towns := Records.towns(envelope.get("state"))
	for s in towns:
		if not s.has("options"):
			return false
		if not s.get("culture") is int or s.culture<0 or s.culture>=4:
			return false
		if not s.get("feast_until") is int or not s.get("contracts") is int or s.contracts < 0:
			return false
		if not s.get("banquet_served",false) is bool or s.feast_until<0 or s.feast_until>s.tick+600:
			return false
		if not Transport.valid(s) or not Village.Crew.valid(s) or not Woodland.valid(s) or not Garrison.valid(s):
			return false
		if not Village.Wildlife.valid(s) or not Hunter.valid(s):
			return false
		if not Landmarks.valid(s) or not Expedition.valid(s) or not Village.Forester.valid(s):
			return false
		if not Lanterns.valid(s):
			return false
	return not towns.is_empty()

func migrate(envelope: Dictionary) -> bool:
	if envelope.get("version") is int and envelope.version in [1,2,3,4]:
		var towns := Records.towns(envelope.get("state"))
		if towns.is_empty():
			return false
		for town in towns:
			if envelope.version == 1:
				if not Transport.upgrade(town):
					return false
				Garrison.upgrade(town)
				Landmarks.populate(town,Village.HALL_RADIUS)
			if envelope.version<3:
				preload("../core/blueprints.gd").upgrade(town)
			town.options = Village.Options.STANDARD.duplicate()
			if envelope.version<4:
				town.merge({"stumps":{},"plots":{}})
				if not town.get("landmarks") is Dictionary:
					return false
				Village.Wildlife.start(town)
		envelope.version = VERSION
	return valid(envelope)

func read_file(filename: String) -> Dictionary:
	if not FileAccess.file_exists(filename):
		return {}
	var input := FileAccess.open(filename, FileAccess.READ)
	if not input or input.get_length() <= 32 or input.get_length() > MAX_BYTES:
		return {}
	var checksum := input.get_buffer(32)
	var body := input.get_buffer(input.get_length() - 32)
	input.close()
	if digest(body) != checksum:
		return {}
	var result = bytes_to_var(body)
	if not result is Dictionary or not migrate(result):
		return {}
	return result

func read(slot: String) -> Dictionary:
	var record := read_file(path(slot))
	if record.is_empty():
		record = read_file(path(slot) + ".bak")
		if not record.is_empty():
			record.recovered = true
	return record

func exists(slot: String) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")

func write(slot: String, town, center: Vector2, zoom: float) -> Error:
	var envelope := {
		"version": VERSION, "state": town.s, "center": center, "zoom": zoom,
		"name": town.town_name(), "day": town.day(), "date": Time.get_datetime_string_from_system(false,true)
	}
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
	if not valid(envelope):
		return ERR_INVALID_DATA
	var err := DirAccess.make_dir_recursive_absolute(folder)
	if err != OK:
		return err
	var target := path(slot)
	var tmp := target + ".tmp"
	var output := FileAccess.open(tmp, FileAccess.WRITE)
	if not output:
		return FileAccess.get_open_error()
	var body := var_to_bytes(envelope)
	output.store_buffer(digest(body))
	output.store_buffer(body)
	output.flush()
	output.close()
	if read_file(tmp).is_empty():
		return ERR_FILE_CORRUPT
	# Keep the latest valid snapshot available even across an interrupted rename.
	if not read_file(target).is_empty():
		err = DirAccess.rename_absolute(target, target + ".bak")
		if err != OK:
			return err
	return DirAccess.rename_absolute(tmp, target)

func summaries() -> Dictionary:
	var summary := {}
	for slot in SLOTS:
		var data := read(slot)
		if data.is_empty():
			summary[slot] = "Unreadable" if exists(slot) else "Empty"
		else:
			var day: int = data.get("day",1)
			summary[slot] = "%s  ·  Day %d  ·  %s" % [data.get("name","Island"), day, data.get("date","")]
			if data.get("recovered",false):
				summary[slot] += "  ·  Backup"
	return summary
