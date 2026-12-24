extends SceneTree

# The advanced settings of a new island: what each one changes, that the
# usual ones change nothing, and that a save keeps them.
const Town=preload("voyage.gd")
const Climate=preload("climate.gd")
const Mettle=preload("mettle.gd")
const Shift=preload("../tests/shift.gd")
const Disk=preload("../storage/saves.gd")
const G=Town.G
const Options=Town.Options
const War=Town.Invasion
const Year=Climate.Calendar
const Air=Climate.Air

func open(settings:={},mode:="village",opponents:=[],land:=0) -> RefCounted:
	var options:Dictionary=Options.STANDARD.merged({"seasons":true})
	if land:options.landscape=land
	for key in settings:Options.choose(options,key,settings[key])
	var town:=Town.new()
	town.begin_free(144,mode,0,options,opponents if opponents else Town.Frontier.DEFAULT)
	return town

func valid(state:Dictionary) -> bool:
	return Disk.new().valid({"version":Disk.VERSION,"state":state,"center":Vector2.ZERO,"zoom":1.})

func again(town) -> RefCounted:
	var record:={"version":Disk.VERSION,"state":town.s,"center":Vector2.ZERO,"zoom":1.}
	var data:Dictionary=bytes_to_var(var_to_bytes(Disk.Battle.pack(record)))
	assert(Disk.Battle.unpack(data.state) and Disk.new().valid(data))
	var copy:=Town.new()
	copy.restore(data.state)
	return copy

func choices() -> void:
	assert(Options.USUAL.keys()==Options.CHOICES.keys())
	var plain:Dictionary=Options.STANDARD.merged({"seasons":true})
	for key in Options.USUAL:
		for n in Options.CHOICES[key].size():
			var options:=plain.duplicate()
			Options.choose(options,key,n)
			assert(Options.valid(options) and Options.pick(options,key)==n,str([key,n]))
			assert(Options.changed(options)==int(n!=Options.USUAL[key]) and options.has("seasons")==(key!="severity" or n>0))
			Options.choose(options,key,Options.USUAL[key])
			assert(options==plain)
		for wrong in [-1,Options.CHOICES[key].size(),1.,"1",true,null,Options.USUAL[key]]:
			assert(not Options.valid(plain.merged({key:wrong})),str([key,wrong]))
	# Islands from before there was a choice.
	assert(Options.valid(Options.STANDARD) and Options.pick(Options.STANDARD,"severity")==0 and Options.pick(plain,"severity")==2)
	assert(not Options.valid(Options.STANDARD.merged({"severity":3})) and not Options.valid(plain.merged({"severity":0})) and not Options.valid(plain.merged({"moon":1})))

func seasons() -> void:
	for opening in 4:
		for span in 3:
			var town=open({"opening":opening,"span":span})
			var year:=Climate.year(town.s)
			var spell:int=[750,1500,3000][span]
			assert(Climate.lasting(town.s)==spell and year==Vector3i(0,2*opening,1<<span))
			for k in 20:
				for tick in [k*spell,(k+1)*spell-1]:
					town.s.tick=tick
					var now:=2*opening+k
					assert(Climate.spell(town.s)==now and town.season()==now/2%4)
					assert(Climate.air(town.s)==Year.air_on(0,now) and Year.air_at(year,tick/10.)==Year.air_on(0,now))
	# With seasons only to look at, they still begin and last as chosen.
	var quiet=open({"opening":3,"span":0,"severity":0})
	assert(quiet.season()==3 and Climate.air(quiet.s)==Air.MILD and Year.frozen(144,0,Climate.year(quiet.s)))
	quiet.s.tick=1500
	assert(quiet.season()==0)
	# Only an island opened in the season before is told half a season ahead.
	for row in [[0,1,4,"in 15 minutes"],[2,1,1,"in 8 minutes"],[1,2,2,"in 30 minutes"]]:
		var town=open({"opening":row[0],"span":row[1]})
		Shift.fit(town,"saw",G.STEPS[0])
		var letters:=[]
		for k in range(1,8):
			town.s.tick=k*Climate.lasting(town.s)
			town.notices.clear()
			Climate.advance(town)
			for note in town.notices:
				if note.text.begins_with("Winter"):letters.append([k,note.text])
		assert(letters.size()==1 and letters[0][0]==row[2] and letters[0][1].contains("Winter comes "+row[3]),str([row,letters]))

func severity() -> void:
	for row in [[0,1.,""],[1,.75,"a quarter slower"],[2,.5,"half speed"],[3,.25,"quarter speed"]]:
		var town=open({"opening":3,"severity":row[0]})
		var cell:=Shift.fit(town,"saw",G.STEPS[0])
		Climate.refresh(town)
		assert(Climate.comfort(town,cell,"saw")==row[1])
		assert(Climate.hardship(town,cell)==("Too cold: "+row[2] if row[2] else ""))

