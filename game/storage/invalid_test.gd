extends SceneTree

const G = preload("../core/grid.gd")
const Sim = preload("../core/voyage.gd")
const Saves = preload("saves.gd")
var disk := Saves.new()
var checks := 0

func reject(record: Dictionary, keys: Array, value: Variant) -> void:
	var altered := record.duplicate(true)
	var data: Variant = altered
	for i in keys.size()-1:
		data = data[keys[i]]
	data[keys[-1]] = value
	assert(not disk.valid(altered),"Unexpected acceptance of %s" % [keys])
	checks += 1

func _init() -> void:
	var town := Sim.new()
	town.begin(144,"race")
	for i in 11:
		town.advance()
	var s := town.s
	var record := {"version":Saves.VERSION,"state":s,"center":Vector2.ZERO,"zoom":1.0}
	assert(disk.valid(record))
	reject(record,["center"],Vector2(NAN,0))
	reject(record,["zoom"],INF)
	reject(record,["zoom"],0.0)
	reject(record,["state","seed"],"invalid")
	reject(record,["state","mode"],"guild")
	reject(record,["state","opponent","seed"],12)
	reject(record,["state","opponent","sites",G.HOME],false)
	reject(record,["state","tick"],false)
	reject(record,["state","history"],[{"stone":-9}])
	reject(record,["state","roads"],{"not a plot":true})
	reject(record,["state","land",G.HOME],"unknown")
	reject(record,["state","made"],{"cloth":"7"})
	reject(record,["state","traffic"],{G.at(1,1):INF})
	# Both endpoints are streets but only the route via (1, 1) exists.
	var shortcut:=G.edge(G.at(1,0),G.at(0,1))
	for town_map in [s,s.opponent]:
		assert(town_map.roads.has_all([G.at(1,0),G.at(0,1)]) and not town_map.links.has(shortcut))
	reject(record,["state","links",shortcut],true)
	reject(record,["state","opponent","links",shortcut],true)
	for field in ["progress","kind","stock","ready","paused","output","priority","closing"]:
		reject(record,["state","sites",G.HOME,field],null)
	reject(record,["state","sites",G.HOME,"progress"],NAN)
	reject(record,["state","sites",G.HOME,"stock"],{"grain":true})
	reject(record,["state","sites",G.HOME,"beds"],2)
	for field in ["line","loaded","badge","mule","velocity","job","position","extra","runs","wait","forward"]:
		reject(record,["state","carriers",0,field],null)
	reject(record,["state","carriers",0,"wait"],-2)
	reject(record,["state","carriers",0,"velocity"],NAN)
	reject(record,["state","carriers",0,"badge"],s.badges)
	var first: int = s.freight.keys().front()
	for field in ["path","runner","cursor","good","aboard","from","to"]:
		reject(record,["state","freight",first,field],null)
	reject(record,["state","freight",first,"runner"],-5)
	reject(record,["state","guards",0,"path"],["bad",1,G.HOME])
	reject(record,["state","wear"],{town.sections.owner.keys().front():NAN})
	reject(record,["state","seed"],null)
	reject(record,["state","sites",G.HOME],null)
	reject(record,["state","opponent","sites",G.HOME,"ready"],null)
	reject(record,["state","roads"],{"invalid":false})
	reject(record,["state","carriers"],[{"good":"log","aboard":false}])
	assert(checks==55)
	print("PASS %d malformed snapshots rejected before restoring either town" % checks)
	quit()
