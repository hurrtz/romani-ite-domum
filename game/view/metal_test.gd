extends "../tests/workbench.gd"

func origin(kind:String,culture:int,id:String,repetition:int) -> Vector2:
	var bench:Dictionary=Pen.Measurements.BENCHES[kind]
	if (kind!="mint" and id=="fire") or (kind=="pan" and id=="water") or (kind=="kiln" and id=="rake"):
		var mouth:Vector2=Pen.Measurements.MACHINES[kind][culture]
		assert(mouth.x<0 and mouth.y<16)
		return mouth
	var pin:Vector2=bench[id]
	if kind=="kiln" and id=="sift":pin=Vector2([-18,-2,14][repetition],[2,5,8][repetition])
	if kind=="mine":
		if id=="pail":return Vector2([-1.5,-7.5,1.5,-23.5][culture],[-5,-6,-4,-2][culture])
		if id=="sift":pin=Vector2(11,7)
	return bench.at+pin

func completed(kind:String,pieces:Array) -> void:
	var steps:={
		"kiln":["planks","fire","rake","rake","rake","rake","fire","sift","sift"],
		"mine":["winch","pail","granite","granite","granite","sift"],
		"foundry":["fire","fire","pour","sizzle"],
		"smith":["fire","anvil","anvil","anvil","anvil","hammer","planks","fire","anvil","anvil","anvil","anvil","hammer"],
		"pan":["water","sift","sift","water","sift","sift"],
		"mint":["fire","hammer"],
		"glassworks":["fire","breath","scrape"]}
	for piece in pieces:assert(piece==steps[kind],kind+str(pieces))

func run() -> void:
	await compare(["kiln","mine","foundry","smith","pan","mint","glassworks"])
