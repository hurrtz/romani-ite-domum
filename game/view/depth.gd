extends RefCounted

# From the back to the front. Pictures of equal depth, such as two houses in
# one row, keep the order in which they were collected. The engine's own sort
# is free to swap them, so that from picture to picture now one and now the
# other stood in front (owner, 2026-12-23).
const FINE:=1024.
const FAR:=1000000.
const BITS:=20

static func order(depths:PackedFloat64Array) -> PackedInt64Array:
	assert(depths.size()<1<<BITS)
	var keys:=PackedInt64Array()
	keys.resize(depths.size())
	for i in depths.size():
		keys[i]=(roundi(clampf(depths[i],-FAR,FAR)*FINE)<<BITS)|i
	keys.sort()
	for i in keys.size():keys[i]&=(1<<BITS)-1
	return keys

# The depth is the first entry of every item.
static func sorted(items:Array) -> Array:
	var depths:=PackedFloat64Array()
	depths.resize(items.size())
	for i in items.size():depths[i]=items[i][0]
	var result:=[]
	result.resize(items.size())
	var place:=0
	for i in order(depths):
		result[place]=items[i]
		place+=1
	return result
