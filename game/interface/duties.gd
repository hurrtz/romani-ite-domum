extends RefCounted

const Roster = preload("crewbook.gd")
const Plot = preload("../view/construction.gd")
const Workers = preload("../view/workers.gd")
const Workshop = preload("../view/workshop.gd")
const Fleet = preload("../view/fleet.gd")
const Book = preload("../core/catalog.gd")

# Each entry follows a particular worker in the order of the workshop
# roster. A number is the start of the next gesture, in fractions of a batch.
const SHIFTS := {
	"reedbed":[["Cutting the reeds",0.53,"Binding the stalks",0.83,"Lifting the bundle"]],
	"papermill":[["Dipping the mould",0.42,"Draining the pulp",0.69,"Laying out the sheets"],["Soaking the reeds",0.22,"Beating pulp",0.62,"Turning the press"]],
	"inkworks":[["Pouring in the oil",0.2,"Grinding charcoal",0.76,"Filling the inkwell"]],
	"printer":[["Inking the type",0.35,"Pulling the press",0.76,"Lifting the print"],["Setting letters",0.35,"Laying the paper",0.76,"Stacking prints"]],
	"bindery":[["Folding the pages",0.37,"Stitching the spine",0.78,"Closing the cover"]],
	"dyeplot":[["Loosening the soil",0.47,"Digging up madder",0.8,"Bundling the roots"]],
	"dyer":[["Stirring the dye",0.61,"Lifting the cloth"],["Dipping the cloth",0.51,"Rinsing the dye",0.82,"Hanging it to dry"]],
	"tailor":[["Cutting the wool",0.28,"Sewing the lining",0.8,"Hanging up the coat"]],
	"loft":[["Cutting long strips",0.19,"Sewing the pennant",0.68,"Hoisting the pennant"]],
	"copperpit":[["Breaking the rock",0.49,"Loading the bucket",0.74,"Hauling up the ore"]],
	"smeltery":[["Charging the furnace",0.36,"Lifting the crucible",0.59,"Pouring copper"],["Lining up the moulds",0.59,"Holding the mould",0.81,"Lifting a copper bar"]],
	"compassmaker":[["Shaping the case",0.34,"Magnetising the needle",0.72,"Fitting the glass"]],
	"chartroom":[["Measuring the coast",0.62,"Plotting a course"],["Drawing islands",0.62,"Marking the shoals",0.85,"Rolling the chart"]],
	"pastryshop":[["Mixing the filling",0.26,"Slicing the apples",0.56,"Baking the tarts",0.83,"Drawing out a tart"]],
	"pavilion":[["Receiving the guests",0.29,"Serving the table",0.69,"Leading the toast"],["Tuning the lute",0.15,"Playing a dance",0.82,"Playing the last verse"]],
	"lodge":[["Looking for timber"]],
	"lookout":[["Watching the horizon"]],
	"shieldmaker":[["Shaping the boards",.26,"Binding the rim",.79,"Fitting the boss"]],
	"swordsmith":[["Heating the billet",.25,"Hammering the blade",.79,"Quenching the sword"]],
	"armourer":[["Linking the mail",.42,"Riveting the rings",.79,"Shaping the helmet"]],
	"cordwainer":[["Cutting the leather",.3,"Stitching the uppers",.79,"Fitting the soles"]],
	"bowyer":[["Trimming the stave",.31,"Bending the bow",.79,"Fitting the string"]],
	"toolwright":[["Splitting the timber",.28,"Shaving the wood",.79,"Finishing the piece"]],
	"forester":[["Checking the nursery"]],
	"hunter":[["Watching for game"]],
	"store":[["Checking the stores"]],
	"saw":[["Feeding the log",.2,"Sawing boards",.77,"Stacking boards"],
		["Setting the carriage",.2,"Drawing the saw",.77,"Lifting the boards"]],
	"brew":[["Pouring in the grain",.176,"Stirring the mash",.768,"Drawing the ale"],
		["Tending the fire",.57,"Setting out mugs",.69,"Collecting the ale"]],
	"tanner":[["Soaking the hide",.25,"Stretching the hide",.36,"Scraping the hide",.79,"Rolling the leather",.884,"Carrying the roll"],
		["Working at the bath",.25,"Pulling the hide taut",.79,"Rolling the leather",.884,"Lifting the roll"]],
	"sandpit":[["Shovelling sand",.85,"Lifting the basket"],["Sifting sand",.85,"Lifting the basket"]],
	"olive":[["Watering the tree",.2,"Shaking the branches",.75,"Gathering olives"],["Setting the net",.2,"Catching olives",.75,"Filling the basket"]],
	"oil":[["Tipping in olives",.35,"Turning the mill"],["Setting the jar",.35,"Turning the mill",.62,"Filling the jar",.82,"Carrying the oil"]],
	"curer":[["Slicing three portions",.185,"Salting the meat",.41,"Tying the portion",.61,"Hanging it to cure",.81,"Returning to the table"]],
	"butcher":[["Chopping the joints",.185,"Trimming the cuts",.41,"Tying the joint",.61,"Hanging it on a hook",.81,"Returning to the block"]],
	"glassworks":[["Gathering hot glass",.21,"Blowing the glass",.46,"Rolling the glass",.68,"Clearing the pipe"],["Preparing the file",.3,"Steadying the glass",.51,"Smoothing the glass",.7,"Racking the pane"]],
	"fitter":[["Taking the hot iron",.24,"Hammering the strap",.58,"Quenching the iron",.71,"Stacking fittings",.81,"Returning to the forge"],["Pumping the bellows"]],
	"joiner":[["Sawing the planks",.256,"Holding the board",.417,"Fitting the chair",.72,"Lifting the chair",.867,"Returning to the bench"],
		["Steadying the wood",.256,"Planing the board",.417,"Joining the pieces",.72,"Lifting the chair",.867,"Returning to the bench"]],
	"cooper":[["Planing the staves",.155,"Setting the staves",.547,"Closing the cask",.72,"Lifting the cask",.867,"Returning to the bench"],
		["Gathering the staves",.155,"Driving the hoops",.547,"Fitting the lid",.72,"Lifting the cask",.867,"Returning to the bench"]],
	"saddler":[["Laying out leather",.146,"Sewing the collar",.5,"Fitting the buckles",.648,"Hanging the collar",.82,"Returning to the form"]],
	"quartermaster":[["Packing cured meat",.23,"Packing bread",.46,"Binding provisions",.696,"Lifting the pack",.818,"Returning to the table"],
		["Measuring oil",.44,"Pouring the oil",.6,"Folding the bag",.696,"Lifting the pack",.818,"Returning to the table"]],
	"stall":[["Counting stock",.27,"Serving a customer",.51,"Stowing the goods"],["Tying the parcels",.38,"Checking the load",.51,"Clearing the way"]],
	"factor":[["Weighing goods",.71,"Stamping the order",.82,"Handing over goods"],["Counting the loads",.71,"Checking the papers",.82,"Collecting payment"]],
	"quarry":[["Walking to the rock",.3125,"Splitting the rock",.6875,"Carrying stone"]],
	"farm":[["Walking to the field",.13,"Sowing the wheat",.31,"Watering shoots",.555,"Harvesting wheat",.78,"Binding a sheaf",.845,"Carrying the sheaf"]],
	"mill":[["Bringing in grain",.75,"Carrying flour"],["Hauling grain sacks",.63,"Stacking flour sacks"]],
	"oven":[["Tending the oven",.35,"Drawing out bread"]],
	"pier":[["Boarding the rowing boat",.1,"Rowing out",.35,"Casting the line",.66,"Rowing home",.9,"Carrying fish"]],
	"fold":[["Walking to the flock",.27,"Shearing a sheep",.76,"Carrying the wool"]],
	"loom":[["Passing the shuttle"],["Spinning yarn"]],
	"wharf":[["Guiding the cargo"],["Working the winch"]],
	"yard":[["Fitting the hull"],["Sawing the planks"],["Hoisting timber"]],
	"well":[["Winding up the bucket",.62,"Drawing water"]],
	"ranch":[["Filling the trough",.17,"Pouring grain",.31,"Tending the cow",.45,"Brushing the cow",.79,"Picking up a calf",.9,"Bringing out the calf"]],
	"stable":[["Filling the trough",.17,"Pouring grain",.29,"Brushing the donkey",.46,"Lifting the pack",.61,"Fastening the cinch",.69,"Taking the lead",.76,"Leading the donkey"]],
	"kiln":[["Feeding the kiln",.21,"Raking the coals",.52,"Filling the first basket",.68,"Filling the next basket",.84,"Filling the last basket"]],
	"mine":[["Winding up the skip",.26,"Tipping out the ore",.45,"Splitting the ore",.72,"Filling the basket",.86,"Lowering the skip"]],
	"foundry":[["Feeding the furnace",.17,"Smelting the ore",.32,"Lifting the crucible",.45,"Pouring the iron",.65,"Gripping the bar",.74,"Quenching the iron",.87,"Laying down the bar"],["Pumping the bellows",.54,"Banking the fire"]],
	"smith":[["Drawing out the iron",.2,"Holding the iron steady",.6,"Shaping the head",.74,"Checking the finish"],["Taking the sledge",.2,"Striking the iron",.62,"Checking the edge"]],
	"pan":[["Filling the trough",.1,"Washing the gravel",.36,"Rinsing the sieve",.55,"Checking the flakes",.74,"Taking out gold",.92,"Setting down gold"]],
	"mint":[["Heating the gold",.09,"Placing the blank",.31,"Setting the die",.42,"Striking the coin",.59,"Raising the lever",.73,"Collecting the coin"]],
	"apiary":[["Smoking the hive",.18,"Opening the hive",.25,"Lifting the comb",.5,"Filling a honey pot",.66,"Filling the second pot",.8,"Sealing the pots",.92,"Carrying honey"]],
	"pantry":[["Setting the spit",.13,"Smoking fish",.28,"Glazing with honey",.55,"Bringing fish to the board",.68,"Cutting portions",.79,"Wrapping three rations",.92,"Carrying provisions"]],
	"inn":[
		["Bringing a mug",.22,"Drawing ale",.53,"Setting down the ale",.69,"Calling the guests"],
		["Bringing the tray",.2,"Setting the table",.34,"Dipping into honey",.46,"Drizzling honey",.67,"Serving the feast"]
	],
	"market":[
		["Setting the blind",.23,"Showing the goods",.55,"Packing the sale",.81,"Reopening the stall"],
		["Opening the ledger",.17,"Recording the sale",.48,"Stamping the ledger",.68,"Checking deliveries"]
	],
	"barracks":[
		["Taking position",.11,"Bracing the shield",.79,"Ending the drill"],
		["Taking a sword",.1,"Sparring",.76,"Returning the sword",.86,"Joining the watch"]
	],
	"claypit":[["Digging wet clay",.70,"Shaping the block"]],
	"potter":[["Throwing the pot"]],
	"saltern":[["Raking sea salt"]],
	"dairy":[["Milking the cow"]],
	"cheese":[["Adding the salt",.27,"Stirring the curds"]],
	"orchard":[["Climbing the ladder",.28,"Picking apples",.72,"Climbing down"]],
	"press":[["Turning the screw",.45,"Filling a cider jug"]],
	"kitchen":[["Adding ingredients",.25,"Stirring the pot",.73,"Serving the meal"],["Preparing ingredients"]]
}