func map() -> void:
	var foe:=[{"level":2,"culture":2}]
	var usual=open({},"battle",foe)
	var known=open({"map":1},"battle",foe)
	var bright=open({"map":2},"battle",foe)
	var hall:int=usual.rivals[0].s.home
	assert(not usual.charted(hall) and known.charted(hall) and not known.sees(hall) and bright.sees(hall) and bright.charted(hall))
	assert(known.s.land.keys().all(known.charted) and not known.charted(G.at(-60,0)) and Town.Vision.valid(known.s))
	# The opponents know no more of the land, but see as much where all do.
	assert(known.rivals[0].s.sight==usual.rivals[0].s.sight and not known.rivals[0].sees(G.HOME) and bright.rivals[0].sees(G.HOME))
	# Old knowledge fades to what a chart shows.
	for i in 130:known.advance()
	assert(is_equal_approx(Town.Vision.light(known.s,hall),.38) and Town.Vision.light(known.s,G.HOME)==1.)
	for town in [known,bright]:
		var copy=again(town)
		assert(copy.charted(hall) and copy.sees(hall)==town.sees(hall) and copy.rivals[0].sees(G.HOME)==town.rivals[0].sees(G.HOME))
	# The playtest key goes back to what the island allows.
	bright.uncover(false)
	usual.uncover(true)
	assert(bright.revealed and usual.revealed)
	usual.uncover()
	assert(not usual.revealed)
	# Villages stand in the open, treasure stays hidden, and no letters come.
	var free=open({"map":2})
	for place in free.s.landmarks.values():assert((place.found>=0)==(place.id>=Town.Landmarks.CULTURE))
	assert(free.notices.is_empty() and valid(free.s))
	assert(open({"map":1}).s.landmarks.values().all(func(place):return place.found<0))

func mines() -> void:
	for endless in [0,1]:
		var town=open({"mines":endless})
		var kind:="coalpit"
		var pit:=-1
		for cell in town.veins:
			if town.Geology.left(town.s,cell,kind)>=2:
				pit=cell
				break
		town.s.sites[pit]={"kind":kind}
		var before:int=town.Geology.left(town.s,pit)
		for i in 200:
			if town.Geology.left(town.s,pit):town.Geology.extract(town,pit)
		assert(town.Geology.left(town.s,pit)==(before if endless else 0) and town.notices.size()==1-endless)

func soldiers() -> void:
	for n in 3:
		var town=open({"guards":n},"battle",[{"level":0,"culture":4}])
		for side in [town,town.rivals[0]]:
			assert(side.s.guards.size()==[20,46,92][n])
			assert(town.Residents.helpers(side.s,G.home(side.s))==52)
		for i in 60:town.advance()
		assert(again(town).s.guards==town.s.guards)
	# A race gives both towns the same.
	var race=open({"guards":0},"race")
	assert(race.s.guards.size()==20 and race.rival.s.guards.size()==20)
	# Romans in winter against Vikings, in whatever terrain.
	for n in 2:
		var town=open({"opening":3,"fight":n})
		assert((Mettle.odds(town.s,G.HOME,0,2,false)==500)==(n==1) and Mettle.reasons(town.s,G.HOME,[0],[2],false).is_empty()==(n==1))
		assert(Mettle.post(town.s,G.HOME,0).is_empty() or n==0)

func peace() -> void:
	for level in 3:
		for row in [[0,0],[1,[9000,6000,3600][level]],[2,12000],[3,24000]]:
			assert(War.peace({"level":level,"options":Options.STANDARD.merged({"truce":row[0]}) if row[0]!=1 else Options.STANDARD})==row[1])
	# Nobody at home and the enemy at the border: they come as soon as they may.
	for row in [[0,20,true],[2,11980,false],[2,12020,true],[4,2000000,false]]:
		var town=open({"truce":row[0],"map":2},"battle",[{"level":2,"culture":2}])
		var army=town.rivals[0]
		for g in town.s.guards:War.Clash.slay(town,g)
		var from:int=row[1]-(row[1]%16)+3
		for t in [town,army]:t.s.tick=from
		War.raid(army,[town,army])
		var ready:bool=army.s.has("regroup")
		assert(ready==row[2],str([row,army.s.get("regroup")]))

func _init() -> void:
	choices()
	seasons()
	severity()
	map()
	mines()
	soldiers()
	peace()
	print("PASS eight settings, the usual ones as before, first season and length, strength, known and open maps, endless mines, soldiers, peace and saves")
	quit()
