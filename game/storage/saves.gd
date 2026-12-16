extends RefCounted

const G = preload("../core/grid.gd")
const Book = preload("../core/catalog.gd")
const Woodland = preload("../core/woodland.gd")
const Village = preload("../core/village.gd")
const Expedition = preload("../core/expedition.gd")
const Landmarks = preload("../core/landmarks.gd")
const Garrison = preload("../core/garrison.gd")
const Transport = preload("transport.gd")
const VERSION := 2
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
	if envelope.get("version") != VERSION or not envelope.get("state") is Dictionary:
		return false
	if not envelope.get("center") is Vector2 or not envelope.get("zoom") is float:
		return false
	var state: Dictionary = envelope.state
	if not state.has_all(["land","sites","roads","carriers","traffic","history","seed","tick","chapter","orders","shells","made","deliveries","eaten","ribbon"]):
		return false
	if state.get("mode") == "race":
		var other = state.get("opponent")
		if not other is Dictionary or other.get("mode") != "guild" or other.get("tick") != state.tick:
			return false
		if other.get("culture") != state.get("culture"):
			return false
		if not valid({"version":VERSION,"state":other,"center":Vector2.ZERO,"zoom":1.0}):
			return false
	if not state.sites is Dictionary or not state.sites.has(G.HOME) or state.sites[G.HOME].get("kind") != "hall":
		return false
	if not state.land is Dictionary or not state.roads is Dictionary or not state.carriers is Array:
		return false
	if not state.get("culture") is int or state.culture<0 or state.culture>=4:
		return false
	if not state.get("feast_until") is int or not state.get("contracts") is int or state.contracts < 0:
		return false
	if state.tick < 0 or state.chapter < 0 or state.chapter > 7 or state.ribbon != (state.chapter == 7):
		return false
	if state.has("launch_tick") and (not state.launch_tick is int or not state.ribbon or state.launch_tick < 0 or state.launch_tick > state.tick):
		return false
	for cell in state.sites:
		var b: Dictionary = state.sites[cell]
		if not Book.NAMES.has(b.get("kind")) or not b.has_all(["stock","ready","progress","priority","paused","served","output","closing"]):
			return false
		if state.land.get(cell) != "" or state.roads.has(cell):
			return false
		if b.kind == "yard":
			if not state.ribbon or not b.get("stage") is int or b.stage < 0 or b.stage > Book.STAGES.size():
				return false
			if (b.stage == Book.STAGES.size()) != state.has("launch_tick") or (b.stage > 0 and not b.ready):
				return false
		for good in b.stock:
			if not Book.GOODS.has(good) or b.stock[good] < 0:
				return false
	if not state.get("paving",{}) is Dictionary:
		return false
	for cell in state.get("paving",{}):
		if not state.roads.has(cell):
			return false
	for road in state.roads:
		if state.land.get(road) != "":
			return false
	return Transport.valid(state) and Woodland.valid(state) and Garrison.valid(state) and Landmarks.valid(state) and Expedition.valid(state)

func migrate(envelope: Dictionary) -> bool:
	if envelope.get("version") == 1:
		if not envelope.get("state") is Dictionary or not Transport.upgrade(envelope.state):
			return false
		Garrison.upgrade(envelope.state)
		Landmarks.populate(envelope.state,Village.HALL_RADIUS)
		if envelope.state.get("mode") == "race":
			if not envelope.state.get("opponent") is Dictionary or not Transport.upgrade(envelope.state.opponent):
				return false
			Garrison.upgrade(envelope.state.opponent)
			Landmarks.populate(envelope.state.opponent,Village.HALL_RADIUS)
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