static func busy(kind: String, i: int, phase: float, stage:=0) -> String:
	if kind=="inn" and stage==1:
		if i and phase>=.34:return "Stirring the meals" if phase<.7 else "Serving the banquet"
		if not i and phase>=.22 and phase<.69:return "Drawing cider" if phase<.53 else "Setting down the cider"
	if kind=="yard" and stage==1:
		if i==1:return "Stepping the mast" if phase<.58 else "Raising the yards"
		if i==2:return "Hoisting spars" if phase<.5 else "Hoisting canvas"
		return "Guiding the spars" if phase<.5 else "Guiding the sails"
	if kind=="wharf" or (kind=="yard" and stage==2):
		if i==(1 if kind=="wharf" else 2):
			if phase<Fleet.Activity.Load.ARRIVE:return "Drawing out the cart"
			if phase>=Fleet.Activity.Load.DEPART:return "Returning the cart"
			return "Working the winch"
		if kind=="yard":return "Managing the tackle" if i else "Guiding the cargo"
	if kind=="pier" and phase>=Fleet.CAST_START and phase<=Fleet.CAST_END:
		return "Casting a line" if Fleet.fishing(phase)%16<8 else "Reeling in a fish"
	if kind in Workshop.Harvest.JOBS and not i:
		if phase<.12:
			return "Going to work" if not Book.RECIPES[kind].needs else "Bringing supplies"
		if phase>=.87:
			return "Carrying "+Book.GOODS[Book.RECIPES[kind].out].to_lower()
	if kind=="barracks" and stage==1:
		if i==0:return "Coaching the shots" if phase<.686 else "Collecting arrows" if phase<.875 else "Ending the drill"
		if phase>=.86:return "Joining the watch"
		return "Drawing the bow" if phase<.69 else "Returning the bow" if phase<.721 else "Waiting at the line"
	var actions: Array = SHIFTS[kind][i]
	if kind=="fitter" and phase>=.937:
		return "Banking the coals" if i else "Checking the fittings"
	if kind in ["curer","butcher"] and phase>=.41:
		if phase>=.936:return "Checking the portions" if kind=="curer" else "Laying the hide aside"
		phase=.41+fmod((phase-.41)*3.,.59)
	if kind in ["shieldmaker","swordsmith","armourer","cordwainer","bowyer","toolwright"]:
		phase=fmod(phase*Book.RECIPES[kind].units,1.) if phase<1. else 1.
	elif kind in ["fitter","quartermaster","joiner","cooper","saddler","mine","smith","mint","glassworks"]:
		phase=fmod(phase*(3 if kind in ["fitter","glassworks"] else 2),1) if phase<1 else 1.0
	for j in range(1,actions.size(),2):
		if phase<actions[j]:
			return actions[j-1]
	return actions.back()

