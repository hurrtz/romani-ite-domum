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
static func season_at(seconds: float) -> int:
	return floori(seconds/DAY/2.)%4

# The number of the present cycle and the seconds since it began.
static func cycle(island: int, seconds: float) -> Vector2:
	var t := seconds+island%45
	var n := floorf(t/CYCLE)
	return Vector2(n,t-n*CYCLE)

static func falling(phase: float) -> float:
	return smoothstep(STARTS,STARTS+4.,phase)*(1.0-smoothstep(CYCLE-4.,CYCLE,phase))

static func abundance(island: int, number: int) -> float:
	return lerpf(.55,1.,(hash(Vector3i(island,number,71))&255)/255.)

# A shower that begins as rain ends as rain, even into the first winter
# morning.
static func frozen(island: int, number: int) -> bool:
	return season_at(maxf(0.,number*CYCLE+STARTS-island%45))==3

# Only liquid precipitation reaches a fire. The strength includes the
# first and last few drops as well as the peak of this particular shower.
static func rainfall(island: int, seconds: float) -> float:
	var now := cycle(island,seconds)
	if now.y<=STARTS or frozen(island,int(now.x)):return 0.
	return falling(now.y)*abundance(island,int(now.x))
