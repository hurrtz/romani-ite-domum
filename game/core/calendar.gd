extends RefCounted

const HZ := 10
const REAL_SECONDS := 3.
const DAY := 150.0
const HALF_DAY := DAY*.5
const BELL_DELAY := .4
const BELL_PERIOD := HALF_DAY*HZ
const FIRST_BELL := BELL_PERIOD+BELL_DELAY*HZ

static func day(tick: int) -> int:
	return 1+floori(tick/(DAY*HZ))
