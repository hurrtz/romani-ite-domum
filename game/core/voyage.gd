extends "charter.gd"

const Lanterns = preload("lanterns.gd")
const Guild = preload("guild.gd")
const Invasion=preload("invasion.gd")
const Army=preload("army.gd")
const MODES := {"battle":"Land battle", "village":"Guided village", "shore":"Bare shore", "race":"Harbour race"}
var rival

# Campaigns can specify an established district. The Free play map
# preview and Set sail both use this single, independent opening.
func begin_free(world_seed: int, mode: String, culture := 0, options := Options.STANDARD, opponents:=Frontier.DEFAULT) -> void:
	options=options.duplicate()
	options.erase("opponents")
	if mode=="battle":
		if not Frontier.valid(opponents):opponents=Frontier.DEFAULT
		options.opponents=opponents.size()
	start_at_hall(world_seed,culture,options,mode=="shore")
	s.mode=mode
	rival=null
	if mode=="battle":
		s.orders_of_battle=opponents.duplicate(true)
		s.foes=[]
		s.defeated=[]
		for order in Frontier.draw(opponents,culture):
			var army:=Army.new()
			army.settle(s,rivals.size()+1,order)
			rivals.append(army)
			s.foes.append(army.s)
		update_borders(true)
	if mode=="race":
		rival=Guild.new()
		rival.start_at_hall(world_seed,culture,options,false)
		rival.s.mode="guild"
		s.opponent=rival.s

func begin(world_seed: int, mode: String, culture := 0, options := Options.STANDARD, original:=false) -> void:
	start(world_seed,culture,options,original)
	s.mode = mode
	rival = null
	if mode == "shore":
		s.sites.clear()
		s.earth.clear()
		s.erase("people")
		s.roads.clear()
		s.links.clear()
		s.markers.clear()
		s.carriers.clear()
		s.freight.clear()
		s.serial=0
		s.badges=0
		s.erase("turns")
		s.erase("shares")
		s.erase("last_supplier")
		s.erase("next_collection")
		put(G.HOME,"hall",true,true,G.SIDE)
		founding_homes(true)
		Harbours.start(s)
		Wildlife.start(s)
		Options.fund(s,G.HOME,true)
		reindex()
	elif mode == "race":
		rival = Guild.new()
		rival.begin(world_seed,culture,options,original)
		s.opponent = rival.s

func restore(state: Dictionary) -> void:
	excluded={}
	enemies={}
	forts={}
	rivals=[]
	sea_chart=PackedByteArray()
	s = state
	uncover()
	s.mode = s.get("mode","village")
	var land:=held(s)
	reindex()
	rival = null
	if s.get("mode")=="battle":
		keep(self,land)
		for record in s.foes:
			var army:=Army.new()
			army.s=record
			army.uncover()
			Frontier.bind(record,s)
			land=held(record)
			army.reindex()
			keep(army,land)
			rivals.append(army)
		update_borders(true)
	if s.mode == "race":
		rival = Guild.new()
		rival.s = s.opponent
		rival.uncover()
		rival.reindex()

# Between two equally near towns a point stays with the one who had it, so
# the land of each belongs to the record.
static func held(record:Dictionary) -> Dictionary:
	if record.has("domain"):return record.domain
	var land:={}
	for n in record.get("held",[]):land[n]=true
	record.erase("held")
	return land

static func keep(town,land:Dictionary) -> void:
	town.territory=land
	town.s.domain=land

func update_borders(force:=false) -> void:
	var players:=[self]+rivals
	if force or players.any(func(t):return t.counted!=t.revision):Frontier.reconcile(players)

# The player gives up. Their town burns, and the others go on.
func surrender() -> String:
	if not rivals or s.has("lost"):return "There is nobody to give up to"
	Downfall.fall(self,self,[self]+rivals)
	Invasion.alarm([self]+rivals)
	notice("Town",G.home(s),"You have given up. The town burns.","lost")
	return ""

func advance() -> void:
	if s.has("siege"):
		if s.siege.stage=="duel":
			Siege.fight(self)
			return
		super.advance()
		rival.advance()
		Siege.recover(self)
		return
	var result := winner()
	super.advance()
	if s.get("mode")=="battle":
		var players:=[self]+rivals
		for army in rivals:army.advance()
		for army in rivals:
			army.think(players)
		update_borders()
		for army in rivals:Invasion.raid(army,players)
		Catapult.across(players)
		for town in players.duplicate():
			if town in players:Invasion.tick(self,town,players)
		Invasion.alarm(players)
		Wildlife.sweep(s)
		update_borders()
	if s.has("campaign"):
		Lanterns.Gate.watch(self)
		Lanterns.Cairn.watch(self)
	if rival:
		rival.advance()
		if result == "" and winner() != "":
			var draw := winner()=="A draw"
			notice("Town",G.HOME,"The harbour race ends in a draw." if draw else winner()+" has won the harbour race.","tie" if draw else "won" if s.ribbon else "lost")

func winner() -> String:
	if s.has("lost"):return "Your Hall fell"
	if s.has("foes") and not rivals:return "You won"
	if not rival:
		return ""
	if s.has("siege"):
		if s.siege.stage=="duel":return ""
		return "You won" if Siege.won(s) else "Gullhaven won"
	var ours: int = s.get("finished_tick",-1)
	var theirs: int = rival.s.get("finished_tick",-1)
	if ours < 0 and theirs < 0:
		return ""
	if ours == theirs:
		return "A draw"
	if theirs < 0 or (ours >= 0 and ours < theirs):
		return "You won"
	return "Gullhaven won"
