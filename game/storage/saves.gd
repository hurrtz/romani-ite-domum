extends "snapshot.gd"

const Challenge=preload("challenge.gd")
const Records = preload("records.gd")
const Hunter = preload("../core/hunter.gd")
const Woodland = preload("../core/woodland.gd")
const Village = preload("../core/village.gd")
const Expedition = preload("../core/expedition.gd")
const Lanterns = preload("../core/lanterns.gd")
const Landmarks = preload("../core/landmarks.gd")
const Rowboats=preload("../core/rowboats.gd")
const Catapult=preload("../core/catapult.gd")
const Counterattack=preload("../core/counterattack.gd")
const Garrison = preload("../core/garrison.gd")
const Transport = preload("transport.gd")
const Founders = preload("founders.gd")
const Settlement = preload("settlement.gd")
const Visitors = preload("visitors.gd")
const Fronts = preload("fronts.gd")
const OldGrid=preload("old_grid.gd")
const RoadCrews=preload("road_crews.gd")
const VERSION := 13
# Only versions six and seven have the old 42-tool Hall. Keep this
# migration independent of future changes to the founding inventory.
const FAIR_KITS := [
	"billhook","mould","beater","muller","pad","type","folder",
	"fork","dyestick","grip","scissors","needle","mattock","crucible",
	"magnet","dividers","brush","whisk","keyring","lute","ingot"
]
const MAX_BYTES := 16777216
const SLOTS := ["auto", "one", "two", "three", "previous"]
const LABELS := ["Autosave", "Slot 1", "Slot 2", "Slot 3", "Previous island"]
var folder: String

func _init(location := "user://saves") -> void:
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
	var towns := Records.towns(envelope.get("state"))
	for s in towns:
		if not Village.Vision.valid(s) or not Village.Relief.valid(s) or not Village.Entrances.valid(s) or not island(s) or not Settlement.valid(s) or not Visitors.valid(s):
			return false
	return Challenge.valid(towns)

func island(s: Dictionary) -> bool:
	if s.has("shells") or not s.has("options"):
		return false
	if not s.get("culture") is int or s.culture<0 or s.culture>=Village.Communities.NAMES.size():
		return false
	if not s.get("feast_until") is int or not s.get("contracts") is int or s.contracts < 0:
		return false
	if not s.get("banquet_served",false) is bool or s.feast_until<0 or s.feast_until>s.tick+600:
		return false
	if not Transport.valid(s) or not Village.Crew.valid(s) or not Woodland.valid(s) or not Garrison.valid(s):
		return false
	if not Village.Wildlife.valid(s) or not Hunter.valid(s) or not Village.Builders.valid(s):
		return false
	if not Landmarks.valid(s) or not Expedition.valid(s) or not Village.Forester.valid(s):
		return false
	if not Rowboats.valid(s) or not Village.Fire.valid(s) or not Catapult.valid(s) or not Counterattack.valid(s):return false
	if not Village.Granite.valid(s) or not Village.Surplus.valid(s) or not Lanterns.valid(s):
		return false
	return true

# Former bulk goods retain their place in every contract, manifest,
# receipt and stock history. Never turn a trade good into equipment.
const PREVIOUS_GOODS:={"tools":"nails","woodkit":"peg"}
const MATERIALS:={"nails":"iron","peg":"board"}

static func rename_goods(value:Variant,names:Dictionary,depth:=0) -> bool:
	if depth>32:return false
	if value is Array:
		for item in value:
			if not rename_goods(item,names,depth+1):return false
	elif value is Dictionary:
		for key in names:
			if not value.has(key):continue
			var target:String=names[key]
			if not value[key] is int or value[key]<0:return false
			if value.has(target):
				if names==PREVIOUS_GOODS or not value[target] is int or value[target]<0:return false
				value[target]+=value[key]
			else:value[target]=value[key]
			value.erase(key)
		for key in value:
			var entry=value[key]
			if key in ["good","stocking","priority_good"] and entry is String and entry in names:
				value[key]=names[entry]
			elif entry is Array or entry is Dictionary:
				if not rename_goods(entry,names,depth+1):return false
	return true

