extends SceneTree
## Runs the actual fishing state machine supplied by role #10.
var checks:=0
var failures:=0
func _initialize()->void: call_deferred("_run")
func ensure(value:bool,label:String)->void:
	checks+=1
	if not value:
		failures+=1
		push_error(label)
func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var script:GDScript=load(args[0]) as GDScript
	if script==null: quit(1);return
	var names:Array=["west","east","reef"]
	var condition_sets:Array=[[false,false,false,false,false,false],[true,false,false,true,false,false],[false,true,true,false,false,true],[false,true,false,false,true,false]]
	for i:int in range(12):
		var definition:Array=script.SPECIES[i]
		for tier:int in range(3):
			for conditions:Array in condition_sets:
				var game=script.new()
				game.place(names[floori(float(i)/4.0)],tier)
				game.lane=definition[1]
				game.reach=definition[2]
				game.lure=definition[3]
				var seed_value:int=339+i*17+tier
				var id:String="%s #%s tier%s"%[str(conditions),i,tier]
				ensure(game.cast(conditions,seed_value) and game.species==i,id+" exact route")
				ensure(game.cm>=definition[4] and game.cm<=definition[5],id+" species size")
				ensure(not game.cast(conditions,seed_value),id+" cannot recast in midair")
				for n:int in range(50):
					game.advance(.1)
					if game.phase=="bite":break
				ensure(game.phase=="bite",id+" bite timed")
				ensure(game.strike()=="reel" and game.phase=="fight",id+" hook")
				for j:int in range(90):
					game.advance(.22)
					if game.phase!="fight":break
					if game.danger():game.ease()
					else:game.pull()
				ensure(game.phase=="landed" and game.pulls>=3,id+" no auto reel, coast land")
				ensure(game.pull().is_empty(),id+" no duplicate catch event")
		var miss=script.new()
		miss.place(names[floori(float(i)/4.0)],0)
		miss.lane=definition[1];miss.reach=definition[2];miss.lure=definition[3]
		miss.cast(condition_sets[0],77)
		for n:int in range(70):
			miss.advance(.17)
			if miss.phase=="lost":break
		ensure(miss.phase=="lost" and not miss.failure.is_empty(),"missed bite "+str(i))
		miss.reset()
		ensure(miss.phase=="aim" and miss.cm==0,"reset "+str(i))
	print("SUNKEN ROUTES ",checks," checks; ",failures," failures")
	quit(failures)
