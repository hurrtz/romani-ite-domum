extends SceneTree

const G=preload("grid.gd")

func _init() -> void:
	var settings:=G.Options.STANDARD.duplicate()
	settings["size"]=2
	settings.resources=2
	var former:=0
	var grouped:=0
	for region in G.Shores.NAMES.size():
		G.Options.choose_coast(settings,region)
		for seedno in [144,960,1145,2132,2151]:
			var land:=G.generate(seedno,settings)
			var original:=G.generate(seedno,settings,false,false)
			assert(land.keys()==original.keys())
			var count:=0
			for n in land:
				if original[n]=="rock":former+=1
				if land[n]!="rock":continue
				assert(original[n]!="tree")
				count+=1
				assert(G.STEPS.any(func(d):return land.get(n+d)=="rock"))
			grouped+=count
			assert(count>land.size()*.03 and count<land.size()*.045)
			assert(land[G.at(0,-5)]=="rock" and land[G.at(-1,-5)]=="rock")
	# Woods with open meadow between (Settlers II) scatter less granite
	# than before, so regrouping now trims it by about a third.
	assert(grouped*3<former*2)
	print("PASS 25 abundant Large islands, %d granite faces instead of %d and no isolated boulder"%[grouped,former])
	quit()
