extends RefCounted

const G=preload("grid.gd")
const MINES:=["mine","copperpit"]
const LABEL:={"mine":"Iron","copperpit":"Copper"}

# Read the undisturbed island. Clearing trees or grading a foundation
# must never reroll a vein. On low coasts use the local high ground.
static func formations(s:Dictionary) -> Dictionary:
	var ground:=G.generate(s.seed,s.options,s.has("original_coast"))
	var head:=[]
	var launch:={}
	for cell in ground:
		if ground[cell]=="" and G.offset(cell).length()<=6.35:launch[cell]=true
	var linked:=G.connected(launch)
	for n in G.near(G.HOME,6.35):
		if not linked.has(n) or not ground.has(n) or G.coast(ground,n) or s.rise[n]<12:continue
		var p:=G.offset(n)
		if (p.y==1 and p.x>=-4 and p.x<=4) or (p.x==1 and absf(p.y)<=3):continue
		if p in [Vector2(-3,0),Vector2(0,-3),Vector2(-1,2),Vector2(2,-1),Vector2(4,0),Vector2(2,-2),Vector2(2,-3)]:continue
		head.append(n)
	head.sort_custom(func(a,b):return s.rise[a]>s.rise[b])
	var level:=32
	if head:level=mini(level,s.rise[head[mini(head.size()-1,13)]])
	var veins:={}
	for cell in ground:
		if s.rise[cell]<level:continue
		var p:=G.offset(cell)
		var band:=floori((p.x+2+s.seed%4)/4.)+floori((p.y+s.seed%3)/4.)
		veins[cell]=MINES[posmod(band,2)]
	# A tilted island can have only one band above the landing. Expose
	# a second seam there rather than requiring iron to reach iron.
	for ore in MINES:
		var count:=0
		for n in head:
			if veins.get(n)==ore:count+=1
		for n in head:
			if count>=3:break
			if veins.has(n) and veins[n]!=ore:
				veins[n]=ore
				count+=1
	return veins

static func issue(town,cell:int,kind:String) -> String:
	if not town.veins.has(cell):return "Choose striped mountain ground"
	var ore:String=town.s.get("assays",{}).get(cell,"")
	if ore=="":return "Send a geologist from a flag to test this ground"
	return "" if ore==kind else "Only %s was found here"%LABEL[ore].to_lower()

static func valid(s:Dictionary) -> bool:
	if not s.has("assays"):return true
	if not s.assays is Dictionary or s.assays.size()>s.land.size():return false
	var veins:=formations(s)
	for cell in s.assays:
		if not cell is int or not veins.has(cell) or s.assays[cell]!=veins[cell]:return false
	return true
