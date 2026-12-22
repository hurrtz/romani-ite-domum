extends RefCounted

# One round of a battle is one duel, as in Settlers II (RttR
# nodeObjs/noFighting.cpp): the two walk up to each other, then strike by
# turns. A blow is warded off with the shield or the blade, or it hits. The
# loser goes down on a knee and makes room for the next of their side, the
# winner stays on. Who wins the round is decided elsewhere (round_won). This
# only tells how, always the same way for the same round.
const OPENING := 14
# RttR gives a blow 15 game frames, three quarters of a second.
const BLOW := 8
const CONTACT := 4
const MOST := 7
const CLOSE := 10
const TICKS := OPENING+MOST*BLOW+CLOSE
const STROKES := ["chop","thrust","sweep"]
const WARDS := {"chop":["block","block","dodge"],"thrust":["block","parry","dodge"],"sweep":["block","parry","parry"]}

# Sides are -1 for the visitors, who stand on the left, and 1 for the hosts.
# → {"winner", "blows": [{"by", "stroke", "answer"}, ...]}. They take turns,
# so the first blow falls to whoever makes the last one too.
static func plan(key: int, win: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = key*31+7
	var winner := -1 if win else 1
	var count := MOST-rng.randi_range(0,1)
	var blows := []
	var last := ""
	for i in count:
		var by := winner if (count-1-i)%2==0 else -winner
		var stroke: String = STROKES[rng.randi_range(0,2)]
		if stroke==last:stroke=STROKES[(STROKES.find(stroke)+1)%3]
		last = stroke
		var answer: String = WARDS[stroke][rng.randi_range(0,2)]
		# The loser takes more on the way.
		if rng.randf()<(.45 if by==winner else .25):answer = "hit"
		if i==count-1:answer = "yield"
		blows.append({"by":by,"stroke":stroke,"answer":answer})
	return {"winner":winner,"blows":blows}

# → which blow is being struck at a time in the round and how far it is, in
# ticks. Before the first the index is -1, after the last it is their count.
static func beat(fight: Dictionary, tick: float) -> Vector2:
	var t := tick-OPENING
	if t<0:return Vector2(-1,tick)
	var i := mini(floori(t/BLOW),fight.blows.size())
	return Vector2(i,t-i*BLOW)

# The moments a blade meets a shield or a body, for the ear.
static func contacts(fight: Dictionary) -> Array:
	var list := []
	for i in fight.blows.size():
		if fight.blows[i].answer!="dodge":list.append(OPENING+i*BLOW+CONTACT)
	return list

# Swordsmen fight first, then those who lay down a bow. The front of the
# line is up; whoever was beaten goes to the back. → the place of a member in
# the line after so many defeats: 0 fights, 1 is next.
static func place(line: Array, member: int, lost: int) -> int:
	return posmod(line.find(member)-lost,line.size())
