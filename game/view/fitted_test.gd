extends "../tests/workbench.gd"

const STEPS:={
	"joiner":["saw","scrape","hammer"],
	"saddler":["scrape","stitch","coins"],
	"fitter":["fire","anvil","sizzle","coins"],
	"pantry":["fire","sizzle","water","sizzle","slice","slice","cloth"],
	"apiary":["bees","cloth","honey","ceramic"],
	"ranch":["water","sift","cow","cloth"],
	"well":["water"],
	"oven":["fire","scrape"]
}

static func steps(piece:Array) -> Array:
	var list:=[]
	for cue in piece:
		if not list or list[-1]!=cue:list.append(cue)
	return list

func completed(kind:String,pieces:Array) -> void:
	match kind:
		# The meat is cut once and then tied cut by cut.
		"butcher":assert(steps(pieces[0])==["chop","scrape","stitch"] and steps(pieces[1])==["stitch"],str(pieces))
		# Every tool is used for several strokes, one tool after the other.
		"joiner","saddler":for piece in pieces:assert(steps(piece)==STEPS[kind] and piece.size()>=2*STEPS[kind].size(),kind+str(pieces))
		"brew":assert(pieces[0][0]=="water" and pieces[0][-1]=="flag" and pieces[0].count("brew")>=4,str(pieces))
		"tanner":assert(pieces[0][0]=="water" and pieces[0][-1]=="cloth" and pieces[0].count("scrape")>=6,str(pieces))
		"stable":assert(pieces[0].slice(0,4)==["water","sift","cloth","coins"],str(pieces))
		"loom":assert(pieces[0].size()>=6 and pieces[0].count("cloth")==pieces[0].size(),str(pieces))
		"mill":assert(pieces[0].size()>=2 and pieces[0].count("mill")==pieces[0].size(),str(pieces))
		# One loaf after the other goes in and comes out again.
		"oven":assert(rounds(pieces[0])==STEPS.oven and pieces[0].count("scrape")==4,str(pieces))
		"fitter":for piece in pieces:assert(rounds(piece)==STEPS.fitter and piece.count("anvil")==6,str(pieces))
		# A round of the drawing may be repeated: a second bucket, a second comb.
		"well","apiary":assert(rounds(pieces[0])==STEPS[kind],kind+str(pieces))
		_:for piece in pieces:assert(piece==STEPS[kind],kind+str(pieces))

func run() -> void:
	await compare(["oven","well","mill","loom","brew","tanner","ranch","stable","apiary","pantry","fitter","joiner","saddler","butcher"])