func migrate(envelope: Dictionary) -> bool:
	var state=envelope.get("state")
	if not state is Dictionary:return false
	for district in [state,state.get("opponent",{})]:
		if not district is Dictionary:return false
		if district.has("second"):
			if district.has("landings"):return false
			district.landings=[district.second]
			district.erase("second")
	if envelope.get("version") is int and envelope.version>=1 and envelope.version<=11:
		if not rename_goods(state,PREVIOUS_GOODS):return false
	if envelope.get("version") is int and envelope.version>=1 and envelope.version<=12:
		if not rename_goods(state,MATERIALS):return false
		if envelope.version>=11:envelope.version=VERSION
	if envelope.get("version") is int and envelope.version>=1 and envelope.version<=10:
		if envelope.version<=8 and not OldGrid.upgrade(envelope.get("state")):return false
		var towns := Records.towns(envelope.get("state"))
		if towns.is_empty():
			return false
		for town in towns:
			# No conversion to stock. The outgoing ledger had no cargo.
			if town.has("shells") and (not town.shells is int or town.shells<0):return false
			town.erase("shells")
			for b in town.sites.values():
				if b.kind!="stall" or not b.get("sale") is Dictionary:continue
				if b.sale.has("paid") and (not b.sale.paid is int or b.sale.paid<0):return false
				b.sale.erase("paid")
			if envelope.version<=9 and not earlier(envelope.version,town):return false
			# Retired personal equipment is now Hall stock. An equipped
			# worker already at a workplace completes that assignment.
			if not Settlement.valid(town,true):return false
			# Already-departed scouts in earlier versions have no household.
			if town.mission.get("choice")=="search" and not town.mission.has("scout") and not town.mission.has("porter"):
				if town.mission.stage=="packing":town.mission.scout=-1
				else:town.mission.former_scout=true
			for lane in town.carriers:
				lane.quota=Settlement.Posts.AUTO
				lane.need=mini(lane.need,1)
				if lane.crew.size()>1 or lane.get("staff",[]).size()>1:lane.former_team=true
			for p in town.people.values():
				if p.tool and (p.phase=="idle" or p.duty=="flag" or p.role==Village.Trades.WATER or (p.phase=="back" and not p.has("return_hall"))):
					town.equipment[p.tool]+=1
					p.trade=""
					p.tool=""
		envelope.version = VERSION
	return valid(envelope)

# One town through every older format in turn. Version 9 only moves
# the crews from the flags onto the roads.
func earlier(version: int, town: Dictionary) -> bool:
	if version == 1:
		if not Transport.upgrade(town):
			return false
		Garrison.upgrade(town)
		Landmarks.populate(town,Village.HALL_RADIUS)
	if version<3:
		preload("../core/blueprints.gd").upgrade(town)
	if version<5:
		town.options = Village.Options.STANDARD.duplicate()
	if version<=8:
		if not town.has("rise"):Village.Relief.start(town)
		if not town.get("markers") is Dictionary:
			return false
		if not town.has("people"):
			Village.Streets.survey(town,true)
	if version<4:
		town.merge({"stumps":{},"plots":{}})
		if not town.get("landmarks") is Dictionary:
			return false
		Village.Wildlife.start(town)
	if version<=8:
		# Earlier stumps were still solid trees. Retain the date of
		# felling for the forester and immediately release the land.
		if not town.get("stumps") is Dictionary:return false
		for plot in town.stumps:
			if town.land.get(plot)=="tree":town.land[plot]=""
		if not Village.Granite.upgrade(town):return false
	if version==9 and (not Village.Vision.valid(town) or not Village.Relief.valid(town) or not Village.Entrances.valid(town)):
		return false
	if not island(town) or (version<=5 and not Founders.upgrade(town)):
		return false
	if not RoadCrews.upgrade(town):
		return false
	if version in [6,7]:
		if not town.get("equipment") is Dictionary:
			return false
		for key in FAIR_KITS:
			if not town.equipment.has(key):
				town.equipment[key]=1
	if version>=6 and version<=8 and not preload("old_classes.gd").upgrade(town):return false
	if version<7 and (not Settlement.valid(town,true) or not Fronts.upgrade(town)):
		return false
	return true

func read_file(filename: String) -> Dictionary:
	var result := decode(filename,MAX_BYTES)
	return result if result and migrate(result) else {}

func read(slot: String) -> Dictionary:
	var record := read_file(path(slot))
	if record.is_empty():
		record = read_file(path(slot) + ".bak")
		if not record.is_empty():
			record.recovered = true
	return record

func exists(slot: String) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")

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
	if not valid(envelope):
		return ERR_INVALID_DATA
	return write_checked(path(slot),envelope,read_file)

func summaries() -> Dictionary:
	var summary := {}
	for slot in SLOTS:
		var data := read(slot)
		if data.is_empty():
			summary[slot] = "Unreadable" if exists(slot) else "Empty"
		else:
			var day: int = data.get("day",1)
			summary[slot] = "%s  ·  Day %d  ·  %s" % [data.get("name","Island"), day, data.get("date","")]
			if data.state.has("campaign"):
				summary[slot] = "Chapter %s  ·  "%Lanterns.ROMAN[data.state.campaign.port]+summary[slot]
			if data.get("recovered",false):
				summary[slot] += "  ·  Backup"
	return summary