static func builder(data: Dictionary, seat: int) -> String:
	if not data.progress:
		if data.grading:
			return "Levelling the soil" if not seat else "Waiting for level ground"
		return "Waiting for supplies" if data.supplied<1 else "Waiting for the crew"
	match seat:
		0,1:
			var section:=Plot.walls(data.kind,data.time-data.grade)
			if section.active<0:
				return "Fixing the timbers"
			var pose: int = section.active%96
			if pose<13:return "Taking hold of the frame"
			if pose<45:return "Raising the frame"
			if pose<76:return "Turning the frame"
			return "Seating the frame"
		2,3:
			var roof:=Plot.ascent(data,1 if seat==3 else -1)
			if roof.pose>=0:
				return "Climbing down" if roof.returning else "Climbing the ladder"
			if roof.up and seat==3 and data.stores.rig and data.rig.reach>=0:
				return "Receiving the load"
			return "Fitting the roof" if roof.up else "Fixing the braces"
		4: return "Working the winch" if data.stores.rig else "Standing by the winch"
		_: return "Dressing the stone"

static func task(town, cell: int, team: int, i: int, alpha: float) -> String:
	var b: Dictionary = town.s.sites[cell]
	var id:=Roster.resident(town.s,cell,i,team)
	if id<0:
		if b.paused: return "Paused"
		if not town.connected(cell): return "Waiting for a road"
		if b.has("lacking"): return "Needs "+town.Trades.LABELS[b.lacking].to_lower()
		if b.has("vacancy"): return "Waiting for staff"
		if not b.ready and i>0 and town.Blueprint.grading(b): return "After levelling"
		if not town.missing(cell).is_empty(): return "Awaiting supplies"
		return "Between shifts"
	var person: Dictionary=town.s.people[id]
	match person.phase:
		"fetch": return "Going to the Hall" if person.since<=town.s.tick else "Leaving home"
		"collect": return "Collecting "+town.Trades.LABELS[town.Trades.KIT[person.role]].to_lower()
		"out": return "On the way to work"
		"back": return "Walking home"
	if b.paused: return "Paused"
	if b.ready and b.kind=="barracks" and not town.Assignments.ready(b):return "Waiting for the next recruit" if not i else "Waiting for the instructor"
	if not town.Assignments.ready(b): return "Waiting for the crew"
	if team==Workers.BUILD:
		return builder(Plot.plan(town,cell,alpha),Roster.seat(b.kind,i))
	if b.has("harvest") or b.has("hunt") or b.has("tending"):
		return town.status(cell)
	if b.kind=="store":
		return "Checking a delivery" if Workshop.Porches.transfer(town,cell) else "Keeping stock"
	if b.progress<=0:
		if not town.missing(cell).is_empty():return "Waiting for supplies"
		if b.kind=="pavilion" and town.Fair.active(town.s,cell).get("stage")=="arriving":return "Welcoming visitors"
		if b.kind=="stall" and not b.sale.pair:return "Waiting for surplus" if b.sale.good else "Waiting for a listing"
		if b.kind=="factor" and b.order<0:return "Waiting for an order"
		if b.kind=="yard" and town.s.has("launch_tick") and not b.has("skiff_for"):return "Launch complete"
		if b.kind=="inn" and town.s.feast_until>town.s.tick:return "Serving guests"
		if b.kind in Book.RECIPES and town.rack_full(cell)!="":return "Waiting for pickup"
		if b.kind in ["hunter","forester","lodge","lookout"]:return busy(b.kind,i,0)
		return "Ready to work"
	var rate: float = town.rate(b.kind) if b.kind in Book.RECIPES else 1.0
	var stage:int=int(b.get("banquet",false)) if b.kind=="inn" else b.get("stage",0)
	if b.has("skiff_for"):stage=0
	if b.kind=="barracks":stage=int(b.get("weapon")=="longbow")
	return busy(b.kind,i,minf((b.progress+alpha*town.STEP*rate)/town.work_seconds(b),1.0),stage)
