extends "snapshot.gd"

# The artifacts the player owns and the three that go along to the next
# island. A keepsake belongs to whoever has finished its chapter, so the
# journal vouches for it. The buried finds are recorded here, in a file
# beside the island saves. A new piece goes along by itself while there is
# room. An empty location is an in-memory treasury for recordings and tests.
# The same file knows how much of each subject the campaign has opened for
# study (core/research.gd). A finished chapter opens all of its subject and
# the own branch of the people who finished it; the journal vouches for that.
const Research = preload("../core/research.gd")
const Artifacts = preload("../core/artifacts.gd")
const Cairn = preload("../core/cairn.gd")
const VERSION := 1
const MAX_BYTES := 1024
var file := ""
var journal
# Every piece that has ever come in, and the choice, in the order made.
var known := []
var chosen := []
var opened := []
var recovered := false
var damaged := false
var pending := false

func _init(location := "", log = null) -> void:
	journal = log
	opened.resize(Artifacts.CHAPTERS)
	opened.fill(0)
	if location:
		file = ProjectSettings.globalize_path(location).path_join("treasury.seal")
		var data := read_file(file)
		if not data:
			data = read_file(file+".bak")
			recovered = not data.is_empty()
		if data:
			known = data.known
			chosen = data.chosen
			opened = data.get("opened",opened)
		else:
			damaged = FileAccess.file_exists(file) or FileAccess.file_exists(file+".bak")
	# Chapters finished before there was a treasury.
	for port in Artifacts.CHAPTERS:
		if owns(port):enter(port)

func read_file(path: String) -> Dictionary:
	var record := decode(path,MAX_BYTES)
	if not record.get("version") is int or record.version!=VERSION:
		return {}
	for key in ["known","chosen"]:
		if not record.get(key) is Array:
			return {}
		for id in record[key]:
			if not id is int or id<0 or id>=Artifacts.NAMES.size() or record[key].count(id)>1:
				return {}
	if record.chosen.size()>Artifacts.CARRY or record.chosen.any(func(id):return id not in record.known):
		return {}
	# Files from before there was an academy say nothing about it.
	if record.has("opened"):
		if not record.opened is Array or record.opened.size()!=Artifacts.CHAPTERS:
			return {}
		if record.opened.any(func(n):return not n is int or n<0 or n>Research.BRANCH):
			return {}
	return record

# How many options are open for a town of this people, by column.
func options(culture: int) -> Array:
	var list := range(Artifacts.CHAPTERS).map(func(port):return Research.BRANCH if owns(port) else opened[port])
	var own: bool = journal!=null and range(Artifacts.CHAPTERS).any(func(port):return journal.best(port,culture)>0)
	return list+[Research.BRANCH if own else 0]

# Has this chapter opened more than is written down?
func behind(s: Dictionary) -> bool:
	return s.has("campaign") and s.get("research",{}).get("told",0)>opened[s.campaign.port]

func owns(id: int) -> bool:
	return id in known if Artifacts.buried(id) else journal!=null and journal.best(id)>0

func owned() -> Array:
	return range(Artifacts.NAMES.size()).filter(owns)

# What goes along to the next island.
func taken() -> Array:
	return chosen.filter(owns)

func enter(id: int) -> bool:
	if id in known:
		return false
	known.append(id)
	if chosen.size()<Artifacts.CARRY:
		chosen.append(id)
	return true

# Whatever this island has brought in: the keepsake once its gate is open,
# the find once the carrier is home. Asking again changes nothing.
func collect(s: Dictionary) -> Error:
	if not s.has("campaign"):
		return OK
	var fresh := false
	if s.campaign.done>0 and owns(s.campaign.port):
		fresh = enter(s.campaign.port)
	if Cairn.taken(s):
		fresh = enter(Artifacts.find(s.campaign.port)) or fresh
	if behind(s):
		opened[s.campaign.port] = s.research.told
		fresh = true
	if fresh:
		pending = file!=""
	return save()

# Take a piece along or leave it at home. A fourth takes the place of the
# one chosen longest ago.
func choose(id: int) -> Error:
	if not owns(id):
		return ERR_DOES_NOT_EXIST
	chosen = taken()
	if id in chosen:
		chosen.erase(id)
	else:
		if chosen.size()==Artifacts.CARRY:
			chosen.pop_front()
		chosen.append(id)
	pending = file!=""
	return save()

func save() -> Error:
	if not pending:
		return OK
	if damaged and FileAccess.file_exists(file):
		# Never replace a damaged file without keeping its bytes.
		var rescue := file+".unreadable-%d"%Time.get_unix_time_from_system()
		if FileAccess.file_exists(rescue):
			return ERR_ALREADY_EXISTS
		var copy := DirAccess.copy_absolute(file,rescue)
		if copy!=OK:
			return copy
		damaged = false
	var result := write_checked(file,{"version":VERSION,"known":known,"chosen":chosen,"opened":opened},read_file)
	if result==OK:
		pending = false
		recovered = false
		damaged = false
	return result

func notice() -> String:
	if pending:
		return "The treasury could not be saved. Try again before you quit."
	if damaged:
		return "The list of your finds was damaged. Open the island where you found them to bring them back."
	if recovered:
		return "The treasury was restored from a backup."
	return ""
