extends "snapshot.gd"

const Story = preload("../core/lanterns.gd")
const VERSION := 1
const MAX_BYTES := 4096
var folder := ""
var times := {}
var recovered := {}
var damaged := {}
var pending := {}
var unlocked := 0

# An empty location is an in-memory book for recordings and tests.
func _init(location := "") -> void:
	if not location:
		return
	folder = ProjectSettings.globalize_path(location)
	for port in Story.PORTS.size():
		var file := path(port)
		var data := read_file(file,port)
		if not data:
			data = read_file(file+".bak",port)
			if data:
				recovered[port]=true
		if data:
			times[port]=data.times
			unlocked = maxi(unlocked,port+1)
		elif FileAccess.file_exists(file) or FileAccess.file_exists(file+".bak"):
			damaged[port]=true

func path(port: int) -> String:
	return folder.path_join("lantern-%d.seal"%port)

func best(port: int, culture := -1) -> int:
	if not times.has(port):
		return 0
	if culture>=0:
		return times[port].get(culture,0)
	return times[port].values().min()

func read_file(file: String, port: int) -> Dictionary:
	var record := decode(file,MAX_BYTES)
	if not record.get("version") is int or record.version!=VERSION:
		return {}
	if not record.get("port") is int or record.port!=port or not record.get("times") is Dictionary:
		return {}
	if not record.times or record.times.size()>Story.Places.People.NAMES.size():
		return {}
	for person in record.times:
		if not person is int or Story.culture(port,person)!=person:
			return {}
		var tick = record.times[person]
		if not tick is int or tick<=0:
			return {}
	return record

func finish(s: Dictionary) -> Error:
	if not s.has("campaign") or not Story.valid(s) or s.campaign.done<1:
		return ERR_INVALID_DATA
	var port: int = s.campaign.port
	var tick: int = s.campaign.done
	if not times.has(port):
		times[port] = {}
	var record := best(port,s.culture)
	if not record or tick<record:
		times[port][s.culture]=tick
		unlocked = maxi(unlocked,port+1)
		if folder:
			pending[port]=true
	return save(port)

func save(port: int) -> Error:
	if not pending.has(port):
		return OK
	var file := path(port)
	if damaged.has(port) and FileAccess.file_exists(file):
		# Never replace the last damaged primary without retaining its bytes.
		var rescue := file+".unreadable-%d"%Time.get_unix_time_from_system()
		if FileAccess.file_exists(rescue):
			return ERR_ALREADY_EXISTS
		var copy := DirAccess.copy_absolute(file,rescue)
		if copy!=OK:
			return copy
		damaged.erase(port)
	var record := {"version":VERSION,"port":port,"times":times[port]}
	var result := write_checked(file,record,read_file.bind(port))
	if result==OK:
		pending.erase(port)
		recovered.erase(port)
		damaged.erase(port)
	return result

func retry() -> bool:
	for port in pending.keys():
		save(port)
	return pending.is_empty()

func notice() -> String:
	if pending:
		return "A result is only in memory. Retry saving before you quit."
	if damaged:
		return "A chapter record was damaged. Load its finished island or replay it to restore the result."
	if recovered:
		return "A chapter record was restored from a backup."
	return ""
