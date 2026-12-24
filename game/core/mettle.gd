extends RefCounted

# How hard a soldier strikes, in quarters: the weather and the ground each
# add or take one. Hits, ranks and wounds stay as in Settlers II (clash.gd).
const Climate:=preload("climate.gd")
const Footing:=preload("footing.gd")
const Communities:=Climate.Communities
const Options:=preload("island_options.gd")
const FULL:=Climate.VIGOUR
# Whatever comes together, the stronger side lands at most three blows to two.
# Between equal ranks the weaker one then still wins about one duel in four.
const MOST:=600
# No place in particular: a contest between two islands.
const NOWHERE:=-1

static func strength(now:int,ground:int,culture:int,sheltered:bool) -> int:
	return Climate.vigour(now,culture,sheltered)+(Footing.suits(culture,ground) if ground>=0 else 0)

# On an island where all fight alike, neither ground nor weather counts.
static func alike(s:Dictionary) -> bool:
	return Options.pick(s.get("options",{}),"fight")==1

static func ground(s:Dictionary,cell:int) -> int:
	return Footing.at(s,cell) if cell!=NOWHERE and not alike(s) else NOWHERE

static func air(s:Dictionary) -> Climate.Air:
	return Climate.Air.MILD if alike(s) else Climate.air(s)

# → how many blows in a thousand the first of the two lands.
static func portion(one:float,two:float) -> int:
	return clampi(roundi(1000.*one/(one+two)),1000-MOST,MOST)

# Attackers stand in the open; defenders are spared the weather when their
# gate lies near a working bathhouse. The ground is the same for both.
static func odds(s:Dictionary,cell:int,attacker:int,defender:int,sheltered:bool) -> int:
	var now:=air(s)
	var place:=ground(s,cell)
	return portion(strength(now,place,attacker,false),strength(now,place,defender,sheltered))

# The peoples of a crew, one entry for each soldier.
static func peoples(s:Dictionary,ids:Array) -> Array:
	return ids.map(func(id):return s.guards[id].get("origin",s.culture))

static func average(cultures:Array,strike:Callable) -> float:
	return cultures.reduce(func(sum,c):return sum+strike.call(c),0)/float(cultures.size()) if cultures else float(FULL)

# The same for whole crews, to judge an attack beforehand.
static func share(s:Dictionary,cell:int,ours:Array,theirs:Array,sheltered:bool) -> int:
	var now:=air(s)
	var place:=ground(s,cell)
	return portion(average(ours,func(c):return strength(now,place,c,false)),average(theirs,func(c):return strength(now,place,c,sheltered)))

# The reasons in words, for whoever is about to attack: one line for the
# weather and one for the ground, as far as they matter to either side.
static func reasons(s:Dictionary,cell:int,ours:Array,theirs:Array,sheltered:bool) -> Array:
	var now:=air(s)
	var place:=ground(s,cell)
	var list:=[]
	if now:list.append(["Cold" if now==Climate.Air.COLD else "Heat",average(ours,func(c):return Climate.vigour(now,c,false)),average(theirs,func(c):return Climate.vigour(now,c,sheltered))])
	if place>=0:list.append([Footing.NAMES[place],average(ours,func(c):return FULL+Footing.suits(c,place)),average(theirs,func(c):return FULL+Footing.suits(c,place))])
	return list.filter(func(row):return row[1]!=FULL or row[2]!=FULL).map(func(row):return "%s: yours %s, theirs %s"%[row[0],percent(row[1]),percent(row[2])])

static func percent(strike:float) -> String:
	var points:=roundi(100.*strike/FULL-100.)
	return "+%d%%"%points if points>0 else "−%d%%"%-points if points<0 else "as usual"

# What a place means for one's own soldiers, empty when nothing.
static func post(s:Dictionary,cell:int,culture:int) -> String:
	var place:=ground(s,cell)
	var suits:=Footing.suits(culture,place)
	return "%s: your soldiers %s"%[Footing.NAMES[place],percent(FULL+suits)] if suits else ""

static func weak(s:Dictionary,cell:int,culture:int) -> bool:
	return Footing.suits(culture,ground(s,cell))<0

# What a people's soldiers are like, in one sentence.
static func portrait(culture:int) -> String:
	var strong:Array=Communities.STRONG[culture].map(func(g):return Footing.WHERE[g])
	var weak:Array=Communities.WEAK[culture].map(func(g):return Footing.WHERE[g])
	for season in [[Communities.COLD,"in winter"],[Communities.HEAT,"in a heatwave"]]:
		if season[0][culture]>0:strong.append(season[1])
		if season[0][culture]<0:weak.append(season[1])
	return "Soldiers strong %s, weak %s."%[" and ".join(strong)," and ".join(weak)]
