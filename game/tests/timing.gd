extends SceneTree

const Growth = preload("growth.gd")
const Town = preload("../core/voyage.gd")
const Saves = preload("../storage/saves.gd")
func _init() -> void:
	var town := Town.new()
	town.begin(144,"race")
	for i in 4620:
		town.advance()
	Growth.expand(town)
	var normal := []
	var dispatch := []
	for i in 2000:
		var start := Time.get_ticks_usec()
		town.advance()
		var us := Time.get_ticks_usec()-start
		if town.s.tick%5 == 0:
			dispatch.append(us)
		else:
			normal.append(us)
	for series in [normal,dispatch]:
		series.sort()
		var label := "Dispatch" if series.size() == dispatch.size() else "Regular"
		var mean: float = series.reduce(func(a,b):return a+b)/float(series.size())
		print("%s  ·  %.1f µs mean  ·  %d µs p95  ·  %d µs max" % [label,mean,series[floori(series.size()*0.95)],series[-1]])
	print("State ",Saves.new().digest(var_to_bytes(town.s)).hex_encode())
	quit()
