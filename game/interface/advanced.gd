extends RefCounted

# The second page of New island: settings most players leave alone. What
# they do is decided in core/island_options.gd and where each one is used.
const Sim:=preload("../core/voyage.gd")
const Options:=Sim.Options
const Climate:=preload("../core/climate.gd")
const Air:=Climate.Air

const GROUPS:=[["Time and weather",["opening","span","severity"]],["Island",["map","mines","research"]],["Soldiers and opponents",["guards","fight","truce"]]]
const NAMES:={"opening":"First season","span":"Length of a season","severity":"Cold and heat","map":"Map","mines":"Mines","research":"Research",
	"guards":"Soldiers at the start","fight":"Ground and weather","truce":"First attack"}
const HINTS:={
	"opening":["Winter comes after summer and autumn.","The first summer has no heatwave.","Winter is next.","The town begins in the snow."],
	"span":["A year takes half an hour.","A year takes one hour.","A year takes two hours. Winters need twice the fuel."],
	"severity":["Snow and sunshine change nothing.","Whoever is too cold or too hot works a quarter slower.","Whoever is too cold or too hot works at half speed.",
		"Whoever is too cold or too hot works at a quarter of the speed."],
	"map":["Only what your people have seen is on the map.","The island is on the map. What others do there is not.","You see the whole island and everybody on it. So do your opponents."],
	"mines":["Ore, coal, gold and granite in a mountain are used up.","A mine with food always finds something. A mountain without ore stays empty."],
	"research":["Every town can study in an academy. You study what the campaign has opened, your opponents all of theirs.","No academies on this island."],
	"guards":["A small watch for each town.","As in Settlers II.","Twice as many for each town."],
	"fight":["Every people has its own ground and weather.","Ground and weather do not count, as in Settlers II."],
	"truce":["Opponents attack as soon as they can.","Easy waits 45 minutes, Medium 30 and Hard 18.","Opponents leave everybody alone for an hour.",
		"Opponents leave everybody alone for two hours.","Opponents never attack. You still can."]
}
const PACE:=["","a quarter slower","at half speed","at quarter speed"]

static func draw(page,on) -> void:
	var options:Dictionary=page.game.next_options
	var y:=0.
	for group in GROUPS:
		on.write(group[0],page.at(0,0).x,page.at(0,y+18).y,17,on.INK,on.display)
		y+=28.
		for key in group[1]:
			var open:bool=key!="truce" or page.game.next_mode=="battle"
			on.write(NAMES[key],page.at(0,0).x,page.at(0,y+21).y,16,on.DIM if open else on.LOW,on.heavy)
			var names:Array=Options.CHOICES[key]
			var step:float=(page.box.size.x-206.)/names.size()
			for n in names.size():
				on.button(page.area(210+n*step,y,step-4,32),names[n],".advance/%s/%d"%[key,n],Options.pick(options,key)==n,
					HINTS[key][n] if open else "Only in a Land battle",open,15)
			y+=41.
		y+=9.
	on.write(outlook(page.preview.s),page.at(0,0).x,page.at(0,490).y,15,on.INK)

# What the calendar has in store, from the settings and the landscape.
static func outlook(s:Dictionary) -> String:
	if not Climate.on(s):return "Winter and summer look different, and nobody minds."
	var year:=Climate.year(s)
	var begins:={}
	for spell in range(year.y,year.y+2*Climate.Calendar.SPELLS):
		var air:=Climate.air_on(year.x,spell)
		if air and not begins.has(air):begins[air]=roundi((spell-year.y)*Climate.lasting(s)*Climate.Calendar.REAL_SECONDS/Climate.Calendar.HZ/60.)
	if not begins.has(Air.COLD):return "This land has no winter. The first heatwave comes after %d minutes."%begins[Air.HOT]
	if begins[Air.COLD]:return "The first winter comes after %d minutes."%begins[Air.COLD]
	return "It is winter from the start. People work %s until a bathhouse near them is heated."%PACE[Climate.severity(s)]
