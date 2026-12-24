extends RefCounted

const HZ := 10
const REAL_SECONDS := 3.
const DAY := 150.0
const HALF_DAY := DAY*.5
const BELL_DELAY := .4
const BELL_PERIOD := HALF_DAY*HZ
const FIRST_BELL := BELL_PERIOD+BELL_DELAY*HZ

# Every 122 seconds it rains for the last 22, or snows in winter.
const CYCLE := 122.
const STARTS := 100.

static func day(tick: int) -> int:
	return 1+floori(tick/(DAY*HZ))

# The weather is a function of the seed and the clock alone. Nothing of
# it is saved.
static func season_at(seconds: float, year := ALIKE) -> int:
	return floori(turn(year,seconds)/2.)%4

# The number of the present cycle and the seconds since it began.
static func cycle(island: int, seconds: float) -> Vector2:
	var t := seconds+island%45
	var n := floorf(t/CYCLE)
	return Vector2(n,t-n*CYCLE)

# ---- Cold and hot days (2026-12-24) --------------------------------------
# An island opened with seasons has a winter and heatwaves of its own land.
# Everybody else passes ALIKE: snow in winter and nothing more.
enum Air { MILD, COLD, HOT }
# A year has eight spells, two to a season from spring on. One lasts a day
# unless the island was opened with shorter or longer seasons. The first
# summer is mild everywhere, so the first test of a new town is its first
# winter.
const SPELLS := 8
const COLD_FROM := [6,5,SPELLS,6,6]
const HOT_FROM := [3,SPELLS,2,3,3]
const HOT_UNTIL := 4
# The year of an island: its landscape, or -1 where the weather is only to
# look at; the spells already over on the first morning; the half days in a
# spell.
const ALIKE := Vector3i(-1,0,2)

# Spells since the first morning of the first spring, begun or not.
static func turn(year: Vector3i, seconds: float) -> float:
	return year.y+seconds/(HALF_DAY*year.z)

static func air_on(land: int, spell: int) -> Air:
	var today := spell%SPELLS
	if today>=(COLD_FROM[land] if land>=0 else 6): return Air.COLD
	if land>=0 and spell>=SPELLS and today>=HOT_FROM[land] and today<HOT_UNTIL: return Air.HOT
	return Air.MILD

static func air_at(year: Vector3i, seconds: float) -> Air:
	return air_on(year.x,floori(turn(year,maxf(0.,seconds))))

# When a shower begins.
static func onset(island: int, number: int) -> float:
	return number*CYCLE+STARTS-island%45

# Not a drop falls in a heatwave.
static func dry(island: int, number: int, year := ALIKE) -> bool:
	if year.x<0: return false
	var start := onset(island,number)
	return air_at(year,start)==Air.HOT or air_at(year,start+CYCLE-STARTS)==Air.HOT

# How hard it rains or snows by the clock alone, before `abundance`.
static func downfall(island: int, seconds: float, year := ALIKE) -> float:
	var now := cycle(island,seconds)
	return 0. if dry(island,int(now.x),year) else falling(now.y)

static func falling(phase: float) -> float:
	return smoothstep(STARTS,STARTS+4.,phase)*(1.0-smoothstep(CYCLE-4.,CYCLE,phase))

static func abundance(island: int, number: int) -> float:
	return lerpf(.55,1.,(hash(Vector3i(island,number,71))&255)/255.)

# A shower that begins as rain ends as rain, even into the first winter
# morning.
static func frozen(island: int, number: int, year := ALIKE) -> bool:
	return air_at(year,onset(island,number))==Air.COLD

# Only liquid precipitation reaches a fire. The strength includes the
# first and last few drops as well as the peak of this particular shower.
static func rainfall(island: int, seconds: float, year := ALIKE) -> float:
	var now := cycle(island,seconds)
	if now.y<=STARTS or frozen(island,int(now.x),year) or dry(island,int(now.x),year):return 0.
	return falling(now.y)*abundance(island,int(now.x))
