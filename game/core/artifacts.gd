extends RefCounted

# What the player has brought home from the campaign for good. Each of the
# five chapters gives a keepsake when its gate opens and hides a buried find
# (cairn.gd). Up to three go along to an island and stand beside its Hall
# (s.artifacts, only there when something was taken along). Which ones the
# player owns is kept outside the island (storage/treasury.gd). Opponents
# have none.
const G=preload("grid.gd")
enum {LANTERN,JUNIPER,SEAL,GLASS,PENNANT,GROMA,SUNSTONE,SCALES,SPOON,CARNYX}
# The keepsakes come first, in the order of the chapters, then their finds.
const CHAPTERS:=5
const CARRY:=3
const NAMES:=["Keeper’s lantern","Juniper sprig","Envoy’s seal","Festival glass","Skylark pennant",
	"Groma","Sunstone","Gold scales","South-pointing spoon","Carnyx"]
const DEEDS:=[
	"The land within 30 points of the Hall is known from the start.",
	"The Hall keeps everybody within nine points warm in winter and cool in the heat.",
	"Villages join for half the gifts.",
	"Feasts and banquets last twice as long.",
	"The first harbour opens with a finished ship.",
	"Plots are levelled twice as fast.",
	"Scouts see six points far instead of three.",
	"Every fourth bar of gold gives two coins.",
	"Ore inside the border is known without a geologist.",
	"Help for an attacked garrison comes from 21 points away instead of 14."
]
const STORIES:=[
	"Livia carried it up to the light every evening.",
	"Edda cut it on the day the frost ran off the stones.",
	"Binta’s word opens doors on every coast.",
	"Mei blew it for the fair, in the colours of four families.",
	"It flew from the first ship that dared the strait.",
	"The cross with four plumb lines, with which Roman surveyors laid out their towns.",
	"A clear stone that shows Norse sailors the sun behind clouds.",
	"The balance of a gold trader from the desert road.",
	"A spoon of lodestone on a bronze plate. Its handle always turns to the south.",
	"The war horn of the Celts, with the head of a boar. It carries across three valleys."
]
# How far the lantern shows the land, the scouts see and help sets out.
const CHART:=30
const SCOUTS:=6
const AID:=21
const HASTE:=2.
const LASTING:=2

static func has(s:Dictionary,id:int) -> bool:
	return s.has("artifacts") and id in s.artifacts

static func find(port:int) -> int:
	return CHAPTERS+port

static func buried(id:int) -> bool:
	return id>=CHAPTERS

static func chapter(id:int) -> int:
	return id%CHAPTERS

# On the first day, before anything else happens.
static func bring(town,ids:Array) -> void:
	if not ids:return
	var s:Dictionary=town.s
	assert(not s.has("artifacts") and s.tick==0)
	s.artifacts=ids.slice(0,CARRY)
	if LANTERN in s.artifacts:
		for n in G.within(G.home(s),CHART):
			if not s.sight.has(n):s.sight[n]=s.tick
	town.update_sight()

# Every fourth bar gives two coins, whichever mint strikes them: five coins
# from four bars.
static func struck(s:Dictionary,goods:Dictionary) -> Dictionary:
	if not goods.has("coin") or not has(s,SCALES) or s.made.get("coin",0)%5!=3:return goods
	var more:=goods.duplicate()
	more.coin+=1
	return more

static func valid(s:Dictionary) -> bool:
	if s.has("pennant") and (not s.pennant is int or s.pennant<0 or s.pennant>s.tick or not has(s,PENNANT)):return false
	if not s.has("artifacts"):return true
	if s.get("mode") in ["army","guild"] or not s.artifacts is Array or not s.artifacts or s.artifacts.size()>CARRY:return false
	for id in s.artifacts:
		if not id is int or id<0 or id>=NAMES.size() or s.artifacts.count(id)>1:return false
	return true
