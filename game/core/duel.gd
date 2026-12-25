extends RefCounted

# Two soldiers against each other, as in Settlers II (RttR
# nodeObjs/noFighting.cpp): the two walk up to each other, then one strikes
# and the other wards the blow off with the shield or the blade, steps back
# or is hit. The loser falls and does not get up again, the winner stays on.
# Who wins is decided elsewhere (clash.gd). This only tells how, always the
# same way for the same duel.
const TICKS := 80
# When the first blow lands and when the last one does, each at the earliest
# and at the latest: two duels side by side never move in step. In between
# they strike, ward off and circle. Before the first stroke begins, even the
# one with the longest way (clash.gd) has walked up.
const FIRST := [15,21]
const LAST := [60,68]
# The movements are drawn in seconds (artwork/melee.mjs). At ordinary speed a
# second of the player is three ticks and a third (SPEC.md): with four of them
# a stroke has the weight of iron and still the pace of a fight.
const SECOND := 4.
# From the beginning of a stroke until it lands.
const CONTACT := .4*SECOND
# From one blow to the next: long enough for both to be on guard again.
const NEXT := 4
const SHAKEN := 5
const STROKES := ["cut","thrust","sweep","bash"]
const WARDS := {"cut":["high","high","parry","dodge"],"thrust":["low","low","dodge"],"sweep":["low","low","dodge"],"bash":["shoved"]}
# What each people likes best: the short sword stabs, the long one cuts.
const HABITS := [["thrust","thrust","cut","sweep"],["sweep","thrust","cut","sweep"],["cut","cut","sweep","thrust"],["thrust","cut","sweep","cut"],["cut","sweep","sweep","cut"]]
# When the fallen reaches the ground, after the deadly blow.
const TOPPLE := 3

# Sides are -1 for the visitors, who stand on the left, and 1 for the hosts.
# → {"winner", "blows": [{"by", "stroke", "answer", "lands"}, ...]}, the last
# in ticks of the round. Neither strikes three times running. Whoever is pushed back
# with the shield pushes back later on, so both end where they began.
static func plan(key: int, win: bool, peoples := [0,2]) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = key*31+7
	var winner := -1 if win else 1
	var count := rng.randi_range(7,9)
	var by := []
	for i in count-1:
		var who: int = [-1,1][rng.randi_range(0,1)]
		if i>1 and by[i-1]==who and by[i-2]==who:who = -who
		by.append(who)
	by.append(winner)
	if by[-2]==winner and by[-3]==winner:by[-2] = -winner
	var shoves := []
	if rng.randf()<.7:
		var one := rng.randi_range(0,count-4)
		for i in range(one+1,count-1):
			if by[i]!=by[one]:
				shoves = [one,i]
				break
	var blows := []
	var first := rng.randi_range(FIRST[0],FIRST[1])
	var spare := rng.randi_range(LAST[0],LAST[1])-first
	for i in count:
		var habits: Array = HABITS[peoples[int(by[i]>0)]%HABITS.size()]
		var stroke: String = "bash" if i in shoves else habits[rng.randi_range(0,habits.size()-1)]
		var wards: Array = WARDS[stroke]
		var answer: String = wards[rng.randi_range(0,wards.size()-1)]
		# The loser takes more on the way.
		if stroke!="bash" and rng.randf()<(.3 if by[i]==winner else .15):answer = "hit"
		if i==count-1:answer = "fall"
		else:spare -= gap(answer)
		blows.append({"by":by[i],"stroke":stroke,"answer":answer,"lands":0})
	# Most of the time that is left goes to two or three spells of circling.
	var rests := []
	rests.resize(count-1)
	rests.fill(0)
	var spells := [rng.randi_range(0,count-2),rng.randi_range(0,count-2),rng.randi_range(0,count-2)]
	for i in spare:rests[spells[rng.randi_range(0,2)] if rng.randf()<.7 else rng.randi_range(0,count-2)] += 1
	var at := first
	for i in count:
		blows[i].lands = at
		if i<count-1:at += gap(blows[i].answer)+rests[i]
	return {"winner":winner,"blows":blows}

static func gap(answer: String) -> int:
	return SHAKEN if answer in ["hit","shoved"] else NEXT

# When the last blow lands. From then on the loser falls (view/fallen.gd).
static func deadly(fight: Dictionary) -> int:
	return fight.blows.back().lands

# → which blow began last at a time in the round and how long ago that was,
# in ticks. Before the first the index is -1.
static func beat(fight: Dictionary, tick: float) -> Vector2:
	var i: int = fight.blows.size()-1
	while i>=0 and tick<fight.blows[i].lands-CONTACT:i -= 1
	return Vector2(-1,tick) if i<0 else Vector2(i,tick-fight.blows[i].lands+CONTACT)

# The moments of a duel for the ear: [when, what is heard].
static func contacts(fight: Dictionary) -> Array:
	var heard := {"parry":"clash","dodge":"swing","hit":"wound","fall":"wound"}
	var list := []
	for blow in fight.blows:list.append([blow.lands,heard.get(blow.answer,"shield")])
	return list+[[deadly(fight)+TOPPLE,"topple"]]
